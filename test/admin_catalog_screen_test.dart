import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:monvlog/auth/admin_auth_providers.dart';
import 'package:monvlog/data/catalog_providers.dart';
import 'package:monvlog/data/models/curated_channel.dart';
import 'package:monvlog/features/admin/admin_catalog_screen.dart';
import 'package:monvlog/l10n/app_localizations.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    setTestLocaleEnglish();
  });

  GoRouter buildRouter() {
    return GoRouter(
      initialLocation: '/admin/catalog',
      routes: [
        GoRoute(
          path: '/admin/catalog',
          builder: (_, __) => const AdminCatalogScreen(),
        ),
        GoRoute(
          path: '/phone',
          builder: (_, __) => const Scaffold(body: Text('phone-home')),
        ),
        GoRoute(
          path: '/tv',
          builder: (_, __) => const Scaffold(body: Text('tv-home')),
        ),
        GoRoute(
          path: '/admin/login',
          builder: (_, __) => const Scaffold(body: Text('admin-login')),
        ),
      ],
    );
  }

  Widget catalogApp({required Locale locale}) {
    return ProviderScope(
      overrides: [
        ...localeOverrides(locale),
        isAdminProvider.overrideWithValue(true),
        curatedCatalogProvider.overrideWith(
          (ref) async => const CuratedCatalogConfig(
            version: 1,
            channels: [],
            source: 'test',
          ),
        ),
        localPlaylistsProvider.overrideWith((ref) async => const []),
      ],
      child: MaterialApp.router(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: buildRouter(),
      ),
    );
  }

  testWidgets('EN catalog shows primary link hierarchy and soft API tip',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(catalogApp(locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Link channel or playlist'), findsOneWidget);
    expect(find.text('Search by name'), findsOneWidget);
    expect(find.text('Curated catalog'), findsOneWidget);
    expect(find.byKey(const Key('admin_catalog_api_key_tip')), findsOneWidget);
    expect(find.text('API key not set — tap for tip'), findsOneWidget);

    // Tip body stays collapsed until expanded.
    expect(
      find.textContaining('Paste /channel/UC'),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('admin_catalog_api_key_tip')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Paste /channel/UC'), findsWidgets);

    // No loud multi-banner English dump of YOUTUBE_API_KEY on first paint.
    expect(find.textContaining('YOUTUBE_API_KEY missing'), findsNothing);
  });

  testWidgets('MN catalog uses Холбох суваг/плейлист hierarchy', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(catalogApp(locale: const Locale('mn')));
    await tester.pumpAndSettle();

    expect(find.text('Холбох суваг/плейлист'), findsOneWidget);
    expect(find.text('Нэрээр хайх'), findsOneWidget);
    expect(find.text('Кураторласан каталог'), findsOneWidget);
    expect(find.text('API түлхүүр байхгүй — зөвлөмж харах'), findsOneWidget);
  });
}
