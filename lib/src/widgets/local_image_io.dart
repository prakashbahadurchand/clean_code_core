import 'dart:io';

import 'package:flutter/widgets.dart';

/// The image stored at [path] on this device.
ImageProvider localImage(String path) => FileImage(File(path));
