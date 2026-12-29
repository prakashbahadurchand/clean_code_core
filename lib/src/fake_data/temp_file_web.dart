import 'dart:typed_data';

/// Web stand-in for the `dart:io` class, which does not exist there.
abstract final class File {}

Future<File> writeTempFile(String name, Uint8List bytes) =>
    throw UnsupportedError(
      'Fake.imageFile needs a file system. Use Fake.imageMemory on the web.',
    );
