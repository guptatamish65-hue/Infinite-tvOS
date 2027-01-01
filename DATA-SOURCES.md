# Trailers, IMDb data and the parents guide — what works, and what can't

Straight answer, then the plumbing.

## 1 · The one-line verdicts

| You asked | Does Infinite show it? | Where it has to come from | Is it possible on tvOS? |
|---|---|---|---|
| **Embedded YouTube trailer** | **No — and it cannot exist on tvOS.** | — | ❌ Apple TV ships **no WebKit**: there is no `WKWebView`, no iframe, no embed. A trailer can only be played by `AVPlayer`, i.e. as HLS/MP4 |
| YouTube trailer *played natively* | ✅ yes, **if your proxy resolves it** | proxy turns the YouTube id into an HLS manifest; the app plays that | ✅ works, needs a resolver on your side |
| **IMDb rating** | ✅ yes | proxy → OMDb (free key) or IMDb datasets; the app renders whatever lands in `scores` | ✅ |
| **IMDb user comments** | ✅ yes | proxy → IMDb scraping (no public API, ToS risk) **or** TMDB `/reviews` (legit, free) | ✅ |
| **IMDb parents guide** | ✅ yes (new in this build) | proxy → IMDb scraping, or curated by you | ✅ |
| Nine rating sources at once | ◐ only the ones your proxy sends | OMDb gives IMDb/RT/Metacritic; TMDB gives its own | ✅ |

**Your AIOStreams server has none of this, and that is normal.** AIOStreams gives you
catalog + streams + Stremio-addon metadata. Trailers, comments and advisories are an
*enrichment* layer. So the proxy in `PROXY.md` has two jobs: normalise AIOStreams,
then enrich from TMDB / OMDb / whatever you scrape.

## 2 · The tvOS fact that decides the trailer question

There is no `WKWebView` on tvOS. Apple never shipped WebKit for the Apple TV, and
there is no public YouTube player SDK for tvOS. Every tvOS client that plays YouTube
content does the same thing: it gets a **direct stream URL** and hands it to
`AVPlayer`. That is why the model below carries *both* an id and a URL.

```
TrailerSource
  kind        : hls | file | youTube
  youTubeKey  : "dQw4w9WgXcQ"      ← what TMDB gives you
  url         : "https://…/master.m3u8"  ← what your resolver gives you
  isPlayable  : url != nil          ← the only thing that decides Play vs Explain
```

* **`url` present** → tapping the card opens the app's own player and plays it.
* **only `youTubeKey`** → the card is labelled *“YouTube · id only, no stream, needs
  HLS”*, tapping it explains why instead of opening a black screen, and the block
  prints one line saying the proxy has to resolve it.
* Settings → **Trailers & extras → YouTube resolver → Off** makes those cards
  disappear entirely instead of being explained.

To actually make one play, add a resolver route to your proxy — a small service that
takes a YouTube id and returns an HLS URL:

```bash
# the contract the app expects
curl -s "http://proxy:8787/v1/trailer/dQw4w9WgXcQ"
{ "hls": "https://resolver.example/master.m3u8", "expiresIn": 3600, "height": 1080 }
```

Under the hood that is usually `yt-dlp -g -f "bv*+ba/b" <url>` (or an
Invidious/Piped instance) cached for the life of the URL. Note that this is against
YouTube's terms of service — a legitimate alternative is to host trailers you own or
to link to the YouTube app instead of playing it inside Infinite. The app does not
care which you choose; it only reads `url`.

## 3 · What exists in the code now

| Thing | Where |
|---|---|
| `TrailerSource`, `TrailerKind`, `ParentsGuide`, `GuideItem`, `GuideSeverity` | `Infinite/Core/Models.swift` |
| Trailer cards with HLS / YouTube-id states, durations, and the “needs HLS” explanation | `Views/Details/DetailsComponents.swift` → `TrailersBlock` |
| Parents-guide block with per-category severity, spoiler blur, and a source line | same → `ParentsGuideBlock` |
| Reviews that distinguish critic quotes from user comments, with an on/off switch | same → `ReviewsBlock` (`Review.isUserComment`) |
| Playing a trailer in the real player (no episodes, no X-Ray, no stream list) | `Player/PlayerViewModel.swift` (`isTrailer`, direct URL), `App/AppState.swift` (`playTrailer`) |
| Settings rows: resolver on/off, what to do with unresolvable trailers, IMDb comments on/off, how many, parents guide on/off, hide guide spoilers | `Core/SettingsStore.swift` |
| `data-ui` ids for custom CSS: `trailers`, `parents-guide` | `CSSBlock` wrappers |
| Demo data so you can see every state without a server | `Core/DemoLibrary.swift` → `makeTrailers`, `makeGuide` |

The bundled demo library now ships three trailer cards per title: two with a real
HLS URL (Apple's public sample stream, so playback genuinely works) and one with a
YouTube id and no stream — the exact state your server will be in until you add a
resolver.

## 4 · Where each datum can come from (practical)

### IMDb rating
* **OMDb** — `?i=tt0133093&apikey=…` returns `imdbRating`, `imdbVotes`, and a
  `Ratings` array (IMDb / Rotten Tomatoes / Metacritic). Free key, ~1 000/day.
* **IMDb datasets** — free, nightly TSV dumps of ratings. Best for a big library.
* Map either into `MediaItem.scores`, e.g. `{"imdb": 8.7, "rt": 88, "mc": 73}`.
  The app prints whatever keys are there (`IMDB 8.7 · RT 88 …`), so nothing else
  has to change.

### IMDb user comments
* IMDb has **no public API** for comments. Options, in order of how much I would
  recommend them:
  1. **TMDB reviews** — `GET /movie/{id}/reviews` is official and free. Map
     `author` → `Review.author`, `content` → `Review.text`, `source: "TMDB"`,
     `isUserComment: true`.
  2. Scrape IMDb “user reviews” from your proxy, cache for days, accept that it
     breaks periodically and is against their terms.
  3. Skip it: the block already shows critic quotes only, and the reviews row
     disappears cleanly if you send nothing.

### Parents guide
* No official API either. Three honest routes:
  1. **Curate** the categories you care about for the titles in your library — the
     model is five categories × four severities, so it is a small table.
  2. Scrape `imdb.com/title/tt…/parentalguide`, cache aggressively (it changes
     rarely). Same ToS caveat.
  3. Do nothing: keep `parentsGuide: null` and the block is simply absent. The
     certification badge (`15`, `18`, `PG`) still shows on the title page because
     that comes with the normal metadata.

Send it as:

```json
"parentsGuide": {
  "source": "IMDb",
  "summary": "Steady tension rather than shocks.",
  "items": [
    { "id": "g1", "category": "violence", "severity": "moderate",
      "text": "Two sustained sequences of threat; one act off-screen.", "spoiler": false },
    { "id": "g4", "category": "drugs", "severity": "moderate",
      "text": "A character drinks to the point of collapse.", "spoiler": true }
  ]
}
```

`severity` is `none | mild | moderate | severe`; the block computes the peak itself
and colours the badge.

## 5 · What you will see the first time, with your server as it is today

| Screen element | Result |
|---|---|
| Poster, backdrop, scores you do send, episodes, cast, versions, subtitles | work — from AIOStreams |
| Trailers | the posters appear; cards with a YouTube id say *needs HLS* until you add the resolver |
| Reviews | hidden if you send none (no empty shell) |
| Parents guide | hidden if you send none |
| Certification badge | shows, from normal metadata |

Nothing here is a dead click, and nothing pretends to be working when it isn't —
which was the rule from the mockups.
