import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:monvlog/app/theme.dart';
import 'package:monvlog/auth/admin_auth_providers.dart';
import 'package:monvlog/auth/admin_auth_service.dart';
import 'package:monvlog/auth/admin_biometric_gate.dart';
import 'package:monvlog/auth/admin_config.dart';
import 'package:monvlog/auth/admin_secure_store.dart';
import 'package:monvlog/data/catalog_providers.dart';
import 'package:monvlog/data/catalog_repository.dart';
import 'package:monvlog/data/mock_catalog.dart';
import 'package:monvlog/data/models/curated_channel.dart';
import 'package:monvlog/features/admin/admin_login_screen.dart';
import 'package:monvlog/features/phone/phone_profile_screen.dart';
import 'package:monvlog/features/tv/tv_shell.dart';
import 'package:monvlog/l10n/app_localizations.dart';
import 'package:monvlog/locale/locale_controller.dart';

import 'test_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    setTestLocaleEnglish();
  });

  Future<AdminAuthService> signedInAdminAuth() async {
    SharedPreferences.setMockInitialValues({
      LocaleController.prefsKey: 'en',
    });
    final auth = AdminAuthService(
      secureStore: MemoryAdminSecureStore(),
      biometricGate: FakeBiometricGate(supported: false),
    );
    await auth.bootstrapFromDartDefine();
    final result = await auth.login(
      email: AdminConfig.seedEmail,
      password: AdminConfig.passwordFromDefine,
    );
    expect(result.success, isTrue);
    return auth;
  }

  List<Override> catalogOverrides() => [
        homeCatalogProvider.overrideWith((ref) async {
          return CatalogSnapshot(
            shelves: MockCatalog.shelves,
            channels: const <CuratedChannel>[],
            source: CatalogSource.mock,
          );
        }),
      ];

  testWidgets(
      'TV Settings shows catalog entry and Sign out for admin',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = await signedInAdminAuth();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(),
          ...catalogOverrides(),
          adminAuthServiceProvider.overrideWithValue(auth),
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
          home: const TvShell(initialSection: 5),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Open catalog admin'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Admin sign-in'), findsNothing);
  });

  testWidgets(
      'TV Settings Sign out clears admin and opens login',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = await signedInAdminAuth();
    final router = GoRouter(
      initialLocation: '/tv/settings',
      routes: [
        GoRoute(
          path: '/tv/settings',
          builder: (_, __) => const TvShell(initialSection: 5),
        ),
        GoRoute(
          path: '/admin/login',
          builder: (_, __) => const AdminLoginScreen(),
        ),
        GoRoute(
          path: '/admin/catalog',
          builder: (_, __) => const Scaffold(body: Text('admin-catalog')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(),
          ...catalogOverrides(),
          adminAuthServiceProvider.overrideWithValue(auth),
        ],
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

    expect(find.text('Sign out'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Continue as guest'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    final session = await auth.currentSession();
    expect(session.isAdmin, isFalse);
  });

  testWidgets(
      'Phone Profile Sign out clears admin and opens login',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = await signedInAdminAuth();
    final router = GoRouter(
      initialLocation: '/phone/profile',
      routes: [
        GoRoute(
          path: '/phone/profile',
          builder: (_, __) => const PhoneProfileScreen(),
        ),
        GoRoute(
          path: '/admin/login',
          builder: (_, __) => const AdminLoginScreen(),
        ),
        GoRoute(
          path: '/admin/catalog',
          builder: (_, __) => const Scaffold(body: Text('admin-catalog')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(),
          adminAuthServiceProvider.overrideWithValue(auth),
        ],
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

    expect(find.text('Open catalog admin'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Continue as guest'), findsOneWidget);
    final session = await auth.currentSession();
    expect(session.isAdmin, isFalse);
  });

  testWidgets(
      'TV Settings Sign out label is Гарах in Mongolian',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      LocaleController.prefsKey: 'mn',
    });
    final auth = AdminAuthService(
      secureStore: MemoryAdminSecureStore(),
      biometricGate: FakeBiometricGate(supported: false),
    );
    await auth.bootstrapFromDartDefine();
    await auth.login(
      email: AdminConfig.seedEmail,
      password: AdminConfig.passwordFromDefine,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...localeOverrides(const Locale('mn')),
          ...catalogOverrides(),
          adminAuthServiceProvider.overrideWithValue(auth),
        ],
        child: MaterialApp(
          locale: const Locale('mn'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: MonVlogTheme.dark,
          home: const TvShell(initialSection: 5),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Тохиргоо'), findsWidgets);
    expect(find.text('Гарах'), findsOneWidget);
    expect(find.text('Каталог админ нээх'), findsOneWidget);
  });
}
