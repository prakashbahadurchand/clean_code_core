import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorage implements SecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> deleteAll() async => _store.clear();

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<Map<String, String>> readAll() async => Map.unmodifiable(_store);

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}

void main() {
  group('AccountSwitcherService', () {
    late _InMemorySecureStorage storage;
    late AccountSwitcherService switcher;
    SavedAccount? lastChangedAccount;

    setUp(() {
      storage = _InMemorySecureStorage();
      lastChangedAccount = null;
      switcher = AccountSwitcherService(
        storage,
        maxAccounts: 2,
        onAccountChanged: (acc) => lastChangedAccount = acc,
      );
    });

    test(
      'saves, respects maxAccounts, switches, and removes accounts',
      () async {
        const a1 = SavedAccount(
          id: '1',
          email: 'one@example.com',
          accessToken: 't1',
          refreshToken: 'r1',
        );
        const a2 = SavedAccount(
          id: '2',
          email: 'two@example.com',
          accessToken: 't2',
          refreshToken: 'r2',
        );
        const a3 = SavedAccount(
          id: '3',
          email: 'three@example.com',
          accessToken: 't3',
          refreshToken: 'r3',
        );

        await switcher.saveAccount(a1);
        await switcher.saveAccount(a2);
        await switcher.saveAccount(a3);

        final accounts = await switcher.getAccounts();
        expect(accounts.map((a) => a.id).toList(), ['3', '2']);
        expect(await switcher.getActiveAccountId(), '3');

        final switched = await switcher.switchAccount('2');
        expect(switched, isTrue);
        expect(await storage.read(CleanCodeStorageKeys.accessToken), 't2');
        expect(lastChangedAccount?.id, '2');

        expect(await switcher.switchAccount('missing'), isFalse);

        await switcher.removeAccount('2');
        expect(await switcher.getActiveAccountId(), '3');
        await switcher.removeAccount('3');
        expect(await switcher.getAccounts(), isEmpty);
        expect(await storage.read(CleanCodeStorageKeys.accessToken), isNull);
        expect(lastChangedAccount, isNull);
      },
    );

    test('stores tokens on save and keeps refreshed ones', () async {
      SavedAccount account(String id) => SavedAccount(
        id: id,
        email: '$id@example.com',
        accessToken: 't$id',
        refreshToken: 'r$id',
      );
      const key = CleanCodeStorageKeys.accessToken;

      await switcher.saveAccount(account('1'));
      expect(await storage.read(key), 't1');
      expect(lastChangedAccount?.id, '1');

      await storage.write(key, 't1-refreshed');
      await switcher.saveAccount(account('2'));
      expect(await storage.read(key), 't2');

      await switcher.switchAccount('1');
      expect(await storage.read(key), 't1-refreshed');

      // Removing an inactive account leaves the session alone.
      await switcher.removeAccount('2');
      expect(await storage.read(key), 't1-refreshed');
      expect(lastChangedAccount?.id, '1');
    });

    test('removing the active account restores the next one', () async {
      const one = SavedAccount(
        id: '1',
        email: 'a',
        accessToken: 't1',
        refreshToken: 'r1',
      );
      const two = SavedAccount(
        id: '2',
        email: 'b',
        accessToken: 't2',
        refreshToken: 'r2',
      );
      await switcher.saveAccount(one);
      await switcher.saveAccount(two);
      await switcher.removeAccount('2');
      expect(await storage.read(CleanCodeStorageKeys.accessToken), 't1');
      expect((await switcher.getAccounts()).single.accessToken, 't1');
    });
  });
}
