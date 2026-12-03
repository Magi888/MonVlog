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
6. **Site settings → Environment variables** (optional):
   - `YOUTUBE_API_KEY` — live shelves (never commit)
   - `ADMIN_PASSWORD` — only if you want to override the private-app default
   - Leave `BASE_HREF=/` and `FLUTTER_VERSION=stable` unless you need to override `netlify.toml`
   - If a site previously set `BASE_HREF=/monvlog/` in the Netlify UI, change or remove that override so it matches `netlify.toml`
7. Click **Deploy MonVlog** / **Deploy site**. First build clones Flutter and can take several minutes.
8. When green, open the Netlify URL root (example: `https://<site>.netlify.app/`).

Team note: you (not the agent) must own the Netlify login and site billing.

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
- [ ] No API keys or Netlify tokens appear in the GitHub repo
