import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../platform/android_tv.dart';

/// Rough form-factor helpers for phone vs living-room / PC layouts.
class FormFactor {
  /// Test-only: treat the host as web so desktop Chrome thresholds can be
  /// exercised under `flutter test` (where [kIsWeb] is always false).
  @visibleForTesting
  static bool debugPretendWeb = false;

  static bool get _isWeb => kIsWeb || debugPretendWeb;

  /// Wide living-room / PC browser viewport → Netflix TV shell (no phone bar).
  ///
  /// Also true when the Android host reports television UI mode (leanback),
  /// even if MediaQuery size is atypical after rotation or overscan.
  ///
  /// Phone-sized Chrome windows and narrow emulators keep the Community /
  /// Watch / Profile bottom menu. Full PC Chrome uses the Netflix shell so
  /// catalog + play are usable on a desktop monitor.
  static bool isTvLayout(BuildContext context) {
    if (AndroidTv.isTelevision) return true;
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;

    // Desktop web: Netflix watch surface once the window is clearly PC-wide
    // (not a phone emulator flag like `--window-size=390,844`).
    if (_isWeb && landscape && size.width >= 1024 && size.height >= 640) {
      return true;
    }

    // Native / TV emulator leanback canvas (720p+ landscape).
    return landscape && size.width >= 1280 && size.height >= 720;
  }

  static bool isPhoneLayout(BuildContext context) => !isTvLayout(context);

  /// Mouse-first desktop Chrome (wide web window), not phone/TV emulator.
  static bool isDesktopWeb(BuildContext context) =>
      _isWeb && isTvLayout(context);
}
