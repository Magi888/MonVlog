import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monvlog/data/live_tv_sources_loader.dart';
import 'package:monvlog/data/models/live_tv_source.dart';
import 'package:monvlog/data/youtube/youtube_api_client.dart';
import 'package:monvlog/data/youtube/youtube_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('in-repo live_tv_sources.json loads verified official stations only',
      () async {
    final raw =
        await rootBundle.loadString('assets/config/live_tv_sources.json');
    final config = LiveTvSourcesLoader.parseJsonString(raw);

    expect(config.version, 1);
    expect(config.playable.length, greaterThanOrEqualTo(5));
    expect(
      config.playable.every((s) => s.youtubeChannelId.startsWith('UC')),
      isTrue,
    );
    expect(config.playable.every((s) => s.kind == 'youtubeLive'), isTrue);
    expect(config.playable.every((s) => s.enabled && s.verified), isTrue);
    // No pirate/HLS fields in seed.
    expect(raw.toLowerCase().contains('.m3u'), isFalse);
    expect(raw.toLowerCase().contains('iptv'), isFalse);

    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    expect(decoded['policy'], isA<String>());
    expect((decoded['policy'] as String).isNotEmpty, isTrue);
  });

  test('disabled or unverified stations are excluded from playable', () {
    const raw = '''
{
  "version": 1,
  "stations": [
    {
      "id": "ok",
      "displayName": "OK",
      "kind": "youtubeLive",
      "youtubeChannelId": "UCwtT_d7LZ8BJpiDXHV5RaAw",
      "enabled": true,
      "verified": true
    },
    {
      "id": "off",
      "displayName": "Off",
      "kind": "youtubeLive",
      "youtubeChannelId": "UC8w7GJOx4Y4MA4TQ3r3GrvA",
      "enabled": false,
      "verified": true
    },
    {
      "id": "hls",
      "displayName": "Needs deal",
      "kind": "externalOfficialUrl",
      "youtubeChannelId": "",
      "enabled": true,
      "verified": true
    }
  ]
}
''';
    final config = LiveTvSourcesLoader.parseJsonString(raw);
    expect(config.playable.map((s) => s.id), ['ok']);
  });

  test('resolveLiveVideo uses preferred id without API key', () async {
    // YoutubeConfig.apiKey is compile-time; without a key the client still
    // accepts an admin-known official liveVideoId as in-app playback.
    expect(YoutubeConfig.hasApiKey, isFalse);
    final api = YoutubeApiClient();
    final result = await api.resolveLiveVideo(
      channelId: 'UCwtT_d7LZ8BJpiDXHV5RaAw',
      channelName: 'MNB',
      preferredLiveVideoId: 'dQw4w9wgXcQ',
    );
    expect(result.hasPlayableVideo, isTrue);
    expect(result.video?.id, 'dQw4w9wgXcQ');
    expect(result.source, YoutubeLiveResolveSource.knownVideoId);
  });

  test('resolveLiveVideo offline fallback finds official MNB video when possible',
      () async {
    expect(YoutubeConfig.hasApiKey, isFalse);
    final api = YoutubeApiClient();
    final result = await api.resolveLiveVideo(
      channelId: 'UCwtT_d7LZ8BJpiDXHV5RaAw',
      channelName: 'MNB',
      allowOfflineFallback: true,
    );
    // Public streams/RSS usually works in CI with egress; skip soft if blocked.
    if (!result.hasPlayableVideo) return;
    expect(result.video?.id, isNotEmpty);
    expect(result.video!.id.length, 11);
    expect(
      result.source,
      anyOf(
        YoutubeLiveResolveSource.channelRss,
        YoutubeLiveResolveSource.publicStreamsPage,
        YoutubeLiveResolveSource.publicLivePage,
        YoutubeLiveResolveSource.completedLive,
        YoutubeLiveResolveSource.channelUpload,
      ),
    );
  });

  test('resolveLiveVideo can refuse offline fallback', () async {
    expect(YoutubeConfig.hasApiKey, isFalse);
    final api = YoutubeApiClient();
    final result = await api.resolveLiveVideo(
      channelId: 'UCwtT_d7LZ8BJpiDXHV5RaAw',
      channelName: 'MNB',
      allowOfflineFallback: false,
    );
    // Without a preferred id and without allowing replay, only true live counts.
    if (result.hasPlayableVideo) {
      expect(result.isCurrentlyLive, isTrue);
    }
  });

  test('LiveTvSource.fromJson defaults safely', () {
    final source = LiveTvSource.fromJson(const {});
    expect(source.isPlayableYoutube, isFalse);
    expect(source.enabled, isFalse);
    expect(source.verified, isFalse);
  });
}
