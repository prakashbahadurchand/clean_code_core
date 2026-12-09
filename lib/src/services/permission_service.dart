import 'package:permission_handler/permission_handler.dart' as ph;

/// Clean abstraction for requesting runtime permissions via `permission_handler`.
class PermissionService {
  /// Creates a [PermissionService].
  const PermissionService();

  /// Requests camera permission. Returns `true` if granted.
  Future<bool> requestCamera() => request(ph.Permission.camera);

  /// Requests photos (or legacy storage) permission. Returns `true` if granted or limited.
  Future<bool> requestPhotos() async {
    final status = await ph.Permission.photos.request();
    if (status.isGranted || status.isLimited) return true;
    final storage = await ph.Permission.storage.request();
    return storage.isGranted;
  }

  /// Requests location-when-in-use permission. Returns `true` if granted.
  Future<bool> requestLocation() => request(ph.Permission.locationWhenInUse);

  /// Requests any [ph.Permission] and returns `true` if granted or limited.
  Future<bool> request(ph.Permission permission) async {
    final status = await permission.request();
    return status.isGranted || status.isLimited;
  }

  /// Opens the system app settings page.
  Future<bool> openSettings() => ph.openAppSettings();
}
