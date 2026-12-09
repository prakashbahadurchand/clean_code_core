import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// Contract for checking active internet connectivity.
abstract class NetworkInfo {
  /// Returns `true` when the device has an active internet connection.
  Future<bool> get isConnected;
}

/// Default [NetworkInfo] implementation backed by [InternetConnection].
class NetworkInfoImpl implements NetworkInfo {
  /// Creates a [NetworkInfoImpl] with an optional [InternetConnection] instance.
  NetworkInfoImpl([InternetConnection? connectionChecker])
      : _connectionChecker = connectionChecker ?? InternetConnection();

  final InternetConnection _connectionChecker;

  @override
  Future<bool> get isConnected => _connectionChecker.hasInternetAccess;
}
