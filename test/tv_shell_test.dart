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
    expect(find.text('Featured'), findsOneWidget);
    // Scroll to bring lower shelves into the lazy sliver cache.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('New from creators'), findsOneWidget);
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
        'Official Mongolian live TV — coming soon. Curated public streams only.',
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
