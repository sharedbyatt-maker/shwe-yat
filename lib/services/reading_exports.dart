import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Only the PNGs created by the three reading share sheets belong to us.
/// Leave unrelated cache entries, links and copies shared to other apps alone.
class ReadingExports {
  static final _name = RegExp(
    r'^shwe_yat_(?:[0-9]+|[a-z]+_[0-9]{8}|compat_[a-z]+_[a-z]+)\.png$',
  );

  static Future<void> clear({Directory? directory}) async {
    try {
      final root = directory ?? await getTemporaryDirectory();
      await for (final file in root.list(followLinks: false)) {
        if (file is File && _name.hasMatch(file.uri.pathSegments.last)) {
          await file.delete();
        }
      }
    } on MissingPluginException {
      // No native share directory on this platform.
    }
  }
}
