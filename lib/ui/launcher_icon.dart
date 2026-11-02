/// Launcher icon switcher — Dart side (decision D24).
///
/// Talks to LauncherIcon.kt over the `com.mackeos.syncflow/appearance`
/// channel. The system component state is the source of truth; this helper
/// only reads/applies it. MissingPluginException (e.g. widget tests) degrades
/// to the manifest default (dark) without failing the caller.
library;

import 'package:flutter/services.dart';

class LauncherIconBridge {
  LauncherIconBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.mackeos.syncflow/appearance');

  static Future<String> current() async {
    try {
      return await _channel.invokeMethod<String>('getLauncherIcon') ?? 'dark';
    } on PlatformException {
      return 'dark';
    } on MissingPluginException {
      return 'dark';
    }
  }

  /// Applies [variant] ('dark' | 'light'); idempotent. Returns the resulting
  /// system state, or 'dark' when the platform is unavailable.
  static Future<String> apply(String variant) async {
    try {
      return await _channel.invokeMethod<String>('setLauncherIcon', variant) ??
          'dark';
    } on PlatformException {
      return 'dark';
    } on MissingPluginException {
      return 'dark';
    }
  }
}
