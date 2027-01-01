# Infinite on Codemagic — the whole thing, click by click

Total time: **~20 minutes** for the unsigned build, **~45 minutes** including
signing. You need no Mac for any of it, except at the very end if you install with
Xcode instead of Apple Configurator.

> **Already have a signing service (FlareStore, ESign, Scarlet, Sideloadly)?**
> Read **Path B** right below Step 0 — you skip Steps 3 to 8 completely.

---

## Step 0 · What you need

### Accounts

| Account | Cost | Needed for |
|---|---|---|
| GitHub | free | holding the repo |
| Codemagic | free tier is enough to start (one macOS build at a time) | building |
| Apple Developer Program | **$99 / year** | only for the *signed* build. The unsigned build needs no Apple account at all |

> A **free** Apple ID can sideload a build you sign locally in Xcode, but it cannot
> use the App Store Connect API, so the Codemagic *signed* workflow needs the paid
> programme. It also has no App Groups, so the live Top Shelf stays off. Start with
> the unsigned build — it costs nothing and proves the project compiles.

### What you will download, in order

| # | File | Where from | Notes |
|---|---|---|---|
| 1 | `Infinite-tvOS-repo.zip` | this chat | the repository |
| 2 | `AuthKey_XXXXXXXXXX.p8` | App Store Connect → Users and Access → Integrations | **downloaded exactly once** — save it, you cannot re-download |
| 3 | your signing certificate `.p12` + its password | Apple Developer portal, or let Codemagic create it (Step 6) | optional if you let Codemagic mint it |
| 4 | `codemagic.key` (RSA private key) | you generate it, Step 6 | pairs with the certificate |
| 5 | `Infinite-tvOS-unsigned.ipa` / `Infinite-tvOS.ipa` | Codemagic build artifacts | the app |
| 6 | **Apple Configurator 2** (Mac, free) *or* **Sideloadly** (Mac/Windows, free) | App Store / sideloadly.io | to put the app on the Apple TV |

---

## Path B · You already have a signing service (FlareStore / ESign / Scarlet / Sideloadly / AltStore)

**Then you skip Steps 3 – 8 entirely.** No Apple Developer Program, no App Store
Connect API key, no `.p8`, no `infinite_signing` group, no certificate upload, no
tagged build. You only need:

| Do | Where |
|---|---|
| Step 1 · push the repo | GitHub |
| Step 2 · run **Infinite tvOS · unsigned build** | Codemagic |
| download **`Infinite-tvOS-unsigned.ipa`** | build artifacts |
| sign + install it with your service | FlareStore / ESign / Sideloadly |
| Step 10 · point the app at your server | inside the app |

An **unsigned** IPA is exactly what these tools want — they inject their own
certificate and provisioning profile. Our build already produces the right shape:
`Payload/Infinite.app` inside a zip, arm64 only, with a real `Info.plist`.

### Check your certificate is tvOS-capable first ⚠

This is the one thing that can stop you, and it has nothing to do with the code.
Most third-party signing services issue **iOS** provisioning profiles. tvOS needs a
profile whose `Platform` is `tvOS`.

Open your `.mobileprovision`, or paste it into any profile viewer, and look for:

```xml
<key>Platform</key>
<array><string>tvOS</string></array>
```

If it says `iOS` (or the profile has no Platform key at all), signing will "succeed"
and the Apple TV will refuse the install with *"the app could not be installed
because its provisioning profile does not match"*. In that case your options are,
in order of effort:

1. Ask the provider whether the certificate includes tvOS profiles.
2. A **personal** $99/yr Apple Developer Program account + the signed workflow in
   Steps 3–8 (a development profile always covers tvOS).
3. A free Apple ID + Xcode on a borrowed Mac (7-day builds, no App Groups) — see
   Step 9 method B.

### If your signer chokes on the Top Shelf extension

The app ships a TVServices extension inside `Payload/Infinite.app/PlugIns/`. Nested
bundles must be signed before the outer app; most tools handle this, some do not
(the error is usually *"failed to sign nested bundle"* or the install silently
fails).

The repo ships a second spec that builds the identical app **without** the
extension:

* In Codemagic: **App settings → Environment variables** (or edit `codemagic.yaml`)
  → set `PROJECT_SPEC` to `project-no-extension.yml` → rebuild.
* Locally: `xcodegen generate --spec project-no-extension.yml`

You keep everything except the home-screen Top Shelf carousel — the static Top
Shelf artwork still comes from the asset catalogue, so the app tile and banner still
look right. Sign the resulting IPA exactly as before.

### Bundle id

`com.infinite.tv`. If your service demands a unique id, change it in **one** place
for the unsigned path — `project.yml` → `PRODUCT_BUNDLE_IDENTIFIER` — and rebuild.
(On the signed path also change `BUNDLE_ID` / `EXT_BUNDLE_ID` in `codemagic.yaml`.)

