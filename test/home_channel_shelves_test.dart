import 'package:flutter_test/flutter_test.dart';
import 'package:monvlog/data/catalog_repository.dart';
import 'package:monvlog/data/mock_catalog.dart';
import 'package:monvlog/data/models/curated_channel.dart';
import 'package:monvlog/data/youtube/youtube_api_client.dart';

void main() {
  test('mock home shelves start with Continue watching then named channels', () {
    final shelves = MockCatalog.shelves;
    expect(shelves, isNotEmpty);
    expect(shelves.first.id, 'continue');
    expect(shelves.first.title, 'Continue watching');

    final channelShelves = shelves.skip(1).toList();
    expect(channelShelves, isNotEmpty);
    for (final shelf in channelShelves) {
      expect(shelf.id, startsWith('channel_'));
      expect(shelf.title, isNotEmpty);
      expect(shelf.items, isNotEmpty);
      for (final item in shelf.items) {
        expect(item.channelName, shelf.title);
      }
    }
  });

  test('CatalogSnapshot.featuredItem skips Continue watching', () {
    final snapshot = CatalogSnapshot(
      shelves: MockCatalog.shelves,
      source: CatalogSource.mock,
      channels: const [],
    );
    final featured = snapshot.featuredItem;
    expect(featured, isNotNull);
    expect(featured!.channelName, 'Gremix');
    expect(featured.id, isNot(equals(MockCatalog.shelves.first.items.first.id)));
  });

  test('loadHomeShelves without API key returns named-channel mock layout', () async {
    final repo = CatalogRepository(
      api: YoutubeApiClient(apiKey: ''),
      curated: const CuratedCatalogConfig(
        version: 1,
        channels: [
          CuratedChannel(
            channelId: 'UCQXxhQHalYjwMictp1lUbtg',
            displayName: 'Gremix',
            category: 'daily',
            verified: true,
          ),
          CuratedChannel(
            channelId: 'UCzzzzzzzzzzzzzzzzzzzzzz',
            displayName: 'Admin Linked Channel',
            category: 'daily',
            verified: true,
          ),
        ],
      ),
    );

    final snapshot = await repo.loadHomeShelves();
    expect(snapshot.source, CatalogSource.mock);
    expect(snapshot.shelves.first.id, 'continue');
    expect(
      snapshot.shelves.any((s) => s.title == 'Gremix'),
      isTrue,
    );
    expect(
      snapshot.shelves.any((s) => s.title == 'Admin Linked Channel'),
      isTrue,
    );
  });
}
