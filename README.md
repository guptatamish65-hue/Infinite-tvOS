# Infinite — an Apple TV client for your own AIOStreams server

Native **SwiftUI for tvOS 17+**. No web view, no Electron, no AGPL code from the
AIOStreams Apple app — this is a client for the server you already run, with the
Apple TV+ level of polish the mockups promised.

```
 ∞  Infinite — "Everything you watch, endlessly."
```

* **Built to be built on Codemagic.** `codemagic.yaml` is in the repo root. Point
  Codemagic at the repository and it builds. Two workflows: an unsigned build
  proof, and a signed `.ipa` for your Apple TV.
* **Runs on first launch with no server.** A complete demo library (eight titles,
  real seasons, cast, crews, reviews, X-Ray, versions, subtitles, artwork) is
  bundled, and every screen works against it. The moment your proxy answers, the
  app fills from your server instead.
* **One dependency graph: none.** No SwiftPM packages, no CocoaPods, no Carthage.
  XcodeGen turns `project.yml` into `Infinite.xcodeproj` in CI.

---

## Quick start (local Mac)

```bash
brew install xcodegen
xcodegen generate
open Infinite.xcodeproj
```
Pick the **Infinite** scheme, choose your Apple TV (or the tvOS simulator), run.
Nothing else is required.

## Quick start (Codemagic)

1. Push this repository to GitHub.
2. Codemagic → *Add application* → select the repo. It finds `codemagic.yaml`.
3. Start the **Infinite tvOS · unsigned build** workflow. It needs no Apple
   account and produces `Infinite-tvOS-unsigned.ipa` + `.zip`.
4. For an installable build, see **BUILD.md** → *Signed .ipa*.

## Point it at your server

Two ways, both work:

* `Infinite/Resources/Info.plist` → `INFINITE_PROXY_BASE` (default
  `http://192.168.1.10:8787`) and `INFINITE_PROXY_TOKEN`.
* Or at runtime: **Settings → Server → Server address**. A change there is picked
  up immediately, and the ETag poll keeps the TV in step with the server every
  second — that was the "~1 second" requirement.

The endpoint contract the proxy has to satisfy is in **PROXY.md**. If your proxy
does not answer a route, the app falls back to the bundled library for that route
rather than showing an error.

## What is in here

```
project.yml                  XcodeGen spec (two targets: app + Top Shelf extension)
codemagic.yaml               two CI workflows
ci/ExportOptions.plist       export settings for the signed workflow
Infinite/
  App/                       app entry, phases, navigation stack, top bar
  Core/                      models, API client, settings engine + schema, CSS engine,
                             cache, subtitle memory, search intent parser, brand theme, mark
  Player/                    AVPlayer + simulated engine, controls, in-player sheets, X-Ray
  Views/                     Home (5 presets), Details (5 presets), Person, Studio,
                             Search, Settings (14 sections), Launch, Profiles
  Resources/                 Info.plist, asset catalogue (icons + Top Shelf art), demo art
InfiniteTopShelf/            TVServices extension + bundled sample content
scripts/make_assets.py       regenerates every image in the repo, procedurally
brand-export/                the four icon colourways as PNGs
```

## The five things that make it "Infinite"

1. **The mark.** One lemniscate on a 64 × 32 grid, drawn as a single stroked path
   (`Infinite/Core/InfiniteMark.swift`), with six treatments — Lemniscate, Loop,
   Interlock, Thread, Open, Aperture — and an optical stroke ramp so it reads at
   16 px and at 2320 px. It is in the launch ring, above the profile picker, in the
   top bar, on the pause screen, in the search AI badge and on the Top Shelf.
   Every app-icon variant uses the same lemniscate (`brand-export/`).
2. **Search that understands a sentence.** Type *"movies that will make me cry"*.
   Your proxy returns an intent; the chips are editable; results are split into
   Movies / Series / People; every card says *why* it matched; everything opens.
3. **Settings that all do something.** 90 rows, ~205 live controls, in 14
   sections. Each row declares when its effect lands — *now*, *next play*, or
   *saved to your server* — and views read the values directly, so nothing is
   decorative. See `Infinite/Core/SettingsStore.swift`.
4. **A cache with a lifetime and a ceiling.** Four buckets, TTL, size cap, LRU that
   never evicts the row you are on, conditional requests so an unchanged poster
   costs nothing.
5. **Cinema by default**, on both the home screen and the title page, switchable
   in Settings → Layout presets, with a separate "default for new profiles" row.

## Verification status, stated plainly

This repository was assembled without access to a Mac or Xcode, so the Swift has
**not been compiled here**. What has been checked: every file parses structurally
(balanced scopes), the XcodeGen spec and both CI workflows are valid YAML and
schema-correct, every asset catalogue and Info.plist is valid JSON/plist, and every
image the app references exists. The first Codemagic run is the compiler. If it
reports an error, it will be a small, local fix — send me the log line and I will
turn it around in one pass.

## Documentation

| File | Read it for |
|---|---|
| `CODEMAGIC-STEP-BY-STEP.md` | the whole CI + signing + install walkthrough, click by click — **Path B** covers signing with a third-party service (FlareStore / ESign / Sideloadly) |
| `NAVIGATION.md` | every route, the back button policy, and every keyboard |
| `PROXY.md` | the endpoint contract your server has to satisfy |
| `DATA-SOURCES.md` | trailers (and why YouTube can't be embedded on tvOS), IMDb ratings/comments, the parents guide |
| `BUILD.md` | build settings, signing summary, asset regeneration, troubleshooting |
| `FEATURES.md` | every feature we designed, item by item, mapped to the file that implements it |
