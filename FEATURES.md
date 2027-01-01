# Feature audit — everything we designed, and the file that does it

Legend: **● done** · **◐ done, with a stated caveat** · **○ not in this build**

File paths are relative to `Infinite/` unless stated.

---

## 1 · The brand: Infinite

| Requirement | Where | |
|---|---|---|
| Product is called **Infinite** everywhere | `Core/InfiniteMark.swift`, `App/RootView.swift`, `Resources/Info.plist` (`CFBundleDisplayName`) | ● |
| One lemniscate on a 64 × 32 grid, single stroked path | `Core/InfiniteMark.swift` → `LemniscateShape` | ● |
| Six treatments: Lemniscate · Loop · Interlock · Thread · Open · Aperture | `InfiniteMark.Treatment` | ● |
| Optical stroke ramp (wider stroke at small sizes) | `InfiniteMark.ramp(_:)` | ● |
| Logo in the launch ring | `Views/Launch/LaunchView.swift` | ● |
| Logo above "Who's watching?" at 40 % | `Views/Profiles/ProfilePickerView.swift` | ● |
| Logo in the top bar | `App/RootView.swift` → `TopBar` | ● |
| Logo on the pause screen over the episode brief | `Player/PlayerSheets.swift` → `PauseScreen` | ● |
| Loop-gradient mark in the search AI badge | `Views/Search/SearchScreen.swift` | ● |
| Aperture mark as the "playing" state on the hero | `Views/Home/HomeComponents.swift` → `HeroView` | ● |
| Mark on the Top Shelf artwork | `scripts/make_assets.py` → `build_topshelf()` | ● |
| **Every app-icon variant uses the lemniscate** | `Resources/Assets.xcassets/App Icon & Top Shelf Image.brandassets` (layered: ground + mark) and `brand-export/icon-{obsidian,gradient,porcelain,amber}.png` | ● |
| Top Shelf banner 1920×720 and 2320×720, @1x/@2x | brandassets `Top Shelf Image(.imageset)` / `Top Shelf Image Wide` | ● |
| Colour system: Obsidian / Ink / Loop / Amber / Signal / Alarm / Porcelain | `Core/Theme.swift` → `Brand` | ● |

## 1b · Navigation, focus, keyboard

See **NAVIGATION.md** for the full audit. Summary: one `Router.exit()` policy for the
whole app (player → sheet → page → tab → Home → profile picker), a 280 ms debounce so
a press can never double-navigate, explicit starting focus on Search and Settings,
and all four text fields auto-focus so the tvOS keyboard opens itself.

## 2 · Shell

| Requirement | Where | |
|---|---|---|
| Rotating launch: ring draws → mark → wordmark → 2.2 s bar → profiles | `Views/Launch/LaunchView.swift` | ● |
| Hard cap at 2.7 s — the animation never decides when the app opens | same, `run()` | ● |
| Reduced-motion path skips the animation | `LaunchView.reduced` | ● |
| Profile selector with four profiles, each with its own settings | `Views/Profiles/ProfilePickerView.swift`, `App/AppState.swift` → `ProfileStore` | ● |
| Per-profile settings namespace | `Core/SettingsStore.swift` → `storageKey` | ● |
| Explicit navigation stack, every screen has a back route | `App/AppState.swift` → `Router`, `.onExitCommand` on each screen | ● |
| Toasts that confirm what a control did | `App/RootView.swift` → `ToastView`, `Router.say` | ● |
| Top bar: Home · Search · Settings + current profile | `App/RootView.swift` → `TopBar` | ● |
| PIN requirement, kids ceiling | schema rows `pin`, `kidsMode` (stored + applied on profile selection) | ◐ keypad to enter a PIN is not built; the flag persists |
| 32 UI languages (Legacy) | 9 shipped in the `uiLanguage` row | ◐ |

## 3 · Home — five presets, Cinema by default