### What to expect from a third-party certificate

* Installs work, but the *servers* behind these services sometimes get their
  certificate revoked by Apple — the app then stops launching until you re-sign.
  That is the trade-off against a $99 personal account, and it is worth knowing
  before you put a year of watch history into it.
* Nothing in the app breaks when that happens: settings, watch state, subtitle
  memory and your library live on the device and on your server, not in the build.

---

## Step 1 · Put the code on GitHub (3 min)

Unzip `Infinite-tvOS-repo.zip` into an empty folder — the files must sit at the
**repository root**, next to `codemagic.yaml`, not inside another folder.

```bash
mkdir infinite-tv && cd infinite-tv
unzip ~/Downloads/Infinite-tvOS-repo.zip
git init
git add .
git commit -m "Infinite — tvOS client, first commit"
git branch -M main
git remote add origin https://github.com/<you>/infinite-tv.git
git push -u origin main
```

Check on GitHub that you can see `codemagic.yaml`, `project.yml` and `Infinite/`
at the top level.

> `.gitignore` already excludes `*.xcodeproj`, so the Xcode project is generated in
> CI and never conflicts. If you prefer a committed project, run
> `xcodegen generate` locally and remove that line — but then keep it in sync.

---

## Step 2 · First build, no Apple account (5 min)

1. Go to **codemagic.io** → sign in with GitHub.
2. **Applications → Add application** → pick `infinite-tv` → **Finish: Add application**.
3. Codemagic reads `codemagic.yaml` and shows the **Workflows** panel. If it asks,
   choose *Select a workflow* → **Infinite tvOS · unsigned build**.
4. Press **Start new build** → confirm.
5. Watch the log. You should see, in order:
   * `Toolchain` → Xcode and XcodeGen versions
   * `Generate Xcode project` → `xcodegen generate`
   * `Build (Release, unsigned archive)` → `xcodebuild … archive`
   * `Package app bundle` → the `.ipa` and `.zip`
6. When it finishes: **Artifacts** in the right sidebar →
   download **`Infinite-tvOS-unsigned.ipa`** (and the `.zip` if you want the raw
   `.app`).

**If this fails, nothing later will work — fix it here first.** The likely errors
and their one-line fixes are in *Troubleshooting* at the bottom of this file.

You can also make it build on every push: **App settings → Build triggers →
Trigger on push → All branches → Save**.

---

## Step 3 · Create the two App IDs (4 min)

Do this in a browser at **developer.apple.com → Account → Certificates, IDs &
Profiles → Identifiers**.

1. Press **＋** next to *Identifiers* → **App IDs** → **Continue** → **App** → **Continue**.
2. **Description:** `Infinite`
   **Bundle ID:** *Explicit* → `com.infinite.tv`
   Leave every capability **off** (App Groups only if you want the live Top Shelf
   and your account supports it). → **Continue** → **Register**.
3. Repeat for the extension: *Explicit* → `com.infinite.tv.topshelf`, description
   `Infinite Top Shelf` → **Register**.

> Using a different bundle id? Change it in **three** places and keep them
> identical: `project.yml` (`PRODUCT_BUNDLE_IDENTIFIER`), `codemagic.yaml`
> (`BUNDLE_ID` / `EXT_BUNDLE_ID`), and this step.

---

## Step 4 · Create the App Store Connect API key (3 min)

This is the key Codemagic uses to create certificates and provisioning profiles for
you.

1. **appstoreconnect.apple.com → Users and Access → Integrations** (older UI: *Keys*
   → *App Store Connect API*).
2. **Team Keys** tab → **＋** → name it `Infinite Codemagic` → **Access: App Manager**
   (Developer is not enough) → **Generate**.
3. You now see:

   | Field | Looks like | Copied to |
   |---|---|---|
   | **Issuer ID** | `57246542-96fe-1a63-e053-0824d011072a` | env var `APP_STORE_CONNECT_ISSUER_ID` |
   | **Key ID** | `2X9R4HXF34` | env var `APP_STORE_CONNECT_KEY_IDENTIFIER` |
   | **Download API Key** | `AuthKey_2X9R4HXF34.p8` | env var `APP_STORE_CONNECT_PRIVATE_KEY` (its *contents*) |

4. **Download the `.p8` now.** The download link works once. Open it in a text
   editor — you need the whole thing including the
   `-----BEGIN PRIVATE KEY-----` / `-----END PRIVATE KEY-----` lines.

---

## Step 5 · Add the integration in Codemagic (3 min)

