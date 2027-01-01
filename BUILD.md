# Building Infinite

## 1 · What CI needs to know

| Thing | Value |
|---|---|
| Project generator | XcodeGen ≥ 2.38 (`brew install xcodegen`) |
| Project file | `project.yml` → `Infinite.xcodeproj` (never committed) |
| Scheme | `Infinite` |
| Destination | `generic/platform=tvOS` |
| App bundle id | `com.infinite.tv` (change in `project.yml` + `codemagic.yaml`) |
| Extension bundle id | `com.infinite.tv.topshelf` |
| Deployment target | tvOS 17.0 |
| Signing | unsigned by default · automatic when the signed workflow runs |

## 2 · The unsigned workflow (start here)

`tvos-unsigned` in `codemagic.yaml`.

* Installs XcodeGen, generates the project, archives for `generic/platform=tvOS`
  with signing disabled, then packages
  `build/Infinite.xcarchive/Products/Applications/Infinite.app` into a
  `Payload/`-shaped `.ipa` and a `.zip`.
* Artifacts: `Infinite-tvOS-unsigned.ipa`, `Infinite-tvOS-unsigned.zip`,
  the `.xcarchive`, and the xcodebuild logs.
* This is the fastest way to prove the project compiles, and it is free.

If it fails, the error is almost always one of:

| Symptom | Fix |
|---|---|
| `xcodegen: command not found` | the `brew install xcodegen` step was skipped — keep it, or vendor a binary |
| `No such module 'TVServices'` | the extension target lost its `sdk: TVServices.framework` dependency in `project.yml` |
| `None of the input catalogs contained a matching app icon set named "App Icon & Top Shelf Image"` | the `.brandassets` folder was renamed or is not in the target — run `python3 scripts/make_assets.py` |
| `Multiple commands produce Info.plist` | `Resources/Info.plist` must stay in the `excludes` list of the app target |

## 3 · The signed workflow (installable .ipa)

**The complete click-by-click walkthrough — including what to download, the
`infinite_signing` environment group, the App Store Connect key, tagging `v1.0.0`
and getting the app onto the TV — is in [CODEMAGIC-STEP-BY-STEP.md](CODEMAGIC-STEP-BY-STEP.md).**
What follows is the summary.

`tvos-signed` in `codemagic.yaml`, triggered by a `v*` tag.

One-time Codemagic setup:

1. **Integrations → Developer Portal → Add key**: an App Store Connect API key
   (Issuer ID, Key ID, `.p8`). Name the integration **InfiniteASC** (or change
   `integrations.app_store_connect` in the YAML).
2. **Teams → Code signing identities → Upload**: your Apple **Development** or
   **Distribution** certificate (`.p12`) and its password. Codemagic asks for an
   RSA `CERTIFICATE_PRIVATE_KEY` — generate one with
   `ssh-keygen -t rsa -b 2048 -m PEM -f codemagic.key` and paste it.
3. Create the two bundle IDs in the Apple Developer portal:
   `com.infinite.tv` and `com.infinite.tv.topshelf`.
4. **App settings → Environment variables → group `infinite_signing`**: add
   `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_IDENTIFIER`,
   `APP_STORE_CONNECT_PRIVATE_KEY`, `CERTIFICATE_PRIVATE_KEY`.

Then tag a release:

```bash
git tag v1.0.0 && git push --tags
```

The workflow fetches profiles (`xcode-project use-profiles`), archives, and
exports with `ci/ExportOptions.plist`. `development` is the default method because
that is what sideloading wants; switch to `ad_hoc` for registered devices.

## 4 · Getting it onto the Apple TV

You have a signed `Infinite-tvOS.ipa`. Pick one:

**A · Xcode (simplest)**
```bash
xcodegen generate
open Infinite.xcodeproj      # select the Apple TV, ⌘R
```

**B · Sideloadly / Apple Configurator 2 (Mac)**
Drag the `.ipa` onto the Apple TV in Apple Configurator 2 → *Add* → *Apps*.
Sideloadly does the same for a development-signed build.

**C · Xcode Devices window**
Download the artifact from Codemagic, unzip, then
*Window → Devices and Simulators → Apple TV → +* and pick `Infinite.app`.

A development-signed build expires after 7 days (free account) or a year (paid).
Re-running the signed workflow re-signs it.

## 5 · Enabling the live Top Shelf (optional)

The extension ships and always builds. Out of the box it shows the artwork and the
bundled sample, because **App Groups are not available to personal (free) Apple
Developer teams**.

To make the shelf follow your history:

1. In the Apple Developer portal add the App Group `group.com.infinite.tv` to both
   identifiers.
2. In `project.yml`, uncomment in **both** targets:
   ```yaml
   CODE_SIGN_ENTITLEMENTS: InfiniteTopShelf/InfiniteTopShelf.entitlements
   # and for the app:
   CODE_SIGN_ENTITLEMENTS: Infinite/Infinite.entitlements
   ```
   (both `.entitlements` files are already in the repo).
3. `xcodegen generate` and rebuild. `TopShelfWriter` now writes
   `topshelf.json` into the shared container and the extension reads it.

## 6 · Regenerating the artwork

Every image in the repo is generated, not stock:

```bash
python3 -m pip install pillow numpy
python3 scripts/make_assets.py
```

That rebuilds the tvOS app icon (layered imagestack, six sizes), both Top Shelf
images (@1x/@2x), the four icon colourways in `brand-export/`, eight posters, six
backdrops and eight portrait plates. Nothing is licensed from anyone.

## 7 · App icon

The icon in every variant is the lemniscate, per the brand sheet:

| Variant | File |
|---|---|
| Obsidian (the icon the app ships) | `Infinite/Resources/Assets.xcassets/App Icon & Top Shelf Image.brandassets/**` |
| Obsidian, Gradient, Porcelain, Amber | `brand-export/icon-*.png` (1280×768) |

Swap the shipped variant by replacing `Back`/`Front` layers with the colourway you
prefer — the mark layer is separate from the ground layer precisely so this is a
one-file change.
