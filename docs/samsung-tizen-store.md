# MonVlog on Samsung Tizen TV (Apps store)

This is the path for a **stock Samsung QLED / Smart TV that runs Tizen**, has
**no Google Play**, and installs apps from the **Samsung TV App Store**
(Smart Hub → Apps → search). It is **not** the Android APK path and **not**
Galaxy Store on a phone.

**Target device for this guide:** Samsung QLED 65 in **Germany**.  
**Production site the TV app opens:** https://monvlog.promon-solutions.com/tv  
**Wrapper sources:** [`tizen/`](../tizen/)  
**Build script:** [`scripts/build-tizen-wgt.sh`](../scripts/build-tizen-wgt.sh)

Related:

- Android TV / Google TV APK (Play / ADB): [`samsung-tv-install.md`](samsung-tv-install.md)
- Phone + Android TV: [`samsung-install.md`](samsung-install.md)
- Flutter web / Netlify: [`web.md`](web.md) · [`netlify.md`](netlify.md)

Agents and CI **must not** create Samsung accounts, sign Seller Office
contracts, or submit a store listing. Those steps are for the TV owner.

---

## 1. What already exists in this repo

| Surface | Status |
|---|---|
| Flutter **web** TV shell (`/tv`) | Yes — Netflix left rail, D-pad / keyboard, in-app YouTube `/play`. Production is the Netlify site above. |
| Flutter **Android** APK / AAB | Yes — phone `LAUNCHER` + Android TV `LEANBACK_LAUNCHER`. Works only when the TV has Google Play. |
| Flutter **Tizen** (`flutter-tizen`) | **No.** Stock Flutter has no Tizen target. This repo does not vendor the community port. |
| Tizen **web** wrapper | Yes — packaged `.wgt` project under `tizen/` that opens the hosted `/tv` URL. |

A 65" QLED sold in Germany is almost always **Tizen**. Confirm on the set:

1. Home → **Apps**. If you see **Samsung Apps / App Store** and **cannot**
   open Google Play, the TV is Tizen-only.