1. Codemagic → **Teams** (left rail) → **Integrations** → **Developer Portal**.
2. **Add key** → *App Store Connect API key*.
3. **Name:** `InfiniteASC` — this must match `integrations.app_store_connect:` in
   `codemagic.yaml`. If you would rather call it something else, change that one
   line in the YAML.
4. Paste **Issuer ID**, **Key ID**, and the **entire `.p8` contents** → **Save**.

Codemagic now exports `APP_STORE_CONNECT_ISSUER_ID`,
`APP_STORE_CONNECT_KEY_IDENTIFIER` and `APP_STORE_CONNECT_PRIVATE_KEY` into every
build in this team.

---

## Step 6 · Create the `infinite_signing` environment group (5 min)

This is the group `codemagic.yaml` asks for by name.

1. Open the app → **App settings** (or the gear on the app card) →
   **Environment variables**.
2. Press **Add group** → **Group name:** exactly

   ```
   infinite_signing
   ```

3. Add these four variables (the 🔒 lock icon = *secure*, so the value never
   appears in logs):

   | Variable name | Value | Secure |
   |---|---|---|
   | `CERTIFICATE_PRIVATE_KEY` | the RSA key you generate in the next step | ✅ |
   | `APP_STORE_CONNECT_ISSUER_ID` | the Issuer ID from Step 4 | ✅ |
   | `APP_STORE_CONNECT_KEY_IDENTIFIER` | the Key ID from Step 4 | ✅ |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | the whole `.p8` file contents | ✅ |

   You only strictly need the two ASC values if you rely on the *integration* from
   Step 5, but adding them here makes the workflow work even if the integration is
   later renamed. `CERTIFICATE_PRIVATE_KEY` is **required** — Codemagic uses it to
   mint the signing certificate on the first run.

4. Generate `CERTIFICATE_PRIVATE_KEY` on any machine with `ssh-keygen`:

   ```bash
   ssh-keygen -t rsa -b 2048 -m PEM -f codemagic.key -N ""
   cat codemagic.key          # ← paste this whole block into CERTIFICATE_PRIVATE_KEY
   ```
   Keep `codemagic.key` somewhere safe; you will not need it again.

5. **Save** the group.

> If you already own a certificate you want to reuse, upload it instead:
> **Teams → Code signing identities → Upload certificate** → your `.p12` + password.
> Both routes work; the workflow only needs *a* valid development certificate and
> the private key that matches it.

---

## Step 7 · Point the build at your team (1 min)

Optional but recommended — it removes an ambiguity in `xcodebuild`:

* `codemagic.yaml` → `definitions.shared_env.vars.TEAM_ID` → your 10-character Team
  ID (developer.apple.com → **Membership details**).
* Also set `DEVELOPMENT_TEAM` in `project.yml` if you build locally.
* While you are in the file, change the two `recipients: you@example.com` entries
  to your email (or delete the `publishing:` blocks to build silently).

Commit and push the change.

---

## Step 8 · Tag v1.0.0 and run the signed workflow (10 min)

The signed workflow triggers on **tags matching `v*`**, not on pushes.

```bash
git tag v1.0.0
git push origin v1.0.0
```

1. Codemagic → **Builds** (or the app → **Start new build**).
2. Pick the workflow **Infinite tvOS · signed .ipa** and the branch/tag `v1.0.0` →
   **Start new build**.
3. The log now runs: *Toolchain → Generate Xcode project → Fetch signing files →
   Archive → Export .ipa*.
   * *Fetch signing files* calls
     `app-store-connect fetch-signing-files com.infinite.tv --type DEVELOPMENT --platform TVOS --create`,
     once per bundle id. On the first run this **creates** the development
     certificate and both provisioning profiles, and installs them into the build
     keychain.
4. Download the artifact **`Infinite-tvOS.ipa`** (plus the `.xcarchive` if you want
   symbols).

Every later run reuses the same certificate and profiles. A new build for the same
tag: delete the tag and re-push it (`git tag -d v1.0.1 && git push :refs/tags/v1.0.1`),
or bump to `v1.0.1`.

---

## Step 9 · Install it on the Apple TV

You have `Infinite-tvOS.ipa`. Choose **one**:

### A · Apple Configurator 2 on a Mac (no Xcode, recommended)

1. Mac App Store → **Apple Configurator 2** (free).
2. Apple TV and Mac on the same network; on the Apple TV:
   **Settings → Remotes and Devices → Remote App and Devices**.
3. In Configurator: **＋ → Add → Apps → Choose from my Mac** → pick
   `Infinite-tvOS.ipa`. It appears on the Apple TV.
4. The first launch may ask you to trust the developer:
   **Apple TV → Settings → General → Manage Device → <your Apple ID> → Trust**.

### B · Xcode (if you have a Mac)

