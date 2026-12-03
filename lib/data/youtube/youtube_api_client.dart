import 'package:dio/dio.dart';

import '../models/video_item.dart';
import 'youtube_config.dart';
import 'youtube_id_parser.dart';
import 'youtube_search_models.dart';

/// Thin YouTube Data API v3 client (channels → uploads playlist → videos).
class YoutubeApiClient {
  YoutubeApiClient({
    Dio? dio,
    String? apiKey,
    this.baseUrl = 'https://www.googleapis.com/youtube/v3',
    Future<String?> Function(YoutubeChannelRef ref)? scrapePublicChannelId,
  })  : apiKey = apiKey ?? YoutubeConfig.apiKey,
        _scrapePublicChannelIdOverride = scrapePublicChannelId,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 20),
              ),
            );

  final Dio _dio;
  final String apiKey;
  final String baseUrl;
  final Future<String?> Function(YoutubeChannelRef ref)?
      _scrapePublicChannelIdOverride;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  /// `search.list` for channels (and optionally playlists) by name.
  /// When [apiKey] is missing, returns mock hits with [YoutubeSearchHit.isMock].
  Future<YoutubeChannelSearchResult> searchChannelsByName(
    String query, {
    int maxResults = 12,
    bool includePlaylists = true,
  }) async {
    final q = query.trim();
    if (q.isEmpty) {
      return const YoutubeChannelSearchResult(
        hits: [],
        isMock: false,
        message: '',
      );
    }

    if (!isConfigured) {
      return YoutubeChannelSearchResult(
        hits: _mockSearchHits(q),
        isMock: true,
        message:
            'YOUTUBE_API_KEY missing — showing mock search. Pass --dart-define=YOUTUBE_API_KEY=... for live results.',
      );
    }

    try {
      final channelHits = await _searchList(
        query: q,
        type: 'channel',
        maxResults: maxResults,
      );
      var hits = channelHits;
      if (includePlaylists) {
        final playlistHits = await _searchList(
          query: q,
          type: 'playlist',
          maxResults: (maxResults / 2).ceil().clamp(1, 25),
        );
        hits = [...channelHits, ...playlistHits];
      }
      return YoutubeChannelSearchResult(
        hits: hits,
        isMock: false,
        message: hits.isEmpty ? 'No channels found for “$q”.' : '',
      );
    } catch (e) {
      return YoutubeChannelSearchResult(
        hits: _mockSearchHits(q),
        isMock: true,
        message: 'YouTube search failed ($e) — showing mock results.',
      );
    }
  }

  Future<List<YoutubeSearchHit>> _searchList({
    required String query,
    required String type,
    required int maxResults,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/search',
      queryParameters: {
        'part': 'snippet',
        'q': query,
        'type': type,
        'maxResults': maxResults.clamp(1, 50),
        'key': apiKey,
      },
    );

    final items = response.data?['items'] as List<dynamic>? ?? const [];
    final hits = <YoutubeSearchHit>[];
    for (final raw in items) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final idMap = map['id'];
      final snippet = map['snippet'];
      if (idMap is! Map || snippet is! Map) continue;
      final sn = Map<String, dynamic>.from(snippet);
      final id = Map<String, dynamic>.from(idMap);
      final kind = type == 'playlist' ? 'playlist' : 'channel';
      final entityId = kind == 'playlist'
          ? (id['playlistId'] as String? ?? '')
          : (id['channelId'] as String? ?? sn['channelId'] as String? ?? '');
      if (entityId.isEmpty) continue;
      hits.add(
        YoutubeSearchHit(
          kind: kind,
          id: entityId,
          title: sn['title'] as String? ?? '',
          description: sn['description'] as String? ?? '',
          thumbnailUrl: _bestThumbnail(sn['thumbnails']),
          channelId: sn['channelId'] as String? ??
              (kind == 'channel' ? entityId : ''),
          channelTitle: sn['channelTitle'] as String? ?? '',
        ),
      );
    }
    return hits;
  }

  static List<YoutubeSearchHit> _mockSearchHits(String query) {
    final q = query.toLowerCase();
    const pool = <YoutubeSearchHit>[
      YoutubeSearchHit(
        kind: 'channel',
        id: 'UCQXxhQHalYjwMictp1lUbtg',
        title: 'Gremix',
        description: 'Mongolian daily vlogs (mock)',
        channelId: 'UCQXxhQHalYjwMictp1lUbtg',
        channelTitle: 'Gremix',
        thumbnailUrl: 'https://picsum.photos/seed/gremix/240/240',
        isMock: true,
      ),
      YoutubeSearchHit(
        kind: 'channel',
        id: 'UCIsvomXQNyFRjpAP_GyWI-Q',
        title: 'Tselmeg Vlog',
        description: 'Travel vlogs across Mongolia and Europe (mock)',
        channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
        channelTitle: 'Tselmeg Vlog',
        thumbnailUrl: 'https://picsum.photos/seed/tselmeg/240/240',
        isMock: true,
      ),
      YoutubeSearchHit(
        kind: 'channel',
        id: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
        title: 'Positive Mongolians',
        description: 'Community and daily life (mock)',
        channelId: 'UCXr6n3L8EDVQR-_EUJc-2Nw',
        channelTitle: 'Positive Mongolians',
        thumbnailUrl: 'https://picsum.photos/seed/posmongol/240/240',
        isMock: true,
      ),
      YoutubeSearchHit(
        kind: 'playlist',
        id: 'PLmonvlog_europe_tour_mock',
        title: 'Europe Tour Highlights',
        description: 'Curated travel playlist (mock)',
        channelId: 'UCIsvomXQNyFRjpAP_GyWI-Q',
        channelTitle: 'Tselmeg Vlog',
        thumbnailUrl: 'https://picsum.photos/seed/europetour/240/240',
        isMock: true,
      ),
      YoutubeSearchHit(
        kind: 'channel',
        id: 'UCdgDF-2qexbSiY43y9VucPQ',
        title: 'Damisuna',
        description: 'Food and travel adventures (mock)',
        channelId: 'UCdgDF-2qexbSiY43y9VucPQ',
        channelTitle: 'Damisuna',
        thumbnailUrl: 'https://picsum.photos/seed/damisuna/240/240',
        isMock: true,
      ),
    ];
    final filtered = pool
        .where(
          (h) =>
              h.title.toLowerCase().contains(q) ||
              h.description.toLowerCase().contains(q) ||
              h.channelTitle.toLowerCase().contains(q),
        )
        .toList();
    return filtered.isNotEmpty ? filtered : pool.take(3).toList();
  }

  /// `channels.list` — branding + uploads playlist ID.
  Future<List<YoutubeChannelMeta>> listChannels(List<String> channelIds) async {
    if (!isConfigured || channelIds.isEmpty) return const [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/channels',
      queryParameters: {
        'part': 'snippet,contentDetails',
        'id': channelIds.join(','),
        'key': apiKey,
        'maxResults': 50,
      },
    );

    final items = response.data?['items'] as List<dynamic>? ?? const [];
    return items
        .whereType<Map>()
        .map((raw) => YoutubeChannelMeta.fromJson(Map<String, dynamic>.from(raw)))
        .where((c) => c.id.isNotEmpty && c.uploadsPlaylistId.isNotEmpty)
        .toList();
  }

  /// Resolve a pasted channel URL / id / @handle into [YoutubeChannelMeta].
  ///
  /// Prefer `--dart-define=YOUTUBE_API_KEY=...` for reliable resolve.
  ///
  /// Without [apiKey]:
  /// - bare `/channel/UC…` still links with mock metadata
  /// - `@handle` / `/c/` / `/user/` / vanity: best-effort public page scrape for a
  ///   UC id; on failure → [YoutubeChannelResolveResult.needsApiKey] (paste UC id)
  Future<YoutubeChannelResolveResult> resolveChannel(
    YoutubeChannelRef ref,
  ) async {
    if (!isConfigured) {
      if (ref.isChannelId) {
        return YoutubeChannelResolveResult(
          channel: _mockChannelMeta(ref.value),
        );
      }

      // Best-effort: scrape public channel page for a UC id (no API quota).
      // Prefer YOUTUBE_API_KEY — scrape can fail on consent walls / layout changes.
      final scrapedId = await _scrapePublicChannelId(ref);
      if (scrapedId != null && scrapedId.isNotEmpty) {
        final meta = _mockChannelMeta(scrapedId);
        final handle = ref.kind == YoutubeChannelRefKind.handle
            ? ref.value
            : meta.handle;
        return YoutubeChannelResolveResult(
          channel: YoutubeChannelMeta(
            id: meta.id,
            title: meta.title,
            uploadsPlaylistId: meta.uploadsPlaylistId,
            description: meta.description,
            thumbnailUrl: meta.thumbnailUrl,
            handle: handle,
            customUrl: ref.kind == YoutubeChannelRefKind.handle
                ? '@${ref.value}'
                : ref.displayLabel,
            isMock: true,
          ),
        );
      }

      return const YoutubeChannelResolveResult(
        needsApiKey: true,
        message:
            'YOUTUBE_API_KEY missing — @handle /c/ /user/ /vanity need the API '
            '(or a /channel/UC… paste). '
            'Pass --dart-define=YOUTUBE_API_KEY=... or open the channel on '
            'YouTube → Share → copy the /channel/UC… link.',
      );
    }

    try {
      YoutubeChannelMeta? meta;
      switch (ref.kind) {
        case YoutubeChannelRefKind.channelId:
          meta = await _channelsListOne(id: ref.value);
        case YoutubeChannelRefKind.handle:
          meta = await _channelsListOne(forHandle: ref.value);
        case YoutubeChannelRefKind.username:
          meta = await _channelsListOne(forUsername: ref.value);
        case YoutubeChannelRefKind.customUrl:
        case YoutubeChannelRefKind.vanity:
          // /c/ and vanity slugs often match handle or legacy username; fall back to search.
          meta = await _channelsListOne(forHandle: ref.value) ??
              await _channelsListOne(forUsername: ref.value) ??
              await _searchChannelByName(ref.value);
      }

      if (meta == null || meta.id.isEmpty) {
        return YoutubeChannelResolveResult(
          message: 'No YouTube channel found for ${ref.displayLabel}.',
        );
      }
      return YoutubeChannelResolveResult(channel: meta);
    } catch (e) {
      return YoutubeChannelResolveResult(
        message: 'YouTube channel lookup failed ($e).',
      );
    }
  }

  YoutubeChannelMeta _mockChannelMeta(String channelId) {
    return YoutubeChannelMeta(
      id: channelId,
      title: 'Linked channel ($channelId)',
      uploadsPlaylistId: '',
      description:
          'Mock channel meta — pass --dart-define=YOUTUBE_API_KEY=... for live details.',
      thumbnailUrl: 'https://picsum.photos/seed/${channelId.hashCode}/240/240',
      handle: '',
      isMock: true,
    );
  }

  /// Best-effort extract of a UC id from the public youtube.com HTML.
  /// Returns null when the page cannot be fetched or no id is found.
  Future<String?> _scrapePublicChannelId(YoutubeChannelRef ref) async {
    final override = _scrapePublicChannelIdOverride;
    if (override != null) return override(ref);

    try {
      final pageDio = Dio(
        BaseOptions(
          baseUrl: 'https://www.youtube.com',
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          followRedirects: true,
          maxRedirects: 5,
          responseType: ResponseType.plain,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (compatible; MonVlog/1.0; +https://github.com/Magi888/MonVlog)',
            'Accept-Language': 'en-US,en;q=0.9',
          },
          validateStatus: (code) => code != null && code >= 200 && code < 400,
        ),
      );
      final response = await pageDio.get<String>(ref.publicPath);
      final body = response.data;
      if (body == null || body.isEmpty) return null;

      // Prefer canonical /channel/UC… links / redirects reflected in HTML.
      final patterns = <RegExp>[
        RegExp(r'"channelId"\s*:\s*"(UC[A-Za-z0-9_-]{20,})"'),
        RegExp(r'"externalId"\s*:\s*"(UC[A-Za-z0-9_-]{20,})"'),
        RegExp(r'/channel/(UC[A-Za-z0-9_-]{20,})'),
        RegExp(
          r'https?://(?:www\.)?youtube\.com/channel/(UC[A-Za-z0-9_-]{20,})',
        ),
      ];
      for (final pattern in patterns) {
        final match = pattern.firstMatch(body);
        final id = match?.group(1);
        if (id != null && YoutubeIdParser.parseChannelId(id) != null) {
          return id;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<YoutubeChannelMeta?> _channelsListOne({
    String? id,
    String? forHandle,
    String? forUsername,
  }) async {
    final queryParameters = <String, dynamic>{
      'part': 'snippet,contentDetails',
      'key': apiKey,
      'maxResults': 1,
      if (id != null) 'id': id,
      if (forHandle != null) 'forHandle': forHandle,
      if (forUsername != null) 'forUsername': forUsername,
    };

    final response = await _dio.get<Map<String, dynamic>>(
      '/channels',
      queryParameters: queryParameters,
    );
    final items = response.data?['items'] as List<dynamic>? ?? const [];
    if (items.isEmpty) return null;
    final raw = items.first;
    if (raw is! Map) return null;
    final meta = YoutubeChannelMeta.fromJson(Map<String, dynamic>.from(raw));
    return meta.id.isEmpty ? null : meta;
  }

  Future<YoutubeChannelMeta?> _searchChannelByName(String query) async {
    final hits = await _searchList(
      query: query,
      type: 'channel',
      maxResults: 1,
    );
    if (hits.isEmpty) return null;
    final hit = hits.first;
    if (hit.id.isEmpty) return null;
    return await _channelsListOne(id: hit.id) ??
        YoutubeChannelMeta(
          id: hit.id,
          title: hit.title,
          uploadsPlaylistId: '',
          description: hit.description,
          thumbnailUrl: hit.thumbnailUrl,
          handle: '',
        );
  }

  /// `playlists.list` — resolve title / channel for a playlist ID (URL link flow).
  /// When [apiKey] is missing, returns a mock meta so admin can still link IDs.
  Future<YoutubePlaylistMeta?> getPlaylist(String playlistId) async {
    final id = playlistId.trim();
    if (id.isEmpty) return null;

    if (!isConfigured) {
      return YoutubePlaylistMeta(
        id: id,
        title: 'Linked playlist ($id)',
        channelId: '',
        channelTitle: '',
        description: 'Mock playlist meta — pass YOUTUBE_API_KEY for live details.',
        thumbnailUrl: 'https://picsum.photos/seed/${id.hashCode}/480/270',
        isMock: true,
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/playlists',
        queryParameters: {
          'part': 'snippet',
          'id': id,
          'key': apiKey,
          'maxResults': 1,
        },
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      if (items.isEmpty) return null;
      final raw = items.first;
      if (raw is! Map) return null;
      return YoutubePlaylistMeta.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  /// `playlistItems.list` — recent uploads for a channel's uploads playlist.
  Future<List<VideoItem>> listPlaylistItems({
    required String playlistId,
    required String channelId,
    required String channelName,
    int maxResults = 8,
  }) async {
    if (!isConfigured || playlistId.isEmpty) return const [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/playlistItems',
      queryParameters: {
        'part': 'snippet,contentDetails',
        'playlistId': playlistId,
        'maxResults': maxResults.clamp(1, 50),
        'key': apiKey,
      },
    );

    final items = response.data?['items'] as List<dynamic>? ?? const [];
    final videos = <VideoItem>[];
    for (final raw in items) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final parsed = _videoFromPlaylistItem(
        map,
        channelId: channelId,
        channelName: channelName,
      );
      if (parsed != null) videos.add(parsed);
    }
    return videos;
  }

  /// `search.list` constrained to a single allowlisted `channelId`.
  Future<List<VideoItem>> searchByChannel({
    required String channelId,
    required String channelName,
    String query = '',
    int maxResults = 8,
  }) async {
    if (!isConfigured || channelId.isEmpty) return const [];

    final response = await _dio.get<Map<String, dynamic>>(
      '/search',
      queryParameters: {
        'part': 'snippet',
        'channelId': channelId,
        'type': 'video',
        'order': 'date',
        if (query.isNotEmpty) 'q': query,
        'maxResults': maxResults.clamp(1, 50),
        'key': apiKey,
      },
    );

    final items = response.data?['items'] as List<dynamic>? ?? const [];
    final videos = <VideoItem>[];
    for (final raw in items) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final idMap = map['id'];
      final videoId = idMap is Map
          ? (idMap['videoId'] as String? ?? '')
          : '';
      final snippet = map['snippet'];
      if (videoId.isEmpty || snippet is! Map) continue;
      final sn = Map<String, dynamic>.from(snippet);
      videos.add(
        VideoItem(
          id: videoId,
          title: sn['title'] as String? ?? '',
          channelName: sn['channelTitle'] as String? ?? channelName,
          channelId: sn['channelId'] as String? ?? channelId,
          thumbnailUrl: _bestThumbnail(sn['thumbnails']),
          description: sn['description'] as String? ?? '',
          publishedAt: DateTime.tryParse(sn['publishedAt'] as String? ?? ''),
        ),
      );
    }
    return videos;
  }

  /// Resolve an in-app playable video for an allowlisted official Live TV channel.
  ///
  /// Order (official YouTube only — never IPTV/M3U):
  /// 1. Data API / public page **currently live**
  /// 2. Known [preferredLiveVideoId] when live (or as backup VOD when offline)
  /// 3. Latest **completed** official live (`eventType=completed`)
  /// 4. Latest upload via API search / uploads playlist
  /// 5. Public channel RSS / streams page (best-effort; may fail on web CORS)
  Future<YoutubeLiveResolveResult> resolveLiveVideo({
    required String channelId,
    required String channelName,
    String preferredLiveVideoId = '',
    bool allowOfflineFallback = true,
  }) async {
    final preferred = preferredLiveVideoId.trim();

    final apiLive = await _searchLiveEvent(
      channelId: channelId,
      channelName: channelName,
      eventType: 'live',
      durationLabel: 'LIVE',
      source: YoutubeLiveResolveSource.apiSearch,
    );
    if (apiLive != null) return apiLive;

    final scrapedLive = await _scrapeLiveVideoId(channelId);
    if (scrapedLive != null && scrapedLive.isNotEmpty) {
      return YoutubeLiveResolveResult(
        video: VideoItem(
          id: scrapedLive,
          title: channelName,
          channelName: channelName,
          channelId: channelId,
          thumbnailUrl: 'https://i.ytimg.com/vi/$scrapedLive/hqdefault.jpg',
          durationLabel: 'LIVE',
        ),
        source: YoutubeLiveResolveSource.publicLivePage,
        isCurrentlyLive: true,
      );
    }

    if (preferred.isNotEmpty) {
      if (isConfigured) {
        final livePreferred = await _videosListIfLive(
          videoId: preferred,
          fallbackChannelId: channelId,
          fallbackChannelName: channelName,
        );
        if (livePreferred != null) {
          return YoutubeLiveResolveResult(
            video: livePreferred,
            source: YoutubeLiveResolveSource.knownVideoId,
            isCurrentlyLive: true,
          );
        }
      }
      if (allowOfflineFallback || !isConfigured) {
        return YoutubeLiveResolveResult(
          video: VideoItem(
            id: preferred,
            title: channelName,
            channelName: channelName,
            channelId: channelId,
            thumbnailUrl: 'https://i.ytimg.com/vi/$preferred/hqdefault.jpg',
            durationLabel: allowOfflineFallback ? 'Replay' : 'LIVE',
          ),
          source: YoutubeLiveResolveSource.knownVideoId,
          isCurrentlyLive: false,
        );
      }
    }

    if (!allowOfflineFallback) {
      return const YoutubeLiveResolveResult(video: null);
    }

    final completed = await _searchLiveEvent(
      channelId: channelId,
      channelName: channelName,
      eventType: 'completed',
      durationLabel: 'Replay',
      source: YoutubeLiveResolveSource.completedLive,
    );
    if (completed != null) return completed;

    final recent = await _latestChannelVideo(
      channelId: channelId,
      channelName: channelName,
    );
    if (recent != null) return recent;

    final streamsId = await _scrapeStreamsVideoId(channelId);
    if (streamsId != null && streamsId.isNotEmpty) {
      return YoutubeLiveResolveResult(
        video: VideoItem(
          id: streamsId,
          title: channelName,
          channelName: channelName,
          channelId: channelId,
          thumbnailUrl: 'https://i.ytimg.com/vi/$streamsId/hqdefault.jpg',
          durationLabel: 'Replay',
        ),
        source: YoutubeLiveResolveSource.publicStreamsPage,
        isCurrentlyLive: false,
      );
    }

    final rss = await _rssLatestVideo(
      channelId: channelId,
      channelName: channelName,
    );
    if (rss != null) return rss;

    return const YoutubeLiveResolveResult(video: null);
  }

  Future<YoutubeLiveResolveResult?> _searchLiveEvent({
    required String channelId,
    required String channelName,
    required String eventType,
    required String durationLabel,
    required YoutubeLiveResolveSource source,
  }) async {
    if (!isConfigured || !channelId.startsWith('UC')) return null;
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/search',
        queryParameters: {
          'part': 'snippet',
          'channelId': channelId,
          'type': 'video',
          'eventType': eventType,
          'order': 'date',
          'maxResults': 1,
          'key': apiKey,
        },
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      if (items.isEmpty || items.first is! Map) return null;
      final map = Map<String, dynamic>.from(items.first as Map);
      final idMap = map['id'];
      final videoId =
          idMap is Map ? (idMap['videoId'] as String? ?? '') : '';
      final snippet = map['snippet'];
      if (videoId.isEmpty || snippet is! Map) return null;
      final sn = Map<String, dynamic>.from(snippet);
      return YoutubeLiveResolveResult(
        video: VideoItem(
          id: videoId,
          title: sn['title'] as String? ?? channelName,
          channelName: sn['channelTitle'] as String? ?? channelName,
          channelId: sn['channelId'] as String? ?? channelId,
          thumbnailUrl: _bestThumbnail(sn['thumbnails']),
          description: sn['description'] as String? ?? '',
          durationLabel: durationLabel,
          publishedAt: DateTime.tryParse(sn['publishedAt'] as String? ?? ''),
        ),
        source: source,
        isCurrentlyLive: eventType == 'live',
      );
    } catch (_) {
      return null;
    }
  }

  Future<YoutubeLiveResolveResult?> _latestChannelVideo({
    required String channelId,
    required String channelName,
  }) async {
    if (!isConfigured || !channelId.startsWith('UC')) return null;
    try {
      final metas = await listChannels([channelId]);
      if (metas.isNotEmpty && metas.first.uploadsPlaylistId.isNotEmpty) {
        final uploads = await listPlaylistItems(
          playlistId: metas.first.uploadsPlaylistId,
          channelId: channelId,
          channelName: channelName,
          maxResults: 1,
        );
        if (uploads.isNotEmpty) {
          final v = uploads.first;
          return YoutubeLiveResolveResult(
            video: v.copyWith(
              durationLabel:
                  v.durationLabel.isNotEmpty ? v.durationLabel : 'Latest',
            ),
            source: YoutubeLiveResolveSource.channelUpload,
            isCurrentlyLive: false,
          );
        }
      }
      final hits = await searchByChannel(
        channelId: channelId,
        channelName: channelName,
        maxResults: 1,
      );
      if (hits.isEmpty) return null;
      final v = hits.first;
      return YoutubeLiveResolveResult(
        video: v.copyWith(
          durationLabel:
              v.durationLabel.isNotEmpty ? v.durationLabel : 'Latest',
        ),
        source: YoutubeLiveResolveSource.channelUpload,
        isCurrentlyLive: false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Public Atom feed — official uploads only (no API key). May fail on web CORS.
  Future<YoutubeLiveResolveResult?> _rssLatestVideo({
    required String channelId,
    required String channelName,
  }) async {
    final id = channelId.trim();
    if (!id.startsWith('UC')) return null;
    try {
      final pageDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          responseType: ResponseType.plain,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (compatible; MonVlog/1.0; +https://github.com/Magi888/MonVlog)',
            'Accept': 'application/atom+xml,application/xml,text/xml,*/*',
          },
          validateStatus: (code) => code != null && code >= 200 && code < 400,
        ),
      );
      final response = await pageDio.get<String>(
        'https://www.youtube.com/feeds/videos.xml',
        queryParameters: {'channel_id': id},
      );
      final body = response.data;
      if (body == null || body.isEmpty) return null;
      final match = RegExp(r'<yt:videoId>([A-Za-z0-9_-]{11})</yt:videoId>')
          .firstMatch(body);
      final videoId = match?.group(1);
      if (videoId == null || videoId.isEmpty) return null;
      final titleMatch = RegExp(r'<entry>[\s\S]*?<title>([^<]+)</title>')
          .firstMatch(body);
      final title = titleMatch?.group(1)?.trim();
      return YoutubeLiveResolveResult(
        video: VideoItem(
          id: videoId,
          title: (title != null && title.isNotEmpty) ? title : channelName,
          channelName: channelName,
          channelId: channelId,
          thumbnailUrl: 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
          durationLabel: 'Latest',
        ),
        source: YoutubeLiveResolveSource.channelRss,
        isCurrentlyLive: false,
      );
    } catch (_) {
      return null;
    }
  }

  /// Best-effort first video id on the channel Streams tab (past/upcoming lives).
  Future<String?> _scrapeStreamsVideoId(String channelId) async {
    final id = channelId.trim();
    if (!id.startsWith('UC')) return null;
    try {
      final pageDio = Dio(
        BaseOptions(
          baseUrl: 'https://www.youtube.com',
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          followRedirects: true,
          maxRedirects: 5,
          responseType: ResponseType.plain,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (compatible; MonVlog/1.0; +https://github.com/Magi888/MonVlog)',
            'Accept-Language': 'en-US,en;q=0.9',
          },
          validateStatus: (code) => code != null && code >= 200 && code < 400,
        ),
      );
      final response = await pageDio.get<String>('/channel/$id/streams');
      final body = response.data;
      if (body == null || body.isEmpty) return null;
      final match = RegExp(r'"videoId"\s*:\s*"([A-Za-z0-9_-]{11})"')
          .firstMatch(body);
      return match?.group(1);
    } catch (_) {
      return null;
    }
  }

  Future<VideoItem?> _videosListIfLive({
    required String videoId,
    required String fallbackChannelId,
    required String fallbackChannelName,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/videos',
        queryParameters: {
          'part': 'snippet',
          'id': videoId,
          'key': apiKey,
        },
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      if (items.isEmpty || items.first is! Map) return null;
      final map = Map<String, dynamic>.from(items.first as Map);
      final snippet = map['snippet'] is Map
          ? Map<String, dynamic>.from(map['snippet'] as Map)
          : const <String, dynamic>{};
      final broadcast =
          (snippet['liveBroadcastContent'] as String? ?? '').toLowerCase();
      // Strict: only play when YouTube marks the video as currently live.
      if (broadcast != 'live') return null;
      return VideoItem(
        id: videoId,
        title: snippet['title'] as String? ?? fallbackChannelName,
        channelName:
            snippet['channelTitle'] as String? ?? fallbackChannelName,
        channelId: snippet['channelId'] as String? ?? fallbackChannelId,
        thumbnailUrl: _bestThumbnail(snippet['thumbnails']),
        description: snippet['description'] as String? ?? '',
        durationLabel: 'LIVE',
        publishedAt:
            DateTime.tryParse(snippet['publishedAt'] as String? ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  /// Public `/channel/{id}/live` page — only returns an id when `isLiveNow` is true.
  Future<String?> _scrapeLiveVideoId(String channelId) async {
    final id = channelId.trim();
    if (!id.startsWith('UC')) return null;
    try {
      final pageDio = Dio(
        BaseOptions(
          baseUrl: 'https://www.youtube.com',
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
          followRedirects: true,
          maxRedirects: 5,
          responseType: ResponseType.plain,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (compatible; MonVlog/1.0; +https://github.com/Magi888/MonVlog)',
            'Accept-Language': 'en-US,en;q=0.9',
          },
          validateStatus: (code) => code != null && code >= 200 && code < 400,
        ),
      );
      final response = await pageDio.get<String>('/channel/$id/live');
      final body = response.data;
      if (body == null || body.isEmpty) return null;
      if (!body.contains('"isLiveNow":true') &&
          !body.contains('"isLiveNow": true')) {
        return null;
      }
      final match = RegExp(r'"videoId"\s*:\s*"([A-Za-z0-9_-]{11})"')
          .firstMatch(body);
      return match?.group(1);
    } catch (_) {
      return null;
    }
  }

  /// `videos.list` — duration, stats, fuller description.
  Future<List<VideoItem>> enrichVideos(List<VideoItem> videos) async {
    if (!isConfigured || videos.isEmpty) return videos;

    final byId = {for (final v in videos) v.id: v};
    final ids = byId.keys.where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return videos;

    final response = await _dio.get<Map<String, dynamic>>(
      '/videos',
      queryParameters: {
        'part': 'snippet,contentDetails,statistics',
        'id': ids.take(50).join(','),
        'key': apiKey,
      },
    );

    final items = response.data?['items'] as List<dynamic>? ?? const [];
    for (final raw in items) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final id = map['id'] as String? ?? '';
      final existing = byId[id];
      if (existing == null) continue;

      final snippet = map['snippet'] is Map
          ? Map<String, dynamic>.from(map['snippet'] as Map)
          : const <String, dynamic>{};
      final content = map['contentDetails'] is Map
          ? Map<String, dynamic>.from(map['contentDetails'] as Map)
          : const <String, dynamic>{};
      final stats = map['statistics'] is Map
          ? Map<String, dynamic>.from(map['statistics'] as Map)
          : const <String, dynamic>{};

      byId[id] = existing.copyWith(
        title: (snippet['title'] as String?)?.isNotEmpty == true
            ? snippet['title'] as String
            : existing.title,
        description: (snippet['description'] as String?)?.isNotEmpty == true
            ? snippet['description'] as String
            : existing.description,
        channelName: (snippet['channelTitle'] as String?)?.isNotEmpty == true
            ? snippet['channelTitle'] as String
            : existing.channelName,
        channelId: (snippet['channelId'] as String?)?.isNotEmpty == true
            ? snippet['channelId'] as String
            : existing.channelId,
        thumbnailUrl: _bestThumbnail(snippet['thumbnails']).isNotEmpty
            ? _bestThumbnail(snippet['thumbnails'])
            : existing.thumbnailUrl,
        durationLabel: formatIso8601Duration(
          content['duration'] as String? ?? '',
        ),
        publishedAt: DateTime.tryParse(snippet['publishedAt'] as String? ?? '') ??
            existing.publishedAt,
        viewCount: int.tryParse(stats['viewCount'] as String? ?? '') ??
            existing.viewCount,
      );
    }

    return videos.map((v) => byId[v.id] ?? v).toList();
  }

  static VideoItem? _videoFromPlaylistItem(
    Map<String, dynamic> item, {
    required String channelId,
    required String channelName,
  }) {
    final snippet = item['snippet'];
    final content = item['contentDetails'];
    if (snippet is! Map) return null;

    final sn = Map<String, dynamic>.from(snippet);
    final resource = sn['resourceId'];
    var videoId = '';
    if (resource is Map) {
      videoId = resource['videoId'] as String? ?? '';
    }
    if (videoId.isEmpty && content is Map) {
      videoId = content['videoId'] as String? ?? '';
    }
    if (videoId.isEmpty) return null;

    return VideoItem(
      id: videoId,
      title: sn['title'] as String? ?? '',
      channelName: sn['channelTitle'] as String? ?? channelName,
      channelId: sn['channelId'] as String? ?? channelId,
      thumbnailUrl: _bestThumbnail(sn['thumbnails']),
      description: sn['description'] as String? ?? '',
      publishedAt: DateTime.tryParse(sn['publishedAt'] as String? ?? ''),
    );
  }

  static String _bestThumbnail(Object? thumbnails) {
    if (thumbnails is! Map) return '';
    final map = Map<String, dynamic>.from(thumbnails);
    for (final key in ['maxres', 'standard', 'high', 'medium', 'default']) {
      final entry = map[key];
      if (entry is Map && entry['url'] is String) {
        return entry['url'] as String;
      }
    }
    return '';
  }

  /// Parses ISO-8601 duration (`PT1H2M3S`) into `h:mm:ss` / `m:ss`.
  static String formatIso8601Duration(String iso) {
    if (iso.isEmpty) return '';
    final match = RegExp(
      r'^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$',
    ).firstMatch(iso);
    if (match == null) return '';
    final hours = int.tryParse(match.group(1) ?? '') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '') ?? 0;
    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class YoutubeChannelMeta {
  const YoutubeChannelMeta({
    required this.id,
    required this.title,
    required this.uploadsPlaylistId,
    this.description = '',
    this.thumbnailUrl = '',
    this.handle = '',
    this.customUrl = '',
    this.isMock = false,
  });

  final String id;
  final String title;
  final String uploadsPlaylistId;
  final String description;
  final String thumbnailUrl;
  final String handle;
  final String customUrl;
  final bool isMock;

  factory YoutubeChannelMeta.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final snippet = json['snippet'] is Map
        ? Map<String, dynamic>.from(json['snippet'] as Map)
        : const <String, dynamic>{};
    final content = json['contentDetails'] is Map
        ? Map<String, dynamic>.from(json['contentDetails'] as Map)
        : const <String, dynamic>{};
    final related = content['relatedPlaylists'] is Map
        ? Map<String, dynamic>.from(content['relatedPlaylists'] as Map)
        : const <String, dynamic>{};
    final rawHandle = (snippet['customUrl'] as String? ?? '').trim();
    final handle = rawHandle.startsWith('@')
        ? rawHandle.substring(1)
        : rawHandle;
    return YoutubeChannelMeta(
      id: id,
      title: snippet['title'] as String? ?? '',
      uploadsPlaylistId: related['uploads'] as String? ?? '',
      description: snippet['description'] as String? ?? '',
      thumbnailUrl: YoutubeApiClient._bestThumbnail(snippet['thumbnails']),
      handle: handle,
      customUrl: rawHandle,
    );
  }
}

/// Outcome of [YoutubeApiClient.resolveChannel].
class YoutubeChannelResolveResult {
  const YoutubeChannelResolveResult({
    this.channel,
    this.needsApiKey = false,
    this.message = '',
  });

  final YoutubeChannelMeta? channel;
  final bool needsApiKey;
  final String message;

  bool get isSuccess => channel != null && channel!.id.isNotEmpty;
}

enum YoutubeLiveResolveSource {
  none,
  knownVideoId,
  apiSearch,
  publicLivePage,
  completedLive,
  channelUpload,
  publicStreamsPage,
  channelRss,
}

/// Outcome of [YoutubeApiClient.resolveLiveVideo].
class YoutubeLiveResolveResult {
  const YoutubeLiveResolveResult({
    this.video,
    this.source = YoutubeLiveResolveSource.none,
    this.isCurrentlyLive = false,
  });

  final VideoItem? video;
  final YoutubeLiveResolveSource source;

  /// True only when the resolved item is a live broadcast right now.
  final bool isCurrentlyLive;

  bool get isLive => video != null && (video!.id).isNotEmpty;

  bool get hasPlayableVideo => isLive;
}

class YoutubePlaylistMeta {
  const YoutubePlaylistMeta({
    required this.id,
    required this.title,
    required this.channelId,
    this.channelTitle = '',
    this.description = '',
    this.thumbnailUrl = '',
    this.isMock = false,
  });

  final String id;
  final String title;
  final String channelId;
  final String channelTitle;
  final String description;
  final String thumbnailUrl;
  final bool isMock;

  factory YoutubePlaylistMeta.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final snippet = json['snippet'] is Map
        ? Map<String, dynamic>.from(json['snippet'] as Map)
        : const <String, dynamic>{};
    return YoutubePlaylistMeta(
      id: id,
      title: snippet['title'] as String? ?? '',
      channelId: snippet['channelId'] as String? ?? '',
      channelTitle: snippet['channelTitle'] as String? ?? '',
      description: snippet['description'] as String? ?? '',
      thumbnailUrl: YoutubeApiClient._bestThumbnail(snippet['thumbnails']),
    );
  }
}
