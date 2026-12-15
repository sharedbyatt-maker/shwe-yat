import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ErrorOrigin { framework, platform }

/// Only bounded categories may leave the handler. Never serialize exception
/// messages, object descriptions, stacks, widget trees or route arguments.
class CrashMonitorService {
  static const key = 'diagnostic_codes_v1';
  CrashMonitorService({this.forward});
  final Future<void> Function(String code)? forward;
  void install() {
    FlutterError.onError = (details) {
      if (kDebugMode) FlutterError.presentError(details);
      unawaited(record(ErrorOrigin.framework, details.exception));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(record(ErrorOrigin.platform, error));
      return true;
    };
  }

  Future<void> record(ErrorOrigin origin, Object error) async {
    final type = switch (error) {
      FormatException() => 'format',
      RangeError() => 'range',
      StateError() => 'state',
      FlutterError() => 'layout',
      TimeoutException() => 'timeout',
      _ => 'other',
    };
    final code = '${origin.name} • $type';
    try {
      final prefs = await SharedPreferences.getInstance();
      final rows = prefs.getStringList(key) ?? [];
      await prefs.setStringList(key, [code, ...rows.take(29)]);
      await forward?.call(code);
    } catch (_) {
      // Reporting an error must not recursively report itself.
    }
  }

  Future<List<String>> read() async =>
      (await SharedPreferences.getInstance()).getStringList(key) ?? [];
  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(key);
  }
}
