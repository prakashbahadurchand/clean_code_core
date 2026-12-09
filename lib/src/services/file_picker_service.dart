import 'package:file_picker/file_picker.dart';

import '../network/failures.dart';
import '../network/result.dart';

/// Wrapper around [FilePicker] returning [FutureResult].
class FilePickerService {
  /// Creates a [FilePickerService].
  const FilePickerService();

  /// Picks one or more files matching [type] and [allowedExtensions].
  FutureResult<List<PlatformFile>> pickFiles({
    FileType type = FileType.any,
    List<String>? allowedExtensions,
  }) async {
    try {
      final files = await FilePicker.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
      );
      return Result.success(files);
    } catch (e) {
      return Result.error(ServerFailure(e.toString()));
    }
  }
}
