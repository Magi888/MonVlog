/// One curated official Live TV source (YouTube Live or known official live id).
class LiveTvSource {
  const LiveTvSource({
    required this.id,
    required this.displayName,
    required this.kind,
    required this.youtubeChannelId,
    required this.enabled,
    required this.verified,
    this.handle = '',
    this.liveVideoId = '',
    this.officialSite = '',
    this.notes = '',
  });

  final String id;
  final String displayName;

  /// `youtubeLive` | `externalOfficialUrl` (external reserved; MVP plays YouTube only).
  final String kind;
  final String youtubeChannelId;
  final String handle;

  /// Optional known official public live video id (admin/remote). Empty → detect live.
  final String liveVideoId;
  final String officialSite;
  final bool enabled;
  final bool verified;
  final String notes;

  bool get isPlayableYoutube =>
      enabled &&
      verified &&
      kind == 'youtubeLive' &&
      youtubeChannelId.startsWith('UC');

  factory LiveTvSource.fromJson(Map<String, dynamic> json) {
    return LiveTvSource(
      id: json['id'] as String? ?? '',
      displayName: json['displayName'] as String? ?? '',
      kind: json['kind'] as String? ?? 'youtubeLive',
      youtubeChannelId: json['youtubeChannelId'] as String? ?? '',
      handle: json['handle'] as String? ?? '',
      liveVideoId: json['liveVideoId'] as String? ?? '',
      officialSite: json['officialSite'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      verified: json['verified'] as bool? ?? false,
      notes: json['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'kind': kind,
        'youtubeChannelId': youtubeChannelId,
        'handle': handle,
        'liveVideoId': liveVideoId,
        'officialSite': officialSite,
        'enabled': enabled,
        'verified': verified,
        'notes': notes,
      };
}

/// Parsed live-TV catalog document (in-repo JSON or remote).
class LiveTvCatalogConfig {
  const LiveTvCatalogConfig({
    required this.version,
    required this.stations,
    this.source = 'in-repo',
    this.policy = '',
  });

  final int version;
  final String source;
  final String policy;
  final List<LiveTvSource> stations;

  /// Stations safe to show and attempt YouTube Live playback for.
  List<LiveTvSource> get playable =>
      stations.where((s) => s.isPlayableYoutube).toList();

  factory LiveTvCatalogConfig.fromJson(Map<String, dynamic> json) {
    final raw = json['stations'];
    final list = <LiveTvSource>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          list.add(LiveTvSource.fromJson(item));
        } else if (item is Map) {
          list.add(LiveTvSource.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return LiveTvCatalogConfig(
      version: json['version'] is int ? json['version'] as int : 1,
      source: json['source'] as String? ?? 'in-repo',
      policy: json['policy'] as String? ?? '',
      stations: list,
    );
  }
}
