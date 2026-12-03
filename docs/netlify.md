# Deploy MonVlog web to Netlify (`/monvlog`)

Production URL target: **https://promon-solutions.com/monvlog**

This repo already ships:

| Piece | Location |
|---|---|
| Build + nest under `/monvlog/` | [`scripts/netlify-build.sh`](../scripts/netlify-build.sh) |
| Netlify build / publish / SPA redirects | [`netlify.toml`](../netlify.toml) |
| HTML `<base href>` placeholder | [`web/index.html`](../web/index.html) (`$FLUTTER_BASE_HREF`) |

**No secrets in git.** Connect your own Netlify account and Namecheap DNS. Optional API keys go only in the Netlify UI.

---

## Base path (`--base-href`)

| Context | Command |
|---|---|
| **Production (Netlify)** | `flutter build web --release --base-href /monvlog/` (via `./scripts/netlify-build.sh`) |
| **Local static preview at site root** | `flutter build web --release` or `--base-href /` — then `./scripts/serve-web.sh` |
| **Local preview of the production path** | `BASE_HREF=/monvlog/ ./scripts/netlify-build.sh` then open `http://127.0.0.1:8080/monvlog/` (or serve `build/web` yourself) |

`web/index.html` keeps `<base href="$FLUTTER_BASE_HREF">`. Flutter replaces that at build time; do not hard-code `/monvlog/` in the template if you still want root-local builds.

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
   - Leave `BASE_HREF=/monvlog/` and `FLUTTER_VERSION=stable` unless you need to override `netlify.toml`
7. Click **Deploy MonVlog** / **Deploy site**. First build clones Flutter and can take several minutes.
8. When green, open the Netlify URL + **`/monvlog/`** (example: `https://<site>.netlify.app/monvlog/`).

Team note: you (not the agent) must own the Netlify login and site billing.

---

## Exact clicks: custom domain path on `promon-solutions.com` (Namecheap)

MonVlog is built for the **path** `/monvlog/` on that hostname. How you wire DNS depends on what already hosts the rest of the site.

### A) Whole domain on Netlify (simplest if the apex can move)

1. Netlify → your site → **Domain management** → **Add a domain** → `promon-solutions.com` (and `www` if you use it).
2. Netlify shows DNS records (usually **A** for apex → Netlify load balancer, **CNAME** `www` → `\<site\>.netlify.app`).
3. Namecheap → **Domain List** → **promon-solutions.com** → **Advanced DNS**.
4. Remove conflicting A/CNAME/URL-redirect records for `@` / `www` that still point at the old host.
5. Add the records Netlify listed. Save.
6. Back in Netlify, wait until the domain shows **DNS verification / TLS provisioned**.
7. Visit **https://promon-solutions.com/monvlog/** (apex `/` 302s to `/monvlog/` per `netlify.toml`).

### B) Keep the existing site; only `/monvlog` is MonVlog

If `promon-solutions.com` already serves other content (non-Netlify):

1. Keep that host for `/` and other paths.
2. On that host (or CDN), add a **reverse proxy** (or Netlify “proxy rewrite” from a second site) so  
   `https://promon-solutions.com/monvlog/*` → your Netlify site’s `/monvlog/*`  
   **without stripping** the `/monvlog` prefix (asset URLs and `<base href>` depend on it).
3. Namecheap DNS usually stays pointed at the **existing** host; you do **not** move the apex to Netlify in this mode.
4. Confirm HTTPS on the primary host still covers `/monvlog/`.

### C) Subdomain instead of a path (optional)

1. Netlify → **Add domain** → e.g. `monvlog.promon-solutions.com`.
2. Namecheap Advanced DNS → **CNAME** `monvlog` → `\<site\>.netlify.app`.
3. For a subdomain root you’d rebuild with `BASE_HREF=/` (change Netlify env + rebuild). Path `/monvlog` on the apex does **not** require this.

---

## SPA routing

Production enables **path** URLs (`/monvlog/tv`, not hash). `netlify.toml` rewrites `/monvlog/*` → `/monvlog/index.html` with status **200** so deep links and refresh work.

---

## Checklist after first deploy

- [ ] `https://<site>.netlify.app/monvlog/` loads splash / catalog
- [ ] Refresh on a deep route (e.g. `/monvlog/tv`) does not 404
- [ ] No API keys or Netlify tokens appear in the GitHub repo
- [ ] Custom domain / proxy tested on **https://promon-solutions.com/monvlog/**
