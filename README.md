# MonVlog

Flutter **phone + TV + PC web** app for MonVlog / Monvlog.com — Mongolian creator
vlogs with a Wix Spaces–style community shell on phone, a **Netflix-style** dark
UI on Android TV / Google TV (Samsung living-room path), and the same Netflix
shell in **desktop Chrome** for PC browser watching.

**Product:** MonVlog / Monvlog.com  
**Tagline:** Монголчуудын нэгдэл  
**Brand red:** `#E71616` · coral accents `#E58A8A`  
**Tagline (splash):** Watch anywhere, make anywhere  
**Locales:** Mongolian (`mn`) + English (`en`) — **default `mn`** (product-first; MonVlog is a Mongolian community app). Preference persists via `shared_preferences` (`app_locale`). Toggle: **Profile → Language** (guests + admin); also on the entry login screen and TV Settings.  
**Price (later):** **$3.99/month** via RevenueCat (stubbed)  
**Repo:** [Magi888/MonVlog](https://github.com/Magi888/MonVlog)

## Surfaces

| Surface | Route | Notes |
|---|---|---|
| **Phone community** | `/phone` | EUROPE TOUR hero, Invite / Оператор, tabs incl. **МОНГОЛ ВЛОГ & КОНТЕНТ**, All Video Channels cards |
| **Phone Watch** | Watch tab / `/phone/watch` | Netflix-style dark horizontal rails (mock catalog) |
| **Phone Profile** | Profile tab / `/phone/profile` | Guest account + admin sign-in + **mn/en language switch** (bottom menu always visible) |
| **TV / Samsung living room** | `/tv` (+ `/tv/live`, `/tv/settings`, …; legacy `/home`) | Left rail + focusable shelves; **no** phone bottom bar. Rail tabs update the URL so reload keeps Live TV / Library / Settings. On phone viewports `/home` redirects to `/phone` so the bottom menu (Community / Watch / Profile) always shows. |
| **PC browser (Flutter web)** | `/tv` on wide Chrome | Same Netflix shell for desktop monitors; mouse hover + drag on shelves; in-app `/play` iframe. Narrow Chrome windows keep the phone shell. Guide: [`docs/web.md`](docs/web.md). |
| **Entry / login** | `/login` or `/admin/login` | Branded MonVlog gate: admin Login (password + optional biometric unlock) or **Continue as guest** |
| **Admin catalog** | `/admin/catalog` | Link YouTube channel/playlist by URL (admin only); optional name search |
| **Channel browse** | `/channel/:channelId` | Open a curated channel — uploads + linked playlists (Netflix shelves) |
| **In-app player** | `/play` | YouTube IFrame playback (`youtube_player_flutter`); Play on detail opens this. **Open in YouTube** stays as secondary. |
| Splash | `/splash` | Brand splash → **`/tv`** on Android TV / leanback (or 1280×720+ landscape); phone → entry login |

YouTube Data API and RevenueCat stay **stubbed/mocked** for the visual demo — **no API keys required**.
Without `YOUTUBE_API_KEY`, admin can still link `/channel/UC…` and playlist IDs (mock metadata). `@handle` / vanity / `/c/` / `/user/` prefer `--dart-define=YOUTUBE_API_KEY=...` (recommended); without a key the app may try a best-effort public-page scrape for a UC id, then asks to paste `/channel/UC…` if that fails. Name search falls back to mock hits with an on-screen banner.

## Samsung phone + Samsung TV (Android)

One Flutter Android **APK / AAB** installs on:

- **Samsung Galaxy phone** — normal `LAUNCHER` home icon (USB debugging / Play Internal testing)
- **Samsung Android TV / Google TV** — `LEANBACK_LAUNCHER` + TV banner on the Apps row

**Install guide:** [`docs/samsung-install.md`](docs/samsung-install.md)  
**TV short link:** [`docs/samsung-tv-install.md`](docs/samsung-tv-install.md)  
**Tizen QLED / TV App Store:** [`docs/samsung-tizen-store.md`](docs/samsung-tizen-store.md)

```sh
# Release APK (sideload phone or TV) + optional Play App Bundle
./scripts/build-android-release.sh
# or:
flutter build apk --release
flutter build appbundle --release

# Clean reinstall (needed to refresh a cached Flutter launcher icon on Samsung):
adb uninstall com.monvlog.monvlog
adb install build/app/outputs/flutter-apk/app-release.apk
# TV over Wi‑Fi: adb connect TV_IP:5555   then install (TV can use -r)
```

- **Stock Flutter does not ship a Tizen target.** Pure Tizen-only Samsung TVs
  (no Google Play) cannot use this APK. Use the Tizen web wrapper that opens
  the production `/tv` site: [`docs/samsung-tizen-store.md`](docs/samsung-tizen-store.md).
  Apple TV notes: [`docs/tvos.md`](docs/tvos.md).

## Requirements

- Flutter **stable** (3.41+ / Dart 3.11+) — `youtube_player_flutter` 10.0.1 (iframe). Upgrade to 11 / Dart 3.14+ later when ready.
- Chrome (fast phone + TV viewport demos) or Android emulator / iOS simulator
- Optional: Android TV emulator for leanback (`/tv`)
- Optional: YouTube Data API key for live shelves (not required)

## Getting started (mock — no API keys)

```sh
flutter pub get
```

### PC browser (desktop Chrome) — watch on a monitor

```sh
flutter run -d chrome
# or fixed desktop window:
flutter run -d chrome --web-browser-flag "--window-size=1440,900"
```

Wide PC window: splash → Netflix **PC** shell (`/tv`) → shelves → **Play**.
Release static build + serve: see [`docs/web.md`](docs/web.md) or `./scripts/serve-web.sh`.  
**Netlify** (site root on monvlog.promon-solutions.com): [`docs/netlify.md`](docs/netlify.md).

### Phone UI on Chrome

```sh
flutter run -d chrome --web-browser-flag "--window-size=390,844"
```

Flow: splash → **Login** → **Continue as guest** → **Community** (Wix-like) → **Watch** tab.

### TV Netflix shell on Chrome

```sh
flutter run -d chrome --web-browser-flag "--window-size=1280,720"
```

Wide viewport: splash → `/tv` (Netflix shell). Or open `/tv` / `/home` directly.

### Live YouTube shelves (optional)

```sh
flutter run -d chrome \
  --dart-define=YOUTUBE_API_KEY=YOUR_KEY_HERE
```

### Admin catalog (curate channels)

Seeded admin identity: **`maag888@gmail.com`**.

Release and local builds use a **private-app default** `ADMIN_PASSWORD` baked into the binary (see `lib/auth/admin_config.dart`), so you can sign in without remembering `--dart-define`. Override at run/build time when you want a different password:

```sh
flutter run -d chrome \
  --dart-define=ADMIN_PASSWORD=YOUR_OVERRIDE_HERE \
  --web-browser-flag "--window-size=390,844"
```

On launch the effective password is **hashed into flutter_secure_storage** (refreshed when the compile-time value changes). `--dart-define=ADMIN_PASSWORD=...` always wins over the default.

Optional live search (otherwise mock search with an on-screen note):

```sh
flutter run -d chrome \
  --dart-define=YOUTUBE_API_KEY=YOUR_KEY_HERE
```

- App opens on the branded **Login** screen after splash. Sign in as admin, or tap **Continue as guest**.
- Admin login goes to the same watch home as guests: phone **Community** (`/phone`) or TV (`/tv`). YouTube channel/playlist linking stays under **Profile / Settings → Open catalog admin** (`/admin/catalog`).
- After the first successful password login on a phone, MonVlog offers **passkey / biometric unlock** (`local_auth` + secure storage). Next visits can unlock with fingerprint, face, or device PIN; **password stays as fallback**. Toggle later under **Profile** while signed in as admin. (Local-device unlock — not server WebAuthn.)
- You can also open Admin from the phone top-right icon, TV **Settings → Admin sign-in**, or `/admin/login`.
- Only the admin session can open `/admin/catalog` (role gate). Guests browse shelves read-only.
- **Link channel (primary):** paste a common YouTube channel URL — `https://youtube.com/@handle`, `youtube.com/@handle` (missing scheme OK), `/channel/UC…`, `/c/…`, `/user/…`, legacy vanity `youtube.com/orgiluuntv2`, or bare `UC…`. Share junk (`?si=`, etc.) is ignored. With `YOUTUBE_API_KEY`, title/handle resolve via `channels.list` (`id` / `forHandle` / `forUsername`; vanity/`/c/` also try search). Without a key, `/channel/UC…` still saves with mock metadata; other forms try a best-effort public-page scrape, then show a Mongolian/English helper to paste the UC id (API key path preferred).
- **Link playlist:** paste a YouTube playlist URL (`?list=PL…`) or bare playlist ID on the admin catalog screen. With `YOUTUBE_API_KEY`, title/channel resolve via `playlists.list`; without a key, the ID still saves with mock metadata.
- **View channel:** Community **View Channel**, admin curated-list tap, or TV **Creators** open `/channel/:channelId` — uploads + any playlists linked to that channel.
- Added channels/playlists merge into local JSON overrides (`SharedPreferences`) on top of `assets/config/curated_channels.json` (same shape as optional remote `CURATED_CHANNELS_URL`).
- Videos are auto-categorized into Travel / Food / Daily / Featured shelves via title/description heuristics.

## Project layout

```
lib/
  app/                 # theme, router, form-factor
  auth/                # admin login, seed email, secure password + local biometric unlock
  features/
    admin/             # login + catalog channel/playlist URL link (+ optional name search)
    channel/           # channel browse (uploads + linked playlists)
    phone/             # Community (Wix-like) + Watch rails + shell
    tv/                # Netflix left-rail shell + billboard
    home/              # shared focusable shelf / poster widgets
    splash/            # brand splash → /admin/login entry gate
    detail/            # video detail (shared)
  data/                # curated JSON, catalog store, categorizer, YouTube client
  billing/             # RevenueCat stub — no API keys
  platform/            # Android YouTube intent helper
assets/
  promo/europe-tour-hero.jpg
  brand/monvlog-logo.png          # in-app mark
  brand/monvlog-logo-launcher.png # phone/TV launcher source (~86% wordmark, sharpened strokes)
  brand/monvlog-icon-foreground.png  # adaptive foreground (transparent white mark)
  brand/monvlog-logo-box.png      # splash wordmark
  brand/monvlog-splash-mark.png   # native splash (logo + tagline)
  brand/monvlog-tv-banner.png     # Android TV banner
  brand/monvlog-logo-mark.jpg
  config/curated_channels.json
  config/live_tv_sources.json   # official YouTube Live TV allowlist (Шууд ТВ)
docs/
  samsung-install.md      # Samsung phone + TV install (ADB / Play)
  samsung-tv-install.md   # TV-focused short link
  samsung-tizen-store.md  # Tizen QLED wrapper, sideload, Seller Office (DE)
  web.md                  # PC Chrome / flutter build web + serve
  netlify.md              # Netlify site-root deploy + Namecheap DNS
  tvos.md
  screenshots/
scripts/
  build-android-release.sh
  build-tizen-wgt.sh      # Tizen TV .wgt wrapper
  serve-web.sh            # flutter build web + local static server
  netlify-build.sh        # CI: Flutter install + web --base-href /
tizen/                    # Samsung Tizen TV packaged web wrapper
netlify.toml              # publish build/web, SPA redirects at /
```

## Design notes

### Phone
- Dark community shell matching Wix Spaces refs
- Full-bleed EUROPE TOUR hero + overlapping logo / Monvlog.com / Invite · Оператор
- Horizontal tabs including **МОНГОЛ ВЛОГ & КОНТЕНТ**
- **All Video Channels** cards with View Channel
- Watch tab: dark Netflix poster rails

### TV
- Near-black Netflix canvas, large posters, white D-pad focus rings
- Left rail: Home · Creators · Search · **Live TV (Шууд ТВ)** · Library · Settings
- Live TV: curated official Mongolian YouTube Live stations from `assets/config/live_tv_sources.json` (optional remote `LIVE_TV_SOURCES_URL`); plays via `/play` when a live video id is known — no IPTV/M3U
- Featured billboard + horizontal shelves from mock/live catalog

### Screenshots

![Community](docs/screenshots/community.png)

![Watch](docs/screenshots/watch.png)

![TV home](docs/screenshots/tv-home.png)

## Secrets policy

- **Do not** commit YouTube or RevenueCat keys (or Netlify tokens).
- Mock demo needs **zero** API keys.
- Pass YouTube key only via `--dart-define=YOUTUBE_API_KEY=...` when testing live.
- On Netlify, set optional `YOUTUBE_API_KEY` / `ADMIN_PASSWORD` in the **UI environment variables** only — see [`docs/netlify.md`](docs/netlify.md).
- Admin password ships with a private-app default in `AdminConfig`; override with `--dart-define=ADMIN_PASSWORD=...` when needed. Treat the repo as private if that default must stay confidential.

## Tests / analyze

```sh
flutter analyze
flutter test
```

## Milestone map

| # | Outcome |
|---|---|
| M0 | Flutter TV shell |
| M1 | Full TV IA / focus nav |
| M2 | YouTube curated catalog → shelves → detail |
| **UI** | Phone community + Netflix phone Watch + TV left rail |
| **Admin** | Admin login + YouTube channel/playlist catalog curation |
| M3 | In-app player (`/play` via `youtube_player_flutter`) |
| M4 | RevenueCat $3.99/mo gate |
| M5–M6 | Store readiness & soft launch |
