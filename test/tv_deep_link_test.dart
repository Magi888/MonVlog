import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:monvlog/app/app.dart';
import 'package:monvlog/app/router.dart';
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

  List<Override> catalogOverrides() => [
        ...localeOverrides(),
        homeCatalogProvider.overrideWith((ref) async {
          return CatalogSnapshot(
            shelves: MockCatalog.shelves,
            channels: const <CuratedChannel>[],
            source: CatalogSource.mock,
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
            ],
          );
        }),
      ];

  testWidgets('/tv/live cold start opens Live TV (not Home shelves)',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/tv/live',
      routes: [
        GoRoute(
          path: '/tv',
          pageBuilder: (context, state) => const NoTransitionPage<void>(
            child: TvShell(),
          ),
        ),
        GoRoute(
          path: '/tv/live',
          pageBuilder: (context, state) => const NoTransitionPage<void>(
            child: TvShell(initialSection: 3),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: catalogOverrides(),
        child: MaterialApp.router(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: MonVlogTheme.dark,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/tv/live');
    expect(find.text('Live TV'), findsWidgets);
    expect(find.text('MNB (МҮОНРТ)'), findsOneWidget);
    expect(find.text('FEATURED'), findsNothing);
  });

  testWidgets('selecting Live TV updates URL to /tv/live', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/tv',
      routes: [
        for (var i = 0; i < TvShell.sectionPaths.length; i++)
          GoRoute(
            path: TvShell.sectionPaths[i],
            pageBuilder: (context, state) => NoTransitionPage<void>(
              child: TvShell(initialSection: i),
            ),
          ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: catalogOverrides(),
        child: MaterialApp.router(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: MonVlogTheme.dark,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FEATURED'), findsOneWidget);

    await tester.tap(find.text('Live TV'));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, '/tv/live');
    expect(find.text('MNB (МҮОНРТ)'), findsOneWidget);
    expect(find.text('FEATURED'), findsNothing);
  });

  testWidgets('app router maps each TV section path to the right tab',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: catalogOverrides(),
        child: const MonVlogApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MonVlogApp)),
    );
    final router = container.read(appRouterProvider);

    router.go('/tv/settings');
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/tv/settings');
    expect(find.text('Language'), findsWidgets);

    router.go('/tv/library');
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/tv/library');
    expect(
      find.text('Continue watching + favorites (local) — stubbed.'),
      findsOneWidget,
    );

    router.go('/tv/live');
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/tv/live');
    expect(find.text('MNB (МҮОНРТ)'), findsOneWidget);
    expect(find.text('FEATURED'), findsNothing);
  });

  test('sectionForPath maps known TV deep links', () {
    expect(TvShell.sectionForPath('/tv'), 0);
    expect(TvShell.sectionForPath('/tv/creators'), 1);
    expect(TvShell.sectionForPath('/tv/search'), 2);
    expect(TvShell.sectionForPath('/tv/live'), 3);
    expect(TvShell.sectionForPath('/tv/library'), 4);
    expect(TvShell.sectionForPath('/tv/settings'), 5);
    expect(TvShell.sectionForPath('/phone'), 0);
  });
}