2. **Settings → Support → About This TV** (wording varies by year). Note
   **Model code** and **Software version**. The year is in the model code
   (for example `QE65Q60BA` is a 2022 Q60B). Flutter web needs a reasonably
   new Chromium; see [§10](#10-known-limits).

---

## 2. How the wrapper works

Samsung generally **rejects hosted-only** packages (`<tizen:content src="https://…"/>`).
This project is a **packaged** Tizen web app:

1. The TV installs a small local widget (`config.xml`, splash, remote keys).
2. The splash checks the network, then `location.replace`s to
   `https://monvlog.promon-solutions.com/tv?src=tizen`.
3. The living-room UI is the existing Flutter web TV shell.

`web/tizen-tv.js` (shipped with the Flutter web build) maps the Tizen
**Return** key (`keyCode` 10009) to in-app back, and uses a 1920-wide
viewport. That script is a no-op in desktop Chrome. **Netlify must redeploy
`main` after this change** before the production site includes it.

Development Tizen IDs (replace after Seller Office issues yours):

| Field | Value |
|---|---|
| Package | `MonVlogTv0` |
| Application id | `MonVlogTv0.MonVlog` |
| Version | `1.0.0` |
| Profile | `tv-samsung` |

---

## 3. What you need on a computer

Samsung TV packaging is **not** Android `adb`. Install on Windows, macOS, or
Ubuntu:

1. **Tizen Studio 6.x** with the **Web CLI** (or full IDE):  
   https://developer.tizen.org/development/tizen-studio/download  
   Direct index: https://download.tizen.org/sdk/Installer/
2. **Samsung TV Extensions** + **Samsung Certificate Extension**, added from
   Tizen Studio Package Manager (extra repository from Samsung).  
   Guide: https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html
3. A **Samsung Developer** account: https://developer.samsung.com  
   Create this yourself.
4. The TV and the computer on the **same Wi‑Fi**.

CLI on `PATH` after install (example):

```sh
export PATH="$HOME/tizen-studio/tools/ide/bin:$PATH"
tizen version
```

This cloud environment can install the public Tizen web CLI. It **cannot**
create a Samsung distributor certificate (no Samsung account, no TV DUID),
so it cannot produce a retail-installable `.wgt`. Public `tizen build-web`
may also fail unless the full Tizen Studio IDE plugins are present; the
build script still packages the staged widget.

---

## 4. Build a `.wgt`

From the repo root:

```sh
# Unsigned / emulator-signed package (will NOT install on the QLED)
./scripts/build-tizen-wgt.sh

# After Certificate Manager has a Samsung TV profile:
TIZEN_SECURITY_PROFILE=MySamsungTvProfile ./scripts/build-tizen-wgt.sh
# → build/tizen/MonVlog.wgt
```

Seller Office accepts **only** packages produced by Tizen Studio / the
`tizen` CLI, signed with **your** Samsung author certificate. Keep that
author certificate: every later update must use the **same** author cert.

Without `TIZEN_SECURITY_PROFILE`, the script may write
`build/tizen/MonVlog-emulator-signed.wgt` using the public Tizen default
certificate. That file is **emulator-only**. Do not sideload it onto the
QLED and do not upload it to Seller Office.

Do not commit `.wgt`, `.p12`, or certificate passwords.

---

## 5. Sideload on the QLED (testing, before the store)

USB install of widgets is **not** supported on current Samsung TVs. Use
Developer Mode + the Tizen CLI.

### A) Developer Mode on the TV

1. Turn the TV on and open **Apps** (Smart Hub).
2. Open **App Settings** (on many models: focus the Apps panel and look for
   the settings gear, or scroll to App Settings).
3. With the remote, enter **`12345`**. The Developer Mode dialog appears.
4. Switch **Developer mode** to **On**.
5. Type the **IPv4 address of the computer** that will install the app.
6. **Reboot** the TV. After reboot, Apps shows **Develop Mode**.

If the menu looks different, search Samsung’s current page
“TV Device / Developer Mode” for your year:
https://developer.samsung.com/smarttv/develop/getting-started/using-sdk/tv-device.html

### B) TV DUID and certificate profile

1. On the TV: **Menu / Settings → Support → Contact Samsung** (or About) and
   note **Unique Device ID (DUID)**.
2. On the computer: Tizen Studio → **Tools → Certificate Manager**.
3. **+** → **Samsung** → **TV**.
4. Create (or import) an **author** certificate. Sign in with the Samsung
   Developer account. **Back up the `.p12`**.
5. Create a **distributor** certificate and add this TV’s **DUID**.
6. Name the profile (example `MySamsungTvProfile`). That name is
   `TIZEN_SECURITY_PROFILE`.

Official steps:
https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/creating-certificates.html

### C) Connect and install

```sh
# Device IP: TV Settings → Network (example 192.168.1.40)
sdb connect 192.168.1.40
sdb devices

export PATH="$HOME/tizen-studio/tools/ide/bin:$PATH"
TIZEN_SECURITY_PROFILE=MySamsungTvProfile ./scripts/build-tizen-wgt.sh

# Target name is the sdb device name from `sdb devices` / Device Manager
tizen install -n build/tizen/MonVlog.wgt -t UE65-QLED
tizen run -p MonVlogTv0.MonVlog -t UE65-QLED
```

Tizen Studio Device Manager can do the same connect / install clicks.

After launch you should see the red MonVlog splash, then the Netflix `/tv`
shell. Use the **D-pad**. **Return** on the home rail should leave the app;
Return inside detail / player should go back.

If the screen stays on the Flutter splash or is blank, the TV Web engine
likely cannot run this Flutter **CanvasKit** build. See [§10](#10-known-limits).

---

## 6. Samsung Developer + TV Seller Office (Germany)

Store listing is **TV Seller Office**, not Google Play and not Galaxy Store.

| Step | Where |
|---|---|
| Samsung account + developer | https://developer.samsung.com |
| Seller Office | https://seller.samsungapps.com/tv |
| Membership guide | https://developer.samsung.com/tv-seller-office/guides/membership/becoming-seller-office-member.html |
| Partnership | https://developer.samsung.com/tv-seller-office/guides/membership/becoming-partner.html |

### A) Public Seller is not enough for Germany

1. Sign in to Seller Office with the Samsung account.
2. Complete seller sign-up. Set **Country or Region** to **Germany** if that
   is where the company / seller is based. Time zone: **GMT+1** (Berlin).
3. A new account is a **Public Seller**. Samsung’s membership guide states
   that a Public Seller can launch TV apps **only in the United States**.
4. To offer MonVlog in the **German** TV App Store you must become a
   **Partner Seller**:
   - Create a seller **group** (company details).
   - **Membership → Partnership**.
   - Enter the Samsung **Content Manager** email. If you do not have it,
     ask through Seller Office **1:1 Q&A**.
   - Samsung may also require a contract with Samsung HQ or the German
     subsidiary before partnership is approved.

Until partnership is approved, German users **cannot** search-and-install
MonVlog from the TV store. Sideload ([§5](#5-sideload-on-the-qled-testing-before-the-store))
is the only on-device test.

### B) Create the app record (do this yourself)

1. Seller Office → **Applications** → **Create App**.
2. Application name: `MonVlog` (management name; cannot change later).
3. App type: **Tizen web application**.
4. Default language: **Mongolian** if offered, otherwise English. Add
   **German** and **English** store text if you list in Germany
   (Samsung requires localized name/description per service country).
5. Note the Seller Office application id. If Samsung issues a **Tizen
   package / application id**, put those values into `tizen/config.xml`
   (`package` and `tizen:application id`) **before** the store `.wgt`.

### C) Upload the package

1. Build a **Samsung-profile** `.wgt` ([§4](#4-build-a-wgt)). Filename
   lowercase `.wgt`, no special characters except spaces/underscores.
2. **Applications → App Package → Upload**.
3. Wait for the automatic **pre-test**. Only **Pass** can continue.
4. If pre-test rejects **hosted** content or **external scripts**, contact
   the Content Manager **before** resubmitting. Samsung’s hosted-app FAQ:
   hosted packages are usually refused; loading the production site may
   need their written OK.  
   https://developer.samsung.com/smarttv/develop/faq/hosted-applications.html

### D) Listing assets (already in the repo)

Upload from [`tizen/store/`](../tizen/store/):

| File | Spec |
|---|---|
| `icon-512x423.png` | 512×423, 24-bit PNG, &lt; 300 KB (2015 TVs) |
| `icon-logo-1920x1080.png` | 1920×1080, 32-bit PNG with transparency (logo) |
| `icon-background-1920x1080.png` | 1920×1080, 24-bit PNG (background) |
| `screenshot-1280x720.jpg` | 1280×720 JPEG, &lt; 500 KB |
| `screenshot-1920x1080.jpg` | 1920×1080 JPEG, &lt; 500 KB |

Replace the screenshots with **photos/captures from the real QLED** after
sideload. Current files are cropped from a desktop Chrome `/tv` session
(mouse cursor still visible).

Samsung also asks for an **Application UI description** (PPTX) at
submission. Write that after the TV UI is confirmed on the QLED.

Icon rules:
https://developer.samsung.com/smarttv/design/app-icons-and-screenshots.html

### E) Distribute + review

1. Fill service information, **service country = Germany** (and others only
   if the partnership allows them).
2. Billing: this wrapper is free. Do not declare Samsung Checkout unless
   you later add it.
3. **Applications → Distribute** → request release → pick TV model groups
   that match the QLED year you tested.
4. Samsung runs certification. Typical reject reasons for this wrapper:
   remote **Return** not handled, app not usable with D-pad only, blank
   first frame, mixed / undeclared network hosts, hosted-app policy.
5. After approval the app appears in the German TV App Store. Users search
   **MonVlog** and install — the ORI TV style flow.

Publication overview:
https://developer.samsung.com/tv-seller-office/guides/applications/tv-app-publication-process.html

---

## 7. Privileges declared in `config.xml`

| Privilege / setting | Why |
|---|---|
| `http://tizen.org/privilege/internet` | Load the production site and YouTube |
| `http://tizen.org/privilege/tv.inputdevice` | Optional media keys |
| `http://developer.samsung.com/privilege/network.public` | Network state |
| `use.network=true` | TV network check at launch |
| `access` + `tizen:allow-navigation` | Production host, YouTube, thumbs, fonts, CanvasKit CDNs |

Arrow keys, Enter, and Return work without `registerKey`. Media keys are
registered on the local splash only; after navigation to the hosted origin,
Tizen device APIs are not available (Samsung hosted-page rule).

---

## 8. After a code change

| Change | What to rebuild |
|---|---|
| Flutter UI / catalog / player | Netlify deploy of `main` (TV app loads the live site) |
| `web/tizen-tv.js` or `web/index.html` | Same Netlify deploy |
| `tizen/config.xml`, splash, privileges, IDs | New `.wgt` + Seller Office package update |
| Store icons / screenshots | Seller Office listing only |

---

## 9. Checklist before you ask Samsung to list the app

- [ ] TV confirmed Tizen (no Google Play)
- [ ] Model year noted; sideload tested on that QLED
- [ ] `/tv` shell usable with D-pad; YouTube `/play` starts
- [ ] Return / Back behaves
- [ ] Production site redeployed with `tizen-tv.js`
- [ ] Seller Office Partner status approved for **Germany**
- [ ] Samsung-signed `.wgt` passed pre-test
- [ ] Content Manager asked about loading `monvlog.promon-solutions.com`
- [ ] Store screenshots taken from the TV
- [ ] German (and English) title + description written

---

## 10. Known limits

| Limit | Detail |
|---|---|
| Flutter web on Tizen | Production uses Flutter CanvasKit. Community reports: Tizen ≤ 6.5 (2022, Chromium M85) can stick on the splash; Tizen ≥ 7.0 (2023) can be slow and lose focus. Confirm on **your** QLED year. |
| Wasm | Tizen TVs do not have desktop-Chrome WasmGC. Flutter falls back to JS + CanvasKit. |
| Hosted content policy | Seller Office may refuse a package that only opens a website. Be ready to package `flutter build web` into the `.wgt`, or to move to community `flutter-tizen` (native TPK) if review or the TV engine rejects this wrapper. |
| Public Seller | Cannot publish in Germany. |
| This environment | Public Tizen CLI can emit an **emulator-signed** `.wgt`. Retail install and store upload need **your** Samsung certificates. |

If sideload shows a blank or frozen Flutter splash, stop the store process
and treat a native Tizen build as the next engineering step. Do not submit
a non-working package.

---

## 11. Exact next action (TV owner)

1. On the QLED: confirm **Tizen** (Apps store, no Play) and write down
   **model code + year**.
2. Create **your** Samsung account, then sign up at
   https://seller.samsungapps.com/tv with country **Germany**.
3. Open **1:1 Q&A** and ask for the Germany Content Manager + Partner
   Seller steps. Public Seller cannot list in Germany.
4. On a computer: install Tizen Studio + Samsung TV / Certificate
   extensions, enable TV Developer Mode, create a certificate with the TV
   **DUID**, then
   `TIZEN_SECURITY_PROFILE=… ./scripts/build-tizen-wgt.sh` and sideload.
5. Only after the hosted `/tv` UI actually runs on that TV, upload the
   signed `.wgt` and request Germany distribution.

Do not submit Seller Office from an agent session.