1. Unzip the artifact, or simply clone the repo and `xcodegen generate`.
2. Open `Infinite.xcodeproj`, select the scheme **Infinite**, choose your Apple TV
   in the device picker (make sure *Settings → Remotes and Devices → Remote App and
   Devices* is on so it appears), press **⌘R**.

### B2 · Any signing service (FlareStore, ESign, Scarlet, Feather…)

Feed the **unsigned** `Infinite-tvOS-unsigned.ipa` to the service, sign it, install
straight from the device or from their app. No Mac involved. See **Path B** above
for the certificate check and the no-extension fallback.

### C · Sideloadly (Mac or Windows)

1. Install **Sideloadly** + iTunes (Windows).
2. Drag the `.ipa` in, select your Apple ID, press **Start**. It installs over the
   network to a paired Apple TV.

> Ad-hoc distribution (installing without a Mac at all) needs every Apple TV's UDID
> registered in the portal and the workflow switched to `--type AD_HOC` +
> `distribution_type: ad_hoc`. For one or two TVs, method A is faster.

---

## Step 10 · First launch — point it at your server

1. Launch **Infinite** → the ring draws, then **Who's watching?** → pick a profile.
2. You land on **Home**, populated from the bundled demo library — that is correct
   until the app can reach your server.
3. Top bar → **Settings** → **Server** → **Server address** → ⏎ → keyboard → type
   `http://192.168.1.10:8787` (your proxy) → **Menu** to close the keyboard →
   **Save**. Same for **Access token**.
4. The **Server** section header turns green when `/v1/config` answers, and shows
   the ETag it is polling. From then on, a change on your server appears on the TV
   within about a second.
5. If your proxy is not running yet, the app keeps working against the demo library
   (that is the fallback, not an error state) — see `PROXY.md` for the contract.

---

## Step 11 · Expiry and renewal

| Signing | Valid for | What to do |
|---|---|---|
| Development, paid account | 1 year | re-run the signed workflow before it lapses |
| Development, free Apple ID (Xcode only) | 7 days | re-run from Xcode |
| Ad hoc, paid account | 1 year per device | re-register new UDIDs and rebuild |

Nothing expires inside the app — settings, watch state and subtitle memory live on
the device and on your server, not in the build.

---

## Troubleshooting

| Codemagic log says | Cause | Fix |
|---|---|---|
| `xcodegen: command not found` | the install step was edited out | keep `brew install xcodegen` |
| `No such module 'TVServices'` | extension lost its framework | `project.yml` → `InfiniteTopShelf.dependencies: - sdk: TVServices.framework` |
| `None of the input catalogs contained a matching app icon set named "App Icon & Top Shelf Image"` | brandassets missing/renamed | `python3 scripts/make_assets.py`, commit the assets |
| `Multiple commands produce … Info.plist` | plist copied as a resource | keep `Resources/Info.plist` in the app target's `excludes` |
| `No profiles for 'com.infinite.tv' were found` | fetch step skipped or bundle id mismatch | check `BUNDLE_ID` matches the App ID exactly, and that the fetch step ran |
| `The request failed because … not authorized` / 401 | ASC key lacks App Manager role, or the `.p8` was truncated | regenerate the key with **App Manager**, paste the whole file including BEGIN/END |
| `unknown option --platform` | older Codemagic CLI image | drop `--platform TVOS` from both `fetch-signing-files` lines |
| `Provisioning profile doesn't include signing certificate` | uploaded `.p12` and `CERTIFICATE_PRIVATE_KEY` are not a pair | delete the identity in Codemagic and let `--create` mint a fresh one |
| `App Groups entitlement not supported` | free/personal team | keep App Groups commented out in `project.yml` (default) |
| `Missing com.apple.developer…` on install | device not registered for ad hoc | use method A (Configurator) or register the UDID |
| Build succeeds, app shows demo data | proxy unreachable | Settings → Server: check the address, the token, and that the TV can see the machine (`http://` is allowed by ATS in this build) |
| Keyboard does not appear in a field | focus never entered the field | press **Select** on the field; the hint line changes to “Press Menu to close the keyboard”. See `NAVIGATION.md` §4 |

---

## The short version, if you have done this before

```bash
git init && git add . && git commit -m init && git push -u origin main
# codemagic.io → Add application → Infinite tvOS · unsigned build   ← it compiles?
# developer.apple.com → 2 App IDs
# appstoreconnect → Team key (App Manager) → download .p8 once
# Codemagic → Integrations → InfiniteASC → issuer/key/.p8
# Codemagic → App settings → Environment variables → group infinite_signing
#            + CERTIFICATE_PRIVATE_KEY, APP_STORE_CONNECT_* (all secure)
git tag v1.0.0 && git push origin v1.0.0        # → signed .ipa
# Apple Configurator 2 → Add → Apps → Infinite-tvOS.ipa
```
