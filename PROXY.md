# The proxy contract

Infinite never talks to TMDB, OpenSubtitles or an addon. The Apple TV talks to
**your** proxy, and the proxy talks to your AIOStreams server with your keys. Every
response below is decoded into `Infinite/Core/Models.swift`; if a route 404s, times
out, or returns something undecodable, the app falls back to the bundled library
for that route and keeps working.

Base URL: `INFINITE_PROXY_BASE` (Info.plist) or Settings → Server.
Auth: `Authorization: Bearer <token>` on every request.

| Method | Path | Returns |
|---|---|---|
| GET | `/v1/home` | `[HomeRow]` |
| GET | `/v1/title/{id}` | `TitleDetail` |
| GET | `/v1/person/{id}` | `PersonDetail` |
| GET | `/v1/studio/{id}` | `StudioDetail` |
| GET | `/v1/search?q=` | `SearchResponse` |
| GET | `/v1/streams/{id}` | `[StreamSource]` |
| GET | `/v1/subtitles/{id}` | `[SubtitleTrack]` |
| GET | `/v1/xray/{id}` | `XRayPayload` |
| GET | `/v1/config` | `ServerConfig` + `ETag` header |
| POST | `/v1/settings` | `{profile, key, value}` |

## `/v1/config` and the one-second rule

The app polls this route every second with `If-None-Match: <etag>`. Answer **304**
when nothing changed (cheap, no body) and **200** with a new `ETag` when it did.
On a new ETag the app bumps a generation counter — that is what makes a row you
hide on the server disappear from the TV immediately instead of at the next launch.

```http
GET /v1/config
If-None-Match: "cfg-71"

200 OK
ETag: "cfg-72"

{ "name": "My AIOStreams", "version": "2.4.1", "etag": "cfg-72",
  "catalogCount": 412, "capabilities": ["search.intent", "xray", "subtitles.addon"] }
```

## `/v1/search` — intent first

The model runs on your server, not on the TV, and the query never leaves your
network.

```json
{
  "intent": { "mood": ["melancholic","cathartic"], "genre": ["Drama"],
              "tone": ["slow-burn"], "exclude": ["Horror"], "kind": ["movie"] },
  "hits": [
    { "id": "m-cascade", "entity": "movie", "refID": "cascade",
      "name": "Cascade", "artwork": "https://…/poster.jpg",
      "meta": "2021 · 2 h 6 m · Drama, Mystery",
      "why": ["cathartic","coastal"], "matched": 4, "of": 4,
      "score": 0.91, "chips": [] }
  ],
  "tookMilliseconds": 400,
  "interpretedBy": "server"
}
```

`entity` is `movie | series | person | studio`. The chips under the field are
`intent` — the user can remove one and the app re-searches on-device with the
edited intent, so a wrong parse is a one-tap correction rather than a retype.

If your server has no model, omit `/v1/search` entirely: the app parses the
sentence itself (`Infinite/Core/SearchEngine.swift`) and returns the identical
struct with `interpretedBy: "on-device"`.

## `/v1/streams` — what the player can actually play

```json
[ { "id": "v1", "addon": "Torrentio", "provider": "Torrentio",
    "quality": "4K", "hdr": "Dolby Vision", "audio": "TrueHD 7.1",
    "sizeGB": 24.6, "seeds": 214, "isP2P": false, "isCached": true,
    "language": "English", "url": "https://…/stream.m3u8",
    "title": "Outer.Light.2024.2160p.DV.HDR.TrueHD.7.1-GRP" } ]
```

* `url` must be playable by AVPlayer (`m3u8`, `mp4`, `mov`). Anything your server
  would have to transcode should be served by the proxy already remuxed.
* `isP2P: true` is shown greyed and labelled in the stream list rather than hidden —
  you can see why a title failed, which was the point.
* Sources your proxy says are unplayable are still returned; the app filters.

## `/v1/subtitles` — tracks, not just languages

```json
[ { "id": "s1", "label": "English (SDH)", "language": "en",
    "provider": "OpenSubtitles", "providerTrackID": "884213",
    "forced": false, "sdh": true,
    "url": "https://…/s1.srt", "fileHash": "f3a91c" } ]
```

`provider` + `providerTrackID` + `fileHash` are the three keys the on-device
subtitle memory matches on, in that order. Return them consistently and the
remembered track survives restarts, stream switches and (with watch-state sync on)
your other Apple TV.

## `/v1/trailer/{youTubeKey}` — the resolver (optional but needed for trailers)

tvOS has no web view, so a YouTube *embed* is impossible. Resolve the id to an HLS
manifest and this is all the app needs:

```http
GET /v1/trailer/dQw4w9WgXcQ
200 OK
{ "hls": "https://resolver.example/master.m3u8", "expiresIn": 3600, "height": 1080 }
```

Return `404` and the app shows the trailer card as *“needs HLS”* with an
explanation. See **DATA-SOURCES.md** for the honest options (and the ToS caveat).

## Extended fields on `/v1/title/{id}`

```json
{
  "item": { "id": "cascade", "imdbID": "tt1234567",
            "scores": { "imdb": 7.6, "tmdb": 7.8, "rt": 88 },
            "externalIDs": { "tmdb": "603", "imdb": "tt1234567" } },

  "trailers": [
    { "id": "t1", "kind": "hls", "label": "Trailer", "language": "English",
      "durationSeconds": 132, "youTubeKey": "dQw4w9WgXcQ",
      "url": "https://…/master.m3u8", "thumbnail": "https://…/still.jpg" },
    { "id": "t2", "kind": "youTube", "label": "Teaser",
      "youTubeKey": "aBcDeFgHiJk", "url": null }
  ],

  "reviews": [
    { "id": "r1", "author": "dana_w", "source": "IMDb",
      "isUserComment": true, "score": null,
      "text": "Refuses every obvious ending…", "date": "2024-09-02" }
  ],

  "parentsGuide": {
    "source": "IMDb",
    "summary": "Steady tension rather than shocks.",
    "items": [ { "id": "g1", "category": "violence", "severity": "moderate",
                 "text": "Two sustained sequences of threat.", "spoiler": false } ]
  }
}
```

Every one of these is optional. Omit it and the block is not drawn — the title page
never shows an empty shell. **DATA-SOURCES.md** has the source options for each
(TMDB, OMDb, curated, scraped).

## `/v1/xray` — timestamps authored, not scraped

```json
{ "cues": [ { "id": "x1", "time": 402, "kind": "music",
              "headline": "“Salt, Thread” — Dev Chandra",
              "detail": "Built from a field recording of the lighthouse mechanism." } ],
  "authoredRuntime": 6720, "introStart": 0, "introEnd": 92,
  "creditsStart": 6300 }
```

`authoredRuntime` is the runtime the cues were written against. If the file you are
watching differs by ≥3 %, the app remaps every timestamp linearly
(`intro_offset + t × playing/authorship`) and labels the cue **approximate**
instead of lying to you.

## `/v1/settings` (POST)

```json
{ "profile": "nadia", "key": "presetHome", "value": "1 · Cinema" }
```
Write-through only. The app reads from its own on-device mirror on launch and
applies the server copy when `/v1/config` reports a new generation, so a settings
change never blocks the UI.

## CORS and origins

The app sends no `Origin` header, so a same-origin-only proxy is fine. It does send
`User-Agent: Infinite/<version> tvOS` — use that if you want to log by client.
