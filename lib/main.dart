import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'auth/admin_auth_service.dart';
import 'billing/purchases_stub.dart';
import 'locale/locale_controller.dart';
import 'platform/android_tv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Path URLs (/tv, /monvlog/tv) instead of hash (#/tv). Needs SPA fallback
  // on static hosts — see netlify.toml and docs/netlify.md.
  if (kIsWeb) {
    usePathUrlStrategy();
  }
  // Placeholder only — no RevenueCat API keys in M0.
  await PurchasesStub.configure();
  // Bootstrap admin password hash from compile-time ADMIN_PASSWORD (default or dart-define).
  await AdminAuthService().bootstrapFromDartDefine();
  // Leanback / Google TV → Netflix shell even when MediaQuery is ambiguous.
  await AndroidTv.init();

  final prefs = await SharedPreferences.getInstance();
  final initialLocale = LocaleController.resolveInitial(prefs);

  runApp(
    ProviderScope(
      overrides: [
        localeControllerProvider.overrideWith(
          (ref) => LocaleController(prefs: prefs, initial: initialLocale),
        ),
      ],
      child: const MonVlogApp(),
    ),
  );
}
