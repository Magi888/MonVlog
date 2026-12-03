import 'models/shelf.dart';
import 'models/video_item.dart';

/// Offline/dev catalog used when `YOUTUBE_API_KEY` is missing or the live
/// YouTube request fails.
///
/// Home layout: **Continue watching** first, then one shelf per channel name.
/// Video ids are **real public** uploads from curated Mongolian creators so
/// the in-app `/play` iframe works on PC Chrome without an API key.
/// Sample [VideoItem.publishedAt] values stand in when the API is offline;
/// live catalog prefers the real YouTube `snippet.publishedAt`.
///
/// [shelves] is the baked sample set. Prefer building home rails from the
/// merged curated allowlist (asset + admin local overrides) so newly linked
/// channels appear without editing this file / rebuilding the app.
class MockCatalog {
  static Shelf get continueWatching => shelves.firstWhere(
        (s) => s.id == 'continue',
        orElse: () => const Shelf(
          id: 'continue',
          title: 'Continue watching',
          items: [],
        ),
      );

  /// Sample shelf for a known channel id, if present in the baked catalog.
  static Shelf? channelShelf(String channelId) {
    final id = 'channel_$channelId';
    for (final shelf in shelves) {
      if (shelf.id == id) return shelf;
    }
    return null;
  }

  static final List<Shelf> shelves = [
    Shelf(
      id: 'continue',
      title: 'Continue watching',
      items: [
        VideoItem(
          id: '7U4sG2AMziw',
          title: 'Gremix — continue',
          channelName: 'Gremix',
          channelId: 'UCQXxhQHalYjwMictp1lUbtg',
          thumbnailUrl: 'https://i.ytimg.com/vi/7U4sG2AMziw/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample continue-watching placeholder.',
          publishedAt: DateTime.utc(2024, 4, 11),
        ),
        VideoItem(
          id: 'zdw0vSyv9DA',
          title: 'Positive Mongolians — continue',
          channelName: 'Positive Mongolians',
          channelId: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
          thumbnailUrl: 'https://i.ytimg.com/vi/zdw0vSyv9DA/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample continue-watching placeholder.',
          publishedAt: DateTime.utc(2024, 3, 30),
        ),
      ],
    ),
    Shelf(
      id: 'channel_UCQXxhQHalYjwMictp1lUbtg',
      title: 'Gremix',
      items: [
        VideoItem(
          id: 'zcTwcdc3fYw',
          title: 'Gremix — latest vlog',
          channelName: 'Gremix',
          channelId: 'UCQXxhQHalYjwMictp1lUbtg',
          thumbnailUrl: 'https://i.ytimg.com/vi/zcTwcdc3fYw/hqdefault.jpg',
          durationLabel: '',
          description:
              'Sample Gremix upload for offline/dev play (no API key).',
          publishedAt: DateTime.utc(2024, 11, 12),
        ),
        VideoItem(
          id: 'fHcKlw92w2Q',
          title: 'Gremix — more',
          channelName: 'Gremix',
          channelId: 'UCQXxhQHalYjwMictp1lUbtg',
          thumbnailUrl: 'https://i.ytimg.com/vi/fHcKlw92w2Q/hqdefault.jpg',
          durationLabel: '',
          description: 'Another Gremix sample for shelves.',
          publishedAt: DateTime.utc(2024, 8, 22),
        ),
        VideoItem(
          id: 'IGiL6L8nWqk',
          title: 'Gremix — new',
          channelName: 'Gremix',
          channelId: 'UCQXxhQHalYjwMictp1lUbtg',
          thumbnailUrl: 'https://i.ytimg.com/vi/IGiL6L8nWqk/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample shelf item (offline/dev).',
          publishedAt: DateTime.utc(2025, 2, 14),
        ),
      ],
    ),
    Shelf(
      id: 'channel_UCXr6n3L8EDVQR-_EUJc-2Nw',
      title: 'Positive Mongolians',
      items: [
        VideoItem(
          id: 'U_Li6WMJvd4',
          title: 'Positive Mongolians — latest',
          channelName: 'Positive Mongolians',
          channelId: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
          thumbnailUrl: 'https://i.ytimg.com/vi/U_Li6WMJvd4/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample Positive Mongolians upload for offline/dev play.',
          publishedAt: DateTime.utc(2024, 10, 3),
        ),
        VideoItem(
          id: '1H-Nz8fdAgg',
          title: 'Positive Mongolians — new',
          channelName: 'Positive Mongolians',
          channelId: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
          thumbnailUrl: 'https://i.ytimg.com/vi/1H-Nz8fdAgg/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample shelf item (offline/dev).',
          publishedAt: DateTime.utc(2025, 1, 8),
        ),
        VideoItem(
          id: '2moen0V_LxU',
          title: 'Positive Mongolians — travel',
          channelName: 'Positive Mongolians',
          channelId: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
          thumbnailUrl: 'https://i.ytimg.com/vi/2moen0V_LxU/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample travel shelf item (offline/dev).',
          publishedAt: DateTime.utc(2024, 5, 27),
        ),
      ],
    ),
    Shelf(
      id: 'channel_UCIsvomXQNyFRjpAP_GyWI-Q',
      title: 'Tselmeg Vlog',
      items: [
        VideoItem(
          id: 'IZXMogdYXKc',
          title: 'Tselmeg Vlog — latest',
          channelName: 'Tselmeg Vlog',
          channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
          thumbnailUrl: 'https://i.ytimg.com/vi/IZXMogdYXKc/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample Tselmeg travel vlog for offline/dev play.',
          publishedAt: DateTime.utc(2024, 9, 18),
        ),
        VideoItem(
          id: 'jui4vnsrC0w',
          title: 'Tselmeg Vlog — new',
          channelName: 'Tselmeg Vlog',
          channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
          thumbnailUrl: 'https://i.ytimg.com/vi/jui4vnsrC0w/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample shelf item (offline/dev).',
          publishedAt: DateTime.utc(2025, 3, 1),
        ),
        VideoItem(
          id: 'itM2CaR7GLY',
          title: 'Tselmeg — travel',
          channelName: 'Tselmeg Vlog',
          channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
          thumbnailUrl: 'https://i.ytimg.com/vi/itM2CaR7GLY/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample travel shelf item (offline/dev).',
          publishedAt: DateTime.utc(2024, 7, 5),
        ),
        VideoItem(
          id: 'PjB_ic1J7hM',
          title: 'Tselmeg — on the road',
          channelName: 'Tselmeg Vlog',
          channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
          thumbnailUrl: 'https://i.ytimg.com/vi/PjB_ic1J7hM/hqdefault.jpg',
          durationLabel: '',
          description: 'Sample travel shelf item (offline/dev).',
          publishedAt: DateTime.utc(2024, 6, 19),
        ),
      ],
    ),
  ];
}
