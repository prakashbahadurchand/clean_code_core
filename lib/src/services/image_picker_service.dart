import 'package:image_picker/image_picker.dart';

import '../network/failures.dart';
import '../network/result.dart';
import 'permission_service.dart';

/// Permission-aware wrapper around [ImagePicker] returning [FutureResult].
class ImagePickerService {
  /// Creates an [ImagePickerService].
  ImagePickerService(
    this._permissionService, {
    ImagePicker? picker,
  }) : _picker = picker ?? ImagePicker();

  final PermissionService _permissionService;
  final ImagePicker _picker;

  /// Captures a single image from the device camera.
  FutureResult<XFile?> pickFromCamera({int imageQuality = 85}) =>
      _pickSingleImage(
        source: ImageSource.camera,
        requestPermission: _permissionService.requestCamera,
        deniedMessage: 'Camera permission denied.',
        imageQuality: imageQuality,
      );

  /// Picks a single image from the device gallery.
  FutureResult<XFile?> pickFromGallery({int imageQuality = 85}) =>
      _pickSingleImage(
        source: ImageSource.gallery,
        requestPermission: _permissionService.requestPhotos,
        deniedMessage: 'Photos permission denied.',
        imageQuality: imageQuality,
      );

  /// Picks multiple images from the device gallery.
  FutureResult<List<XFile>> pickMultiImage({int imageQuality = 85}) async {
    try {
      final granted = await _permissionService.requestPhotos();
      if (!granted) {
        return const Result.error(
          PermissionFailure('Photos permission denied.'),
        );
      }
      final files = await _picker.pickMultiImage(imageQuality: imageQuality);
      return Result.success(files);
    } catch (e) {
      return Result.error(ServerFailure(e.toString()));
    }
  }

  FutureResult<XFile?> _pickSingleImage({
    required ImageSource source,
    required Future<bool> Function() requestPermission,
    required String deniedMessage,
    required int imageQuality,
  }) async {
    try {
      if (!await requestPermission()) {
        return Result.error(PermissionFailure(deniedMessage));
      }
      final file = await _picker.pickImage(
        source: source,
        imageQuality: imageQuality,
      );
      return Result.success(file);
    } catch (e) {
      return Result.error(ServerFailure(e.toString()));
    }
  }
}
