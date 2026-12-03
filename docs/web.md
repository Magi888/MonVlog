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
# Local root (default) — open http://127.0.0.1:8080/
flutter build web --release
# same as: flutter build web --release --base-href /

# Output: build/web/
```

Or use the helper (SPA fallback for path URLs):

```sh
./scripts/serve-web.sh
# serves http://127.0.0.1:8080
```

### Production base path (`/monvlog/`)

Netlify production uses **`--base-href /monvlog/`** so the app lives at
`https://promon-solutions.com/monvlog/`. See **[`docs/netlify.md`](netlify.md)**
for GitHub → Netlify → Namecheap steps.

Local override examples:

```sh
# Match production path locally
BASE_HREF=/monvlog/ ./scripts/serve-web.sh
# → http://127.0.0.1:8080/monvlog/

# Or build only
flutter build web --release --base-href /monvlog/
```

`web/index.html` uses `<base href="$FLUTTER_BASE_HREF">` so the build flag
controls the path — do not hard-code `/monvlog/` in the HTML template.

`build/web` is gitignored. Deploy via Netlify (`netlify.toml`) or any static
host that can rewrite SPA routes to `index.html`.

### SPA routing note

The app uses **path** URLs (`/tv`, `/monvlog/tv`) via `usePathUrlStrategy()`.
Static hosts need an SPA fallback (Netlify: `netlify.toml`; local:
`./scripts/serve-web.sh`).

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
