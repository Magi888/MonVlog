import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:monvlog/app/theme.dart';
import 'package:monvlog/data/catalog_providers.dart';
import 'package:monvlog/data/catalog_repository.dart';
import 'package:monvlog/data/mock_catalog.dart';
import 'package:monvlog/data/models/curated_channel.dart';
import 'package:monvlog/data/models/live_tv_source.dart';
import 'package:monvlog/features/tv/tv_shell.dart';
import 'package:monvlog/l10n/app_localizations.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    setTestLocaleEnglish();
  });

  testWidgets('TV shell shows left rail and mock shelves', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(),
          homeCatalogProvider.overrideWith((ref) async {
            return CatalogSnapshot(
              shelves: MockCatalog.shelves,
              channels: const <CuratedChannel>[],
              source: CatalogSource.mock,
            );
          }),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: MonVlogTheme.dark,
          home: const TvShell(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Creators'), findsOneWidget);
    expect(find.text('Live TV'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('FEATURED'), findsOneWidget);
    expect(find.text('Continue watching'), findsOneWidget);
    // Scroll to bring named channel shelves into the lazy sliver cache.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Gremix'), findsWidgets);
    expect(find.text('Positive Mongolians'), findsWidgets);
  });

  testWidgets('TV rail Creators and Settings are reachable', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(),
          homeCatalogProvider.overrideWith((ref) async {
            return CatalogSnapshot(
              shelves: MockCatalog.shelves,
              channels: const <CuratedChannel>[],
              source: CatalogSource.mock,
            );
          }),
          curatedCatalogProvider.overrideWith((ref) async {
            return const CuratedCatalogConfig(
              version: 1,
              channels: [
                CuratedChannel(
                  channelId: 'UCQXxhQHalYjwMictp1lUbtg',
                  displayName: 'Gremix',
                  category: 'daily',
                  verified: true,
                  handle: '@GremixBn',
                ),
              ],
            );
          }),
          liveTvCatalogProvider.overrideWith((ref) async {
            return const LiveTvCatalogConfig(
              version: 1,
              stations: [
                LiveTvSource(
                  id: 'mnb',
                  displayName: 'MNB (МҮОНРТ)',
                  kind: 'youtubeLive',
                  youtubeChannelId: 'UCwtT_d7LZ8BJpiDXHV5RaAw',
                  handle: '@MongolianNationalBroadcaster',
                  enabled: true,
                  verified: true,
                ),
                LiveTvSource(
                  id: 'mongol-tv',
                  displayName: 'Mongol TV',
                  kind: 'youtubeLive',
                  youtubeChannelId: 'UC8w7GJOx4Y4MA4TQ3r3GrvA',
                  handle: '@Mongol_TVHD',
                  enabled: true,
                  verified: true,
                ),
              ],
            );
          }),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: MonVlogTheme.dark,
          home: const TvShell(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Creators'));
    await tester.pumpAndSettle();
    expect(find.text('Gremix'), findsOneWidget);

    await tester.tap(find.text('Live TV'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Official Mongolian YouTube Live stations. Tap to play in-app (live when on air, otherwise latest official stream).',
      ),
      findsOneWidget,
    );
    expect(find.text('MNB (МҮОНРТ)'), findsOneWidget);
    expect(find.text('Mongol TV'), findsOneWidget);
    expect(
      find.text(
        'More stations need rights or official streams before they can be added. No IPTV / M3U imports.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsWidgets);
    expect(find.text('Admin sign-in'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Open catalog admin'), findsNothing);
  });
}
