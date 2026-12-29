import 'dart:io';
import 'dart:typed_data';

export 'dart:io' show File;

Future<File> writeTempFile(String name, Uint8List bytes) =>
    File('${Directory.systemTemp.path}/$name').writeAsBytes(bytes);
