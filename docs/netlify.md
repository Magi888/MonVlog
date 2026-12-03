# Deploy MonVlog web to Netlify (site root)

Production URL target: **https://monvlog.promon-solutions.com/**

This repo already ships:

| Piece | Location |
|---|---|
| Build at site root (`--base-href /`) | [`scripts/netlify-build.sh`](../scripts/netlify-build.sh) |
| Netlify build / publish / SPA redirects | [`netlify.toml`](../netlify.toml) |
| HTML `<base href>` placeholder | [`web/index.html`](../web/index.html) (`$FLUTTER_BASE_HREF`) |

**No secrets in git.** Connect your own Netlify account and Namecheap DNS. Optional API keys go only in the Netlify UI.

---

## Base path (`--base-href`)

| Context | Command |
|---|---|
| **Production (Netlify)** | `flutter build web --release --base-href /` (via `./scripts/netlify-build.sh`) |
| **Local static preview** | `flutter build web --release` or `--base-href /` — then `./scripts/serve-web.sh` |

`web/index.html` keeps `<base href="$FLUTTER_BASE_HREF">`. Flutter replaces that at build time; do not hard-code a path in the template.

Publish directory is **`build/web`** with the app at the site root (no nesting under `monvlog/`).

---

## Exact clicks: connect GitHub → Netlify

1. Open [https://app.netlify.com](https://app.netlify.com) and sign in (or create an account).
2. **Add new site** → **Import an existing project** → **GitHub**.
3. Authorize Netlify for GitHub if prompted → pick **`Magi888/MonVlog`**.
4. Branch to deploy: **`main`** (after this PR merges).
5. Confirm Netlify picked up **`netlify.toml`**:
   - Build command: `./scripts/netlify-build.sh`
   - Publish directory: `build/web`
6. **Site settings → Environment variables** — see [YOUTUBE_API_KEY](#youtube_api_key-live-catalog) below. Also optional:
   - `ADMIN_PASSWORD` — only if you want to override the private-app default
   - Leave `BASE_HREF=/` and `FLUTTER_VERSION=stable` unless you need to override `netlify.toml`
   - If a site previously set `BASE_HREF=/monvlog/` in the Netlify UI, change or remove that override so it matches `netlify.toml`
7. Click **Deploy MonVlog** / **Deploy site**. First build clones Flutter and can take several minutes.
8. When green, open the Netlify URL root (example: `https://<site>.netlify.app/`).

Team note: you (not the agent) must own the Netlify login and site billing.

---

## YOUTUBE_API_KEY (live catalog)

Admin catalog shows **“YOUTUBE_API_KEY missing”** when the production web build was compiled without a key. `@handle` links like `https://www.youtube.com/@GremixBn` cannot resolve without it; a bare `/channel/UC…` id still works with mock/limited metadata.

### How the app reads the key

`lib/data/youtube/youtube_config.dart` uses compile-time `String.fromEnvironment('YOUTUBE_API_KEY')`. Flutter only sees the value if the build passes `--dart-define=YOUTUBE_API_KEY=...`. A plain Netlify env var is **not** enough by itself — [`scripts/netlify-build.sh`](../scripts/netlify-build.sh) must forward it.

### Exact clicks: set the key on Netlify (never commit the value)

1. Open [https://app.netlify.com](https://app.netlify.com) → your **MonVlog** site.
2. **Site configuration** (or **Site settings**) → **Environment variables**.
3. **Add a variable** → key name exactly: `YOUTUBE_API_KEY`.
4. Paste your YouTube Data API v3 key as the value. Scopes: **Builds** / production (and any deploy context you use for this site).
5. **Save**. Do **not** put the value in git, `netlify.toml`, PR descriptions, or chat logs.
6. **Deploys** → **Trigger deploy** → **Deploy site** (or push a commit) so `./scripts/netlify-build.sh` rebuilds with the define.

When the env var is set, the build script runs the equivalent of:

```sh
flutter build web --release --base-href / \
  --dart-define=YOUTUBE_API_KEY=$YOUTUBE_API_KEY
```

(The script never echoes the secret.) Build logs should show `including YOUTUBE_API_KEY from environment via --dart-define`. If you see `YOUTUBE_API_KEY unset`, the variable is missing from that deploy context.

### Immediate workaround without a key

Until the Netlify variable is set and a redeploy finishes:

1. Open the channel on YouTube (e.g. `https://www.youtube.com/@GremixBn`).
2. Use **Share** and/or **About** to copy the Channel ID (`UC…`), or a `/channel/UC…` URL.
3. Paste that `UC…` id (or `/channel/UC…` URL) into Admin catalog instead of the `@handle`.

UC ids link with mock/limited metadata; `@handle` / vanity / `/c/` / `/user/` need the API key for reliable resolve.

### Verify after redeploy

- [ ] Netlify deploy log includes `including YOUTUBE_API_KEY from environment via --dart-define` (value never printed)
- [ ] Admin catalog no longer shows the persistent “YOUTUBE_API_KEY missing” banner for live resolve
- [ ] Pasting `https://www.youtube.com/@GremixBn` (or another `@handle`) resolves to a real channel title
- [ ] Name search returns live hits (not only mock)
- [ ] Repo still has **no** committed API key value

---

## Exact clicks: custom domain on `monvlog.promon-solutions.com` (Namecheap)

MonVlog is built for the **site root** on the dedicated subdomain.

1. Netlify → **Domain management** → **Add a domain** → `monvlog.promon-solutions.com`.
2. Namecheap → **Domain List** → **promon-solutions.com** → **Advanced DNS**.
3. Add **CNAME** `monvlog` → `\<site\>.netlify.app` (or the hostname Netlify shows).
4. Back in Netlify, wait until the domain shows **DNS verification / TLS provisioned**.
5. Visit **https://monvlog.promon-solutions.com/**.

Old bookmarks under `/monvlog/` 301 to `/` per `netlify.toml`.

---

## SPA routing

Production enables **path** URLs (`/tv`, not hash). `netlify.toml` rewrites `/*` → `/index.html` with status **200** so deep links and refresh work. Existing static files are not shadowed.

---

## Checklist after deploy

- [ ] `https://monvlog.promon-solutions.com/` loads splash / catalog
- [ ] JS / CSS / assets load from site root (no 404 under a `/monvlog/` prefix)
- [ ] Refresh on a deep route (e.g. `/tv`) does not 404
- [ ] Optional: `https://monvlog.promon-solutions.com/monvlog/` redirects to `/`
- [ ] `YOUTUBE_API_KEY` set in Netlify UI and redeployed (see [above](#youtube_api_key-live-catalog)) — or UC-id workaround used
- [ ] No API keys or Netlify tokens appear in the GitHub repo