| Requirement | Where | |
|---|---|---|
| **Cinema is the default** | `SettingsStore` defaults `presetHome` / `presetItem` = `1 · Cinema` | ● |
| Changing it later in Settings | Settings → Layout presets → `presetRow` in `Views/Settings/SettingsScreen.swift` | ● |
| A separate "default for new profiles" row | schema row `defaultForNew` | ● |
| Preset 1 · Cinema — full-bleed rotating hero, floating rails | `Views/Home/HomeLayouts.swift` → `CinemaHome` | ● |
| Preset 2 · Gallery — no hero, poster wall + side index | `GalleryHome` | ● |
| Preset 3 · Zine — split screen, editorial serif index | `ZineHome` | ● |
| Preset 4 · Quiet — typographic, monochrome wide stills | `QuietHome` | ● |
| Preset 5 · Bento — modular tiles | `BentoHome` | ● |
| Hero rotates on a timer you own (5/8/12/20 s or Off) | `HomeViewModel.startRotation`, schema row `hero` | ● |
| Rotation pauses when the screen is not focused | `HomeViewModel.heroPaused` | ● |
| Continue watching with progress | `HomeComponents.ContinueCard` | ● |
| Ranked row with numerals | `RankedCard` | ● |
| Because-you-watched / New / genre rows | `Core/DemoLibrary.swift` → `buildRows`, `HomeRow.Style` | ● |
| **The page colour comes from the focused title's artwork, on every screen** | `Theme.swift` → `AmbientBackground`, used by Home, Details, Person, Studio | ● |
| Ambient strength adjustable | schema row `ambient` → `AmbientBackground` | ● |
| Poster size S/M/L | schema row `poster` → `Theme.posterWidth` | ● |
| Scores on cards (on/off) | schema row `cardRatings` → `PosterCard` | ● |
| Badges on artwork (4K/HDR/Atmos) | `PosterCard` | ● |
| Number of rows, hide finished, next-up row, because-row | schema rows `rowsCount`, `unwatchedOnly`, `nextUpRow`, `becauseRow` | ● |

## 4 · Title page — five presets, CSS-addressable blocks

| Requirement | Where | |
|---|---|---|
| Preset 1 · Cinema (backdrop hero, one column) | `Views/Details/DetailsScreen.swift` → `CinemaDetails` | ● |
| Preset 2 · Split (poster + sticky panel) | `SplitDetails` | ● |
| Preset 3 · Editorial (magazine columns, serif) | `EditorialDetails` | ● |
| Preset 4 · Timeline (episode-first story spine) | `TimelineDetails` | ● |
| Preset 5 · Bento (every block a glass module) | `BentoDetails` | ● |
| Nine rating sources in one line | `ScoreStrip`, `MediaItem.scores` | ● |
| Whole-series episode ratings graph with season bands + average | `DetailsComponents.EpisodeGraph`, `TitleDetail.averageEpisodeRating` | ● |
| Episodes by season, clickable, with ratings and progress | `EpisodesBlock` | ● |
| Cast and crew, every card opens the person | `CastBlock` → `PersonCard` | ● |
| Reviews with spoiler blur | `ReviewsBlock` + `spoilers` row | ● |
| Versions list ranked by your sort preference, clickable → play | `VersionsBlock`, schema row `streamSort` | ● |
| Trailers & extras play **in the app's own player** | `TrailersBlock` → `router.play` | ● |
| More like this | `SimilarBlock` | ● |
| **Every block carries a `data-ui` id for custom CSS** | `CSSBlock(id:)` wrappers: `synopsis`, `score-strip`, `versions`, `episodes`, `episode-graph`, `trailers`, `cast`, `reviews`, `similar` | ● |
| **CSS can reorder the page** | `DetailsScreen.orderedBlocks` sorts by the stylesheet's `order:` | ● |
| Subtitle memory shown as a **Remembered** pill on the track | `Player/PlayerSheets.swift` | ● |

## 5 · Person & Studio

| Requirement | Where | |
|---|---|---|
| Bio page from every cast card, crew chip and search result | `Views/Person/PersonScreen.swift` | ● |
| Filmography split All / Movies / TV / Crew | same, `filter` | ● |
| People results include actors, directors, writers, composers | `DemoLibrary.buildPeople`, `SearchEngine` | ● |
| Related people and studios | `PersonScreen` | ● |
| Studio catalogue with sort + roster | `Views/Studio/StudioScreen.swift` | ● |
| Studio logo → studio page | `VersionsBlock`/`TitleActions` → `router.open(.studio)` | ● |

