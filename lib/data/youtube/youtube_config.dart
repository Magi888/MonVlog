/// Compile-time YouTube / catalog config via `--dart-define`.
///
/// ```sh
/// flutter run --dart-define=YOUTUBE_API_KEY=YOUR_KEY
/// # optional remote allowlists:
/// flutter run --dart-define=YOUTUBE_API_KEY=YOUR_KEY \
///   --dart-define=CURATED_CHANNELS_URL=https://example.com/curated_channels.json \
///   --dart-define=LIVE_TV_SOURCES_URL=https://example.com/live_tv_sources.json
/// ```
class YoutubeConfig {
  YoutubeConfig._();

  static const String apiKey = String.fromEnvironment(
    'YOUTUBE_API_KEY',
    defaultValue: '',
  );

  /// Optional HTTPS URL that returns the same JSON shape as
  /// `assets/config/curated_channels.json`. Empty → load in-repo asset.
  static const String curatedChannelsUrl = String.fromEnvironment(
    'CURATED_CHANNELS_URL',
    defaultValue: '',
  );

  /// Optional HTTPS URL that returns the same JSON shape as
  /// `assets/config/live_tv_sources.json`. Empty → load in-repo asset.
  static const String liveTvSourcesUrl = String.fromEnvironment(
    'LIVE_TV_SOURCES_URL',
    defaultValue: '',
  );

  static bool get hasApiKey => apiKey.trim().isNotEmpty;

  static bool get hasRemoteCuratedUrl => curatedChannelsUrl.trim().isNotEmpty;

  static bool get hasRemoteLiveTvUrl => liveTvSourcesUrl.trim().isNotEmpty;
}
