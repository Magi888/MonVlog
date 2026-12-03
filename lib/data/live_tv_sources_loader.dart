import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import 'models/live_tv_source.dart';
import 'youtube/youtube_config.dart';

/// Loads the Live TV allowlist from in-repo asset or optional remote URL.
///
/// Same mental model as [CuratedChannelsLoader]: checked-in JSON by default,
/// admin-editable via `--dart-define=LIVE_TV_SOURCES_URL=...`.
class LiveTvSourcesLoader {
  LiveTvSourcesLoader({
    Dio? dio,
    AssetBundle? bundle,
    this.assetPath = 'assets/config/live_tv_sources.json',
  })  : _dio = dio ?? Dio(),
        _bundle = bundle ?? rootBundle;

  final Dio _dio;
  final AssetBundle _bundle;
  final String assetPath;

  Future<LiveTvCatalogConfig> load({String? remoteUrl}) async {
    final url = (remoteUrl ?? YoutubeConfig.liveTvSourcesUrl).trim();
    if (url.isNotEmpty) {
      try {
        final response = await _dio.get<dynamic>(url);
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return LiveTvCatalogConfig.fromJson(data);
        }
        if (data is Map) {
          return LiveTvCatalogConfig.fromJson(Map<String, dynamic>.from(data));
        }
        if (data is String) {
          return LiveTvCatalogConfig.fromJson(
            jsonDecode(data) as Map<String, dynamic>,
          );
        }
      } catch (_) {
        // Fall through to in-repo asset.
      }
    }
    return loadFromAsset();
  }

  Future<LiveTvCatalogConfig> loadFromAsset() async {
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('live_tv_sources.json root must be an object');
    }
    return LiveTvCatalogConfig.fromJson(Map<String, dynamic>.from(decoded));
  }

  /// Sync parse helper for unit tests (no asset / network).
  static LiveTvCatalogConfig parseJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('live tv sources root must be an object');
    }
    return LiveTvCatalogConfig.fromJson(Map<String, dynamic>.from(decoded));
  }
}