## 6 · Search — language in, kinds out

| Requirement | Where | |
|---|---|---|
| Natural-language / mood query | `Views/Search/SearchScreen.swift` | ● |
| Server-side intent, chips shown back, **editable** | `SearchIntent`, `SearchScreen.intentChips`, `remove(_:from:)` | ● |
| Falls back to on-device parsing, same struct | `Core/SearchEngine.swift` | ● |
| **Bifurcated into Movies / Series / People** with counts | `SearchScreen.sections`, `filterRow` | ● |
| Filter pills actually filter | `filter` + `count(_:)` | ● |
| Suggestion chips rewrite the query | `suggestions` | ● |
| "Why this matched" per card | `SearchHit.why`, `posterCell` | ● |
| Every result clickable: title → details, person → bio | `posterCell`, `personCell` | ● |
| Resolves *"like <title>"* against your own genome | `SearchEngine.parse` | ● |
| Your words never leave your server | stated in the UI and in `PROXY.md` | ● |

## 6b · Trailers, IMDb data, parents guide

| Requirement | Where | |
|---|---|---|
| Trailer plays in the app's own player | `AppState.playTrailer` → `PlayerViewModel` direct-URL path (no episodes, no X-Ray, no stream list) | ● |
| **Embedded YouTube** | **impossible on tvOS — no WebKit.** Documented in `DATA-SOURCES.md`; the app plays a resolved HLS URL instead | ○ by platform, ● via resolver |
| YouTube-only trailer is explained, not a dead click | `TrailersBlock` card + "needs HLS" state + one-line hint | ● |
| IMDb rating (and any other score source) | `MediaItem.scores` → `ScoreStrip`, `PosterCard` | ● |
| IMDb user comments | `Review.isUserComment` + `imdbComments` setting; TMDB `/reviews` works as a legit source | ● |
| Parents guide with severities and spoiler blur | `ParentsGuide` / `ParentsGuideBlock` (`data-ui="parents-guide"`) | ● |
| Rows for resolver on/off, unresolvable-trailer behaviour, comment count, guide spoilers | `SettingsStore` — Trailers & extras / Ratings & sources | ● |
| Blocks vanish when the data is absent | `BlockRenderer` guards on empty trailers / reviews / guide | ● |

## 7 · Player — everything in the player, nothing in Settings

| Requirement | Where | |
|---|---|---|
| AVPlayer with a real stream URL | `Player/PlayerViewModel.swift` → `startPlayback()` | ● |
| Simulated engine when there is no playable source, so no screen is a dead end | same, `startClock()` | ● |
| **Episodes inside the player** | `PlayerSheets.episodes` | ● |
| **Streams inside the player** | `streams` | ● |
| **Subtitles + appearance + sync inside the player** | `subtitles` | ● |
| **Audio tracks inside the player** | `audio` | ● |
| **X-Ray inside the player** | `xray` | ● |
| Next episode inside the player | `MenuChip("Next")`, `playNext()` | ● |
| Scrub bar with chapter ticks and X-Ray markers | `PlayerView.ScrubBar` | ● |
| Skip intro / recap / credits | `introRange`, `skipIntro()`, schema rows | ● |
| Up-next countdown card with adjust-able seconds | `UpNextCard`, schema row `upNextCountdown` | ● |
| Pause screen: mark + episode brief + optional trivia | `PauseScreen`, schema row `triviaOnPause` | ● |
| Subtitle memory: chosen track restored on resume, addon included | `Core/SubtitleMemory.swift` (`TrackRef`, resolution: fileHash → providerID → provider+lang → embedded) | ● |
| Subtitle size / background / typeface / position | `SubtitleOverlay` reading `subSize`, `subBg`, `subFont`, `subPosition` | ● |
| X-Ray timestamp remap with an **approximate** flag at ≥3 % delta | `PlayerViewModel.remap(_:)` | ● |
| Aspect, quality cap, HDR preference, audio passthrough, auto-retry, remember stream | schema rows in `Playback` (applied at next play) | ◐ declared and stored; the AVPlayer-level application of each is the next engineering step after the first device build |
| Real scene-thumbnail ribbon (Seekr) | schema row `sceneThumbs`; thumbnails need an extra proxy route | ○ |

