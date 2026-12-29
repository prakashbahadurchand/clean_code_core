import 'package:flutter/widgets.dart';

/// Web fallback: picked files have a `blob:` URL as their path.
ImageProvider localImage(String path) => NetworkImage(path);
