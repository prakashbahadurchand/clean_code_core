import 'dart:async';
import 'dart:convert';

import 'secure_storage.dart';
import 'storage_keys.dart';

/// Serializable representation of a signed-in user account for multi-account switching.
class SavedAccount {
  /// Creates a [SavedAccount].
  const SavedAccount({
    required this.id,
    required this.email,
    required this.accessToken,
    required this.refreshToken,
    this.username,
    this.displayName,
    this.avatarUrl,
  });

  /// Deserializes a [SavedAccount] from JSON.
  factory SavedAccount.fromJson(Map<String, dynamic> json) => SavedAccount(
    id: json['id'] as String,
    email: json['email'] as String,
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    username: json['username'] as String?,
    displayName: json['displayName'] as String?,
    avatarUrl: json['avatarUrl'] as String?,
  );

  final String id;
  final String email;
  final String accessToken;
  final String refreshToken;
  final String? username;
  final String? displayName;
  final String? avatarUrl;

  SavedAccount _withTokens({String? access, String? refresh}) => SavedAccount(
    id: id,
    email: email,
    accessToken: access ?? accessToken,
    refreshToken: refresh ?? refreshToken,
    username: username,
    displayName: displayName,
    avatarUrl: avatarUrl,
  );

  /// Serializes this account to JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'username': username,
    'displayName': displayName,
    'avatarUrl': avatarUrl,
  };
}

/// Manages persisting and switching between multiple [SavedAccount] sessions
/// using [SecureStorage].
class AccountSwitcherService {
  /// Creates an [AccountSwitcherService].
  AccountSwitcherService(
    this._secureStorage, {
    this.maxAccounts = 5,
    this.onAccountChanged,
  });

  static const String _accountsKey = 'clean_code_saved_accounts';
  static const String _activeAccountIdKey = 'clean_code_active_account_id';

  final SecureStorage _secureStorage;

  /// Maximum number of saved accounts to retain (defaults to 5).
  final int maxAccounts;

  /// Optional hook invoked after the active account changes or is cleared
  /// (e.g., to clear API/GraphQL caches).
  final FutureOr<void> Function(SavedAccount? activeAccount)? onAccountChanged;

  /// Returns all saved accounts ordered most-recent first.
  Future<List<SavedAccount>> getAccounts() async {
    final raw = await _secureStorage.read(_accountsKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => SavedAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the ID of the currently active account, if any.
  Future<String?> getActiveAccountId() =>
      _secureStorage.read(_activeAccountIdKey);

  /// Saves (or updates) an account and makes it the active account, storing
  /// its tokens as the current credentials.
  Future<void> saveAccount(SavedAccount account) async {
    final accounts = await _accountsWithCurrentTokens();
    final previousId = await getActiveAccountId();
    final updated = accounts.where((a) => a.id != account.id).toList();
    if (updated.length >= maxAccounts) {
      updated.removeLast();
    }
    updated.insert(0, account);
    await _activate(updated, account, notify: previousId != account.id);
  }

  /// Switches the active credentials in [SecureStorage] to [accountId].
  /// Returns `false` if [accountId] is not found.
  Future<bool> switchAccount(String accountId) async {
    final accounts = await _accountsWithCurrentTokens();
    final target = accounts.where((a) => a.id == accountId).firstOrNull;
    if (target == null) return false;

    await _activate(accounts, target);
    return true;
  }

  /// Removes [accountId]. If it was active, switches to the next available
  /// account, or clears the active tokens if none remain.
  Future<void> removeAccount(String accountId) async {
    final accounts = await _accountsWithCurrentTokens();
    final remaining = accounts.where((a) => a.id != accountId).toList();
    final activeId = await getActiveAccountId();
    if (activeId != accountId) {
      return _persist(remaining, activeId: activeId);
    }

    final next = remaining.firstOrNull;
    if (next != null) return _activate(remaining, next);

    await _persist(remaining);
    await _secureStorage.delete(CleanCodeStorageKeys.accessToken);
    await _secureStorage.delete(CleanCodeStorageKeys.refreshToken);
    await onAccountChanged?.call(null);
  }

  /// Saved accounts, with the active one carrying the tokens currently in use:
  /// they may have been refreshed since it was saved.
  Future<List<SavedAccount>> _accountsWithCurrentTokens() async {
    final accounts = await getAccounts();
    final activeId = await getActiveAccountId();
    final access = await _secureStorage.read(CleanCodeStorageKeys.accessToken);
    final refresh = await _secureStorage.read(
      CleanCodeStorageKeys.refreshToken,
    );
    return [
      for (final account in accounts)
        account.id == activeId
            ? account._withTokens(access: access, refresh: refresh)
            : account,
    ];
  }

  Future<void> _activate(
    List<SavedAccount> accounts,
    SavedAccount account, {
    bool notify = true,
  }) async {
    await _persist(accounts, activeId: account.id);
    await _secureStorage.write(
      CleanCodeStorageKeys.accessToken,
      account.accessToken,
    );
    await _secureStorage.write(
      CleanCodeStorageKeys.refreshToken,
      account.refreshToken,
    );
    if (notify) await onAccountChanged?.call(account);
  }

  Future<void> _persist(List<SavedAccount> accounts, {String? activeId}) async {
    await _secureStorage.write(
      _accountsKey,
      jsonEncode(accounts.map((a) => a.toJson()).toList()),
    );
    if (activeId != null) {
      await _secureStorage.write(_activeAccountIdKey, activeId);
    } else {
      await _secureStorage.delete(_activeAccountIdKey);
    }
  }
}
