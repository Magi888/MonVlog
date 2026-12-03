# MonVlog on PC browser (Flutter web)

Watch the Netflix-style MonVlog catalog in **desktop Chrome** while phone/TV
builds are charging or under test. This is the same Flutter app (`Magi888/MonVlog`);
wide PC windows use the living-room shell (left rail + shelves + `/play` iframe).
Narrow Chrome windows (phone emulator size) keep the phone bottom menu.

## Requirements

- Flutter stable (3.41+ / Dart 3.11+)
- Google Chrome

Optional live shelves:

```sh
--dart-define=YOUTUBE_API_KEY=YOUR_KEY_HERE
```

Mock catalog works with **no API keys**.

## Dev: run in Chrome

```sh
flutter pub get

# Full PC / desktop monitor (Netflix left-rail shell → catalog → play)
flutter run -d chrome

# Optional fixed desktop window
flutter run -d chrome --web-browser-flag "--window-size=1440,900"

# Phone UI smoke (bottom menu) — keep for mobile checks
flutter run -d chrome --web-browser-flag "--window-size=390,844"
```

Flow on a wide PC window: splash → `/tv` Netflix shell → open a poster →
**Play** → in-app YouTube iframe. Language: **Profile / Settings** mn↔en
(default Mongolian). Admin catalog (`maag888@gmail.com`) remains role-gated;
guests are watch-only.

## Release static build + local serve

```sh
flutter build web --release
# Output: build/web/

# Simple static server (any static host works)
cd build/web && python3 -m http.server 8080 --bind 127.0.0.1
# Open http://127.0.0.1:8080 in Chrome
```

Or use the helper:

```sh
./scripts/serve-web.sh
# serves http://127.0.0.1:8080
```

`build/web` is gitignored. Deploy that folder to any static host (Firebase Hosting,
Cloudflare Pages, nginx, GitHub Pages with `--base-href`, etc.).

### SPA routing note

Flutter web defaults to **hash** URLs (`/#/tv`, `/#/play`), which work on plain
static servers with no rewrite rules. Prefer that for simple PC previews.

## Cursor `publish-app`

**Not a good fit for this repo as-is.** `publish-app` packs a source web
project (`index.html` + app sources). Flutter’s deployable site is the
**compiled** `build/web` tree (gitignored), not the template `web/` folder alone.
Use `flutter build web` + static serve (above), or point an external static host
at `build/web`. Do not commit `build/web` into git for Cursor publish unless the
team explicitly wants a frozen export workflow.

## Android TV / phone

Unchanged. Phone and leanback Android targets keep their existing shells;
this work only hardens the web target and mouse-friendly desktop layout.
