import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Open a YouTube watch URL outside the in-app player when needed.
///
/// - **Web / PC Chrome:** opens a new browser tab.
/// - **Android TV / phone:** prefers the YouTube app via Intent.
/// - **tvOS / other:** no Intent pattern — callers stay in-app (see docs/tvos.md).
class YoutubeIntent {
  static Uri watchUri(String videoId) =>
      Uri.parse('https://www.youtube.com/watch?v=$videoId');

  static Future<bool> openWatchUrl(String videoId) async {
    final uri = watchUri(videoId);

    if (kIsWeb) {
      try {
        return await launchUrl(uri, webOnlyWindowName: '_blank');
      } catch (e) {
        debugPrint('YoutubeIntent web launch failed: $e');
        return false;
      }
    }

    if (defaultTargetPlatform != TargetPlatform.android) {
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('YoutubeIntent launch failed: $e');
        return false;
      }
    }

    try {
      final intent = AndroidIntent(
        action: 'action_view',
        data: uri.toString(),
      );
      await intent.launch();
      return true;
    } on PlatformException catch (e) {
      debugPrint('YoutubeIntent failed: $e');
      return false;
    }
  }
}