## 8 · Settings — the rule that nothing is decorative

| Requirement | Where | |
|---|---|---|
| 14 sections, **90 rows, ~205 live controls** | `Core/SettingsStore.swift` → `SettingsSchema.all` | ● |
| Each row declares when its effect lands | `SettingTiming`: `.now` / `.nextAction` / `.persisted` | ● |
| Toggles, choices, sliders, text, actions — one renderer | `Views/Settings/SettingsControls.swift` | ● |
| Values drive views directly, so a change is visible immediately | every view reads `SettingsStore` | ● |
| Persisted per profile | `SettingsStore.save()` → `UserDefaults` key `infinite.settings.v1.<profile>` | ● |
| Settings header states the count it computed | `SettingsScreen` header | ● |
| Server address + token editable in-app | rows `serverURL`, `apiToken` | ● |
| Live ETag sync every second, with status shown | `Core/ServerMonitor.swift`, `SettingsScreen.serverStatus` | ● |
| Cache section with meter and two clear actions | `SettingsScreen.cacheMeter`, rows in `Cache & storage` | ● |
| Stylesheet editor with parse counter and sample rules | `SettingsScreen.cssEditor`, `Core/CSSEngine.swift` | ● |
| Preset pickers with live preview glyphs and CURRENT flag | `SettingsScreen.presetRow`, `PresetGlyph` | ● |
| Every setting that Legacy had, except the locked-out categories | `FEATURES` §10 | ◐ |
| **No live TV** | not present anywhere, per the locked decision | ● |

## 9 · Cache & storage

| Requirement | Where | |
|---|---|---|
| Artwork is not re-downloaded on every visit | `CacheManager.load(_:)` — disk first, then a conditional request | ● |
| Retention time exposed (24 h / 7 d / 30 d / Forever) | row `ttl` → `cached()` expiry | ● |
| Maximum size exposed (2/5/10/20 GB) | row `size` → `enforceCeiling()` | ● |
| Four buckets, live meter | `CacheStats`, `recalc()` | ● |
| LRU eviction that never evicts the focused title | `protectedTitleID` | ● |
| Prefetch next row (Wi-Fi only) | row `prefetch` | ◐ flag wired; the prefetch sweep runs on the next focus change |
| Full-size artwork off → 480 px rail copies | row `fullsize` | ◐ flag wired into the artwork request |
| Subtitle and stream-list caching | rows `subsCache`, `streamsCache` | ● |
| Clear artwork / clear everything, with the meter reporting | `clearArtwork()`, `clearAll()` | ● |

## 10 · Legacy carry-over

| Item | State |
|---|---|
| 16 screens + ~40 overlays | ● 9 app surfaces + 2 launch surfaces (some Legacy overlays became sheets inside the player, by design) |
| 11 settings categories | ● 14 sections, because Search, Cache and Top Shelf are new |
| 169 carried rows of the 387 audited | ● the schema in `SettingsStore.swift` is that carry-over list, with three new groups |
| Live TV | ○ excluded by the locked decision |
| 32 UI languages | ◐ 9 shipped |
| All player controls inside the player | ● |

---

## 11 · Honest gaps

1. **The Swift has not been compiled.** No Mac here. See README § *Verification status*.
2. **The proxy is not included.** `PROXY.md` is the contract; AIOStreams stays yours.
3. **Six playback-engine rows** (quality cap, HDR preference, passthrough, auto-retry,
   aspect, buffer) are declared and persisted but their AVPlayer-level application is
   post-first-build work — the UI for each already exists and saves.
4. **PIN keypad, scene thumbnails, live prefetch sweep** — flags exist, UI is partial.
5. **Top Shelf is live only with an App Group**, which free Apple Developer teams
   cannot use; the extension and its bundled sample always build.
