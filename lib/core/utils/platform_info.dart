import 'dart:io';

import 'package:flutter/foundation.dart';

/// Helper terpusat untuk pengecekan platform dan lingkungan pengujian.
class PlatformInfo {
  PlatformInfo._();

  static bool get isFlutterTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static bool get isWindows => !kIsWeb && Platform.isWindows;

  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  /// Mengembalikan true bila berjalan di runtime Android sungguhan (bukan widget test).
  static bool get isAndroidRuntime => isAndroid && !isFlutterTest;

  /// Mengembalikan true bila berjalan di runtime Windows sungguhan (bukan widget test).
  static bool get isWindowsRuntime => isWindows && !isFlutterTest;
}
