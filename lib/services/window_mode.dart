import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../utils/log.dart';

/// Window chrome control for the projector.
///
/// Only macOS is wired up: phones present on their own screen and the other
/// desktops are not built. Everything degrades to a no-op elsewhere, so the
/// projector still works in a normal window.
class WindowMode {
  WindowMode._();

  /// Public so a widget test can install a mock handler on it.
  static const MethodChannel channel = MethodChannel('blessed/window');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// True when the window is in native fullscreen (chrome-free).
  static Future<bool> isFullScreen() async {
    if (!isSupported) return false;
    try {
      return await channel.invokeMethod<bool>('isFullScreen') ?? false;
    } catch (e) {
      logDebug('WindowMode.isFullScreen failed: $e');
      return false;
    }
  }

  /// Native macOS fullscreen: the title bar and menu bar go away and the window
  /// fills whichever display it is on. The system animates and animates back.
  static Future<void> setFullScreen(bool value) async {
    if (!isSupported) return;
    try {
      await channel.invokeMethod<void>('setFullScreen', {'value': value});
    } catch (e) {
      // A host without the runner channel, or a refused transition: the
      // projector keeps working in a normal window.
      logDebug('WindowMode.setFullScreen($value) failed: $e');
    }
  }
}
