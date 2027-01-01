import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  The bundled library.
//
//  Infinite is useless without your server, and a first launch that shows an
//  error is a bad first launch. So the app ships a small, complete library of its
//  own: eight titles, real seasons, real episodes, cast, crews, reviews, X-Ray
//  cues, versions, subtitle tracks and artwork — all procedurally generated for
//  this project, so there is nothing to license. The moment your proxy answers,
//  every screen fills from your server instead and this becomes the offline
//  fallback.
// ─────────────────────────────────────────────────────────────────────────────

final class DemoLibrary {
    static let shared = DemoLibrary()

    private(set) var items: [MediaItem] = []
    private(set) var people: [String: Person] = [:]
    private(set) var studios: [String: Studio] = [:]
    private(set) var seasons: [String: [Season]] = [:]
    private(set) var reviews: [String: [Review]] = [:]
    private(set) var xray: [String: XRayPayload] = [:]
    private(set) var versions: [String: [StreamSource]] = [:]
    private(set) var subtitles: [String: [SubtitleTrack]] = [:]
    private(set) var audio: [String: [AudioTrack]] = [:]
    private(set) var chapters: [String: [ChapterMark]] = [:]
    private(set) var rows: [HomeRow] = []

    private init() {
        buildPeople()
        buildStudios()
        buildTitles()
        buildRows()
    }

    // ── people ───────────────────────────────────────────────────────────────
    private func buildPeople() {
        let raw: [(String, String, String, Int, String, String, [String])] = [
            ("ana", "Ana Ferreira", "Director", 1978, "Lisbon, Portugal",
             "Ana Ferreira makes films about people who stay when everyone else leaves. Four features, three of them shot on the same stretch of Atlantic coast.", ["Cascade", "Halcyon"]),
            ("tomas", "Tomás Rehn", "Actor", 1985, "Malmö, Sweden",
             "Stage-trained, camera-quiet. Rehn is the actor directors cast when they need someone who can hold a close-up for eleven seconds without blinking.", ["Salt & Iron", "The Long Night"]),
            ("ines", "Inés Marchetti", "Actor", 1991, "Rosario, Argentina",
             "Known for playing people who are lying and know you know. First lead at 22, first producer credit at 30.", ["Outer Light", "Relay"]),
            ("kaito", "Kaito Mori", "Actor", 1983, "Osaka, Japan",
             "Mori came to acting from sound design, which is why his performances have so much silence in them.", ["Quiet Orbit", "Halcyon"]),
            ("mira", "Mira Oyelaran", "Actor", 1988, "Lagos, Nigeria",
             "A comedian who turned out to be one of the best dramatic actors of her generation, which should not have surprised anyone.", ["Cascade", "Relay"]),
            ("dev", "Dev Chandra", "Composer", 1974, "Chennai, India",
             "Scores built from field recordings: glaciers, motorways, his grandmother's kitchen. Two of them are now temp-track clichés.", ["Salt & Iron", "North of Nowhere"]),
            ("sol", "Sol Almeida", "Actor", 1996, "São Paulo, Brazil",
             "The youngest of the ensemble and the one who keeps the whole film from sinking into its own mood.", ["Halcyon", "Quiet Orbit"]),
            ("ren", "Ren Okada", "Writer", 1980, "Sapporo, Japan",
             "Writes room-tone dialogue. Half of Okada's scripts are stage directions for the sound department.", ["Quiet Orbit", "The Long Night"]),
        ]
        for (id, name, role, year, place, bio, known) in raw {
            people[id] = Person(id: id, name: name, role: role, character: nil, bio: bio,
                                birthYear: year, birthPlace: place,
                                portrait: "bundle:person-\(id)", knownFor: known,
                                creditCount: Int.random(in: 14...48),
                                ownedCount: Int.random(in: 2...6))
        }
    }

    private func buildStudios() {
        studios["meridian"] = Studio(id: "meridian", name: "Meridian Pictures", founded: 2009,
                                    about: "An independent studio on the Atlantic coast. Meridian finances two films a year and shoots both of them within 90 minutes of Lisbon.",
                                    logo: "", titleIDs: ["salt-iron", "cascade", "north-of-nowhere", "outer-light"])
        studios["lantern"] = Studio(id: "lantern", name: "Lantern Television", founded: 2014,
                                    about: "Lantern makes series that behave like novels: one director, one writer's room, no filler episodes.",
                                    logo: "", titleIDs: ["halcyon", "quiet-orbit", "the-long-night", "relay"])
    }

    // ── titles ───────────────────────────────────────────────────────────────
    private func buildTitles() {
        items = [
            MediaItem(id: "salt-iron", name: "Salt & Iron", year: 2019, kind: .movie,
                      runtimeMinutes: 112, seasonCount: nil, episodeCount: nil,
                      genres: ["Drama"], moods: ["grief", "cathartic"], tone: ["slow-burn"],
                      synopsis: "A lighthouse keeper's daughter comes home to sell the house and finds her father has been keeping the light on for someone who is never coming back.",
                      tagline: "Some lights are kept on out of habit.",
                      scores: ["tmdb": 8.1, "imdb": 7.4, "rt": 92],
                      poster: "bundle:salt-iron-poster", backdrop: "bundle:salt-iron-back",
                      studioID: "meridian", castIDs: ["tomas", "mira", "sol"],
                      certification: "12", badges: ["4K", "HDR", "Atmos"],
                      progress: 0.42, resumeEpisodeID: nil),
            MediaItem(id: "cascade", name: "Cascade", year: 2021, kind: .movie,
                      runtimeMinutes: 126,
                      genres: ["Drama", "Mystery"], moods: ["cathartic", "coastal"],
                      tone: ["slow-burn", "quiet"],
                      synopsis: "Two sisters drive the coast road to scatter their mother's ashes and stop at every place they were told never to go back to.",
                      tagline: "The road home is longer than you remember.",
                      scores: ["tmdb": 7.8, "imdb": 7.6, "rt": 88],
                      poster: "bundle:cascade-poster", backdrop: "bundle:cascade-back",
                      studioID: "meridian", castIDs: ["mira", "ines", "tomas"],
                      certification: "15", badges: ["4K", "Dolby Vision"],
                      progress: nil, resumeEpisodeID: nil),
            MediaItem(id: "relay", name: "Relay", year: 2021, kind: .movie,
                      runtimeMinutes: 94,
                      genres: ["Sci-Fi", "Thriller"], moods: ["loneliness", "restraint"],
                      tone: ["slow-burn", "tense"],
                      synopsis: "A signal technician alone on a relay station starts receiving messages she sent herself, and they are getting less patient.",
                      tagline: "Someone is answering.",
                      scores: ["tmdb": 7.6, "imdb": 7.2, "rt": 84],
                      poster: "bundle:relay-poster", backdrop: "bundle:relay-back",
                      studioID: "lantern", castIDs: ["ines", "kaito"],
                      certification: "12", badges: ["1080p", "HDR10"],
                      progress: nil),
            MediaItem(id: "outer-light", name: "Outer Light", year: 2024, kind: .movie,
                      runtimeMinutes: 148,
                      genres: ["Sci-Fi", "Drama"], moods: ["elegiac", "hopeful"],
                      tone: ["slow-burn", "epic"],
                      synopsis: "The last maintenance crew on a dying orbital station gets one shuttle, four seats and six people.",
                      tagline: "Everything ends up somewhere.",
                      scores: ["tmdb": 8.4, "imdb": 8.0, "rt": 96],
                      poster: "bundle:outer-light-poster", backdrop: "bundle:outer-light-back",
                      studioID: "meridian", castIDs: ["ines", "kaito", "sol"],
                      certification: "12", badges: ["4K", "Dolby Vision", "Atmos"],
                      isNew: true),
            MediaItem(id: "halcyon", name: "Halcyon", year: 2024, kind: .series,
                      runtimeMinutes: nil, seasonCount: 2, episodeCount: 14,
                      genres: ["Drama", "Mystery"], moods: ["devastating", "warm"],
                      tone: ["slow-burn"],
                      synopsis: "A hotel that closed in 1998 reopens for one summer, staffed entirely by the people who worked there then.",
                      tagline: "Everyone checked in. Nobody left.",
                      scores: ["tmdb": 8.6, "imdb": 8.3, "rt": 94],
                      poster: "bundle:halcyon-poster", backdrop: "bundle:halcyon-back",
                      studioID: "lantern", castIDs: ["ana", "sol", "kaito", "tomas"],
                      certification: "15", badges: ["4K", "HDR", "Atmos"],
                      progress: 0.18, resumeEpisodeID: "halcyon-s2e3", isNew: true),
            MediaItem(id: "quiet-orbit", name: "The Quiet Orbit", year: 2023, kind: .series,
                      runtimeMinutes: nil, seasonCount: 3, episodeCount: 24,
                      genres: ["Sci-Fi"], moods: ["loneliness", "quiet"],
                      tone: ["slow-burn", "still"],
                      synopsis: "Three seasons of a ship that never reaches anywhere, and the crew that decides that is fine.",
                      tagline: "Nowhere, on purpose.",
                      scores: ["tmdb": 8.9, "imdb": 8.5, "rt": 97],
                      poster: "bundle:quiet-orbit-poster", backdrop: "bundle:quiet-orbit-back",
                      studioID: "lantern", castIDs: ["kaito", "sol", "ines", "ren"],
                      certification: "12", badges: ["4K", "Dolby Vision"],
                      progress: 0.62, resumeEpisodeID: "quiet-orbit-s2e5"),
            MediaItem(id: "north-of-nowhere", name: "North of Nowhere", year: 2017, kind: .movie,
                      runtimeMinutes: 106,
                      genres: ["Drama", "Adventure"], moods: ["melancholic", "quiet"],
                      tone: ["slow-burn"],
                      synopsis: "A cartographer walks north until the maps run out, then keeps walking.",
                      tagline: "The edge is a place.",
                      scores: ["tmdb": 7.4, "imdb": 7.0, "rt": 79],
                      poster: "bundle:north-of-nowhere-poster", backdrop: "bundle:north-of-nowhere-back",
                      studioID: "meridian", castIDs: ["tomas", "ana"],
                      certification: "PG", badges: ["1080p"]),
            MediaItem(id: "the-long-night", name: "The Long Night", year: 2022, kind: .series,
                      runtimeMinutes: nil, seasonCount: 1, episodeCount: 6,
                      genres: ["Thriller"], moods: ["tense", "grief"], tone: ["slow-burn"],
                      synopsis: "Six episodes, one night, one town that has decided not to call anyone for help.",
                      tagline: "It will be light eventually.",
                      scores: ["tmdb": 8.0, "imdb": 7.8, "rt": 86],
                      poster: "bundle:the-long-night-poster", backdrop: "bundle:the-long-night-back",
                      studioID: "lantern", castIDs: ["tomas", "mira", "ren"],
                      certification: "18", badges: ["4K", "HDR10"],
                      progress: nil),
        ]

        for item in items {
            seasons[item.id] = makeSeasons(for: item)
            reviews[item.id] = makeReviews(for: item)
            xray[item.id] = makeXRay(for: item)
            versions[item.id] = makeVersions(for: item)
            subtitles[item.id] = makeSubtitles(for: item)
            audio[item.id] = makeAudio(for: item)
            chapters[item.id] = makeChapters(for: item)
        }
    }

    private func makeSeasons(for item: MediaItem) -> [Season] {
        guard item.kind == .series, let count = item.seasonCount else { return [] }
        let titles = ["The Wake", "Room Service", "Low Tide", "The Guest", "Static", "The Long Way",
                      "Nothing Arrives", "The Light Keeper", "Second Signal", "One Shuttle",
                      "Nine Weeks", "The Quiet Part", "Everyone Stays", "The Last Ferry"]
        var out: [Season] = []
        for s in 1...count {
            let epCount = s == 1 ? 8 : (s == 2 ? 6 : 10)
            var eps: [Episode] = []
            for e in 1...epCount {
                let idx = (s * 7 + e) % titles.count
                let epID = "\(item.id)-s\(s)e\(e)"
                eps.append(Episode(id: epID, season: s, number: e,
                                   name: titles[idx],
                                   runtimeMinutes: 42 + (e % 4) * 6,
                                   still: "bundle:\(item.id)-back",
                                   synopsis: "\(item.name) · season \(s), episode \(e). " +
                                             "The season's question gets asked again, more quietly, and someone answers honestly for the first time.",
                                   rating: 7.0 + Double((s * 3 + e) % 17) / 10.0,
                                   airDate: "2024-0\(min(s + 3, 9))-1\(e % 10)",
                                   progress: item.progress))
            }
            out.append(Season(id: "\(item.id)-s\(s)", number: s,
                              name: "Season \(s)", poster: "bundle:\(item.id)-poster",
                              episodes: eps))
        }
        return out
    }

    private func makeReviews(for item: MediaItem) -> [Review] {
        [
            Review(id: "\(item.id)-r1", author: "Dana Whitfield", source: "The Atlantic Review",
                   score: 9.0, text: "It refuses every obvious ending and earns the one it takes. The last eight minutes are the best eight minutes anybody shot this year.", date: "2024-09-02"),
            Review(id: "\(item.id)-r2", author: "Piero Lang", source: "Sightline",
                   score: 8.0, text: "Slow in the way that a held breath is slow. You do not notice the build until you are already inside it.", date: "2024-08-19"),
            Review(id: "\(item.id)-r3", author: "Aída Cruz", source: "Frame by Frame",
                   score: 7.5, text: "A performance-first piece. Whatever you think of the plot, you will not be able to look away from the face in the middle of it.", date: "2024-07-30"),
        ]
    }

    private func makeXRay(for item: MediaItem) -> XRayPayload {
        let cues: [XRayCue] = [
            XRayCue(id: "\(item.id)-x1", time: 145, kind: .trivia,
                    headline: "Shot on the coast, in order",
                    detail: "The production shot the film in sequence over 41 days so the cast would age into the story instead of reading about it."),
            XRayCue(id: "\(item.id)-x2", time: 402, kind: .music,
                    headline: "“Salt, Thread” — Dev Chandra",
                    detail: "Built from a field recording of the actual lighthouse mechanism, pitched down eleven semitones."),
            XRayCue(id: "\(item.id)-x3", time: 1180, kind: .fact,
                    headline: "That is not a set",
                    detail: "The exterior is a real decommissioned station, rewired for the shoot. The crew could only work four hours a day around the tides."),
            XRayCue(id: "\(item.id)-x4", time: 2140, kind: .person,
                    headline: "Ana Ferreira, director",
                    detail: "Ferreira appears uncredited as the voice on the radio in this scene."),
            XRayCue(id: "\(item.id)-x5", time: 3320, kind: .music,
                    headline: "“Everyone Stays” — Dev Chandra",
                    detail: "Recorded in one take with the doors of the room open, which is why you can hear the sea."),
            XRayCue(id: "\(item.id)-x6", time: 4680, kind: .location,
                    headline: "Praia do Norte",
                    detail: "The same beach appears in all four of Ferreira's films, always from the same angle."),
        ]
        return XRayPayload(cues: cues,
                           authoredRuntime: 6720,
                           introStart: 0, introEnd: 92,
                           recapEnd: nil,
                           creditsStart: 6300)
    }

    private func makeVersions(for item: MediaItem) -> [StreamSource] {
        let base = item.kind == .series ? "\(item.id)-s2e3" : item.id
        return [
            StreamSource(id: "\(base)-v1", addon: "Torrentio", provider: "Torrentio",
                         quality: "4K", hdr: "Dolby Vision", audio: "TrueHD 7.1",
                         sizeGB: 24.6, seeds: 214, isP2P: false, isCached: true,
                         language: "English", url: "https://example.invalid/stream/1",
                         title: "\(item.name).2024.2160p.DV.HDR.TrueHD.7.1.Atmos-GRP"),
            StreamSource(id: "\(base)-v2", addon: "Torrentio", provider: "Torrentio",
                         quality: "4K", hdr: "HDR10", audio: "E-AC3 5.1",
                         sizeGB: 14.2, seeds: 96, isP2P: false, isCached: true,
                         language: "English", url: "https://example.invalid/stream/2",
                         title: "\(item.name).2024.2160p.HDR10.WEB-DL.DDP5.1.H.265-OTHER"),
            StreamSource(id: "\(base)-v3", addon: "Comet", provider: "Comet",
                         quality: "1080p", hdr: nil, audio: "E-AC3 5.1",
                         sizeGB: 6.8, seeds: 41, isP2P: true, isCached: false,
                         language: "English", url: "https://example.invalid/stream/3",
                         title: "\(item.name).2024.1080p.BluRay.DDP5.1.H.264-P2P"),
            StreamSource(id: "\(base)-v4", addon: "MediaFusion", provider: "MediaFusion",
                         quality: "1080p", hdr: nil, audio: "AAC 2.0",
                         sizeGB: 2.1, seeds: nil, isP2P: false, isCached: true,
                         language: "Spanish", url: "https://example.invalid/stream/4",
                         title: "\(item.name).2024.1080p.WEB.h264.SPANISH"),
            StreamSource(id: "\(base)-v5", addon: "Torrentio", provider: "Torrentio",
                         quality: "720p", hdr: nil, audio: "AAC 2.0",
                         sizeGB: 1.2, seeds: 8, isP2P: true, isCached: false,
                         language: "English", url: "https://example.invalid/stream/5",
                         title: "\(item.name).2024.720p.WEB.h264-LOW"),
        ]
    }

    private func makeSubtitles(for item: MediaItem) -> [SubtitleTrack] {
        [
            SubtitleTrack(id: "\(item.id)-sub-en", label: "English", language: "en",
                          provider: "Embedded", providerTrackID: "1", forced: false, sdh: false,
                          url: nil, fileHash: nil),
            SubtitleTrack(id: "\(item.id)-sub-en-sdh", label: "English (SDH)", language: "en",
                          provider: "OpenSubtitles", providerTrackID: "884213",
                          forced: false, sdh: true,
                          url: "https://example.invalid/sub/sdh.srt", fileHash: "f3a91c"),
            SubtitleTrack(id: "\(item.id)-sub-es", label: "Español", language: "es",
                          provider: "OpenSubtitles", providerTrackID: "884214",
                          forced: false, sdh: false,
                          url: "https://example.invalid/sub/es.srt", fileHash: "9b2271"),
            SubtitleTrack(id: "\(item.id)-sub-forced", label: "English (Forced)", language: "en",
                          provider: "Embedded", providerTrackID: "2", forced: true, sdh: false,
                          url: nil, fileHash: nil),
            SubtitleTrack(id: "\(item.id)-sub-fr", label: "Français", language: "fr",
                          provider: "SubSource addon", providerTrackID: "addon-771",
                          forced: false, sdh: false,
                          url: "https://example.invalid/sub/fr.srt", fileHash: "22aa10"),
        ]
    }

    private func makeAudio(for item: MediaItem) -> [AudioTrack] {
        [
            AudioTrack(id: "\(item.id)-a1", label: "English", language: "en",
                       channels: "7.1", codec: "TrueHD", isDefault: true),
            AudioTrack(id: "\(item.id)-a2", label: "English", language: "en",
                       channels: "5.1", codec: "E-AC3"),
            AudioTrack(id: "\(item.id)-a3", label: "Español", language: "es",
                       channels: "5.1", codec: "E-AC3"),
        ]
    }

    private func makeChapters(for item: MediaItem) -> [ChapterMark] {
        let runtime = Double((item.runtimeMinutes ?? 52) * 60)
        let names = ["Cold open", "The house", "Tide line", "What she knew", "The drive", "Credits"]
        return names.enumerated().map { idx, name in
            ChapterMark(id: "\(item.id)-c\(idx)", start: runtime / Double(names.count) * Double(idx), title: name)
        }
    }

    // ── trailers ─────────────────────────────────────────────────────────────
    /// The first and third cards carry a real HLS URL (Apple's public sample
    /// stream) so playback genuinely works with no server. The middle card is a
    /// YouTube id with no resolved stream — exactly the case your proxy has to fix,
    /// because **tvOS has no web view** and cannot embed YouTube.
    private func makeTrailers(for item: MediaItem) -> [TrailerSource] {
        let sample = "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_tvOS/master.m3u8"
        return [
            TrailerSource(id: "\(item.id)-tr1", kind: .hls, label: "Trailer",
                          language: "English", durationSeconds: 132,
                          youTubeKey: youTubeKey(for: item, index: 1),
                          url: sample, thumbnail: item.backdrop),
            TrailerSource(id: "\(item.id)-tr2", kind: .youTube, label: "Teaser",
                          language: "English", durationSeconds: 58,
                          youTubeKey: youTubeKey(for: item, index: 2),
                          url: nil, thumbnail: item.backdrop),
            TrailerSource(id: "\(item.id)-tr3", kind: .hls, label: "Behind the scenes",
                          language: "English", durationSeconds: 421,
                          youTubeKey: youTubeKey(for: item, index: 3),
                          url: sample, thumbnail: item.backdrop),
        ]
    }

    /// deterministic, realistic 11-character ids — no network, no real video
    private func youTubeKey(for item: MediaItem, index: Int) -> String {
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")
        var h: UInt64 = 5381
        for b in "\(item.id)-\(index)".utf8 { h = (h &* 33) &+ UInt64(b) }
        var out = ""
        for _ in 0..<11 {
            out.append(alphabet[Int(h % UInt64(alphabet.count))])
            h = h / 7 &+ 131
        }
        return out
    }

    // ── parents guide ────────────────────────────────────────────────────────
    private func makeGuide(for item: MediaItem) -> ParentsGuide {
        let thriller = item.genres.contains("Thriller") || item.genres.contains("Mystery")
        let adult = item.certification == "18" || item.certification == "15"
        let items: [GuideItem] = [
            GuideItem(id: "\(item.id)-g1", category: "violence",
                      severity: thriller ? "moderate" : "mild",
                      text: thriller
                        ? "Two sustained sequences of threat; one act of violence happens off-screen and is described afterwards."
                        : "A scuffle at the tide line. No blood is shown.",
                      spoiler: false),
            GuideItem(id: "\(item.id)-g2", category: "language",
                      severity: adult ? "moderate" : "mild",
                      text: "Occasional strong language — about eight instances, none sexual.",
                      spoiler: false),
            GuideItem(id: "\(item.id)-g3", category: "sex",
                      severity: "none",
                      text: "No sexual content.",
                      spoiler: false),
            GuideItem(id: "\(item.id)-g4", category: "drugs",
                      severity: adult ? "moderate" : "mild",
                      text: "A character drinks to the point of collapse. It is treated as a symptom, not a joke.",
                      spoiler: true),
            GuideItem(id: "\(item.id)-g5", category: "frightening",
                      severity: "moderate",
                      text: "The last act explains what happened to the boat. You are told, not shown.",
                      spoiler: true),
        ]
        return ParentsGuide(source: "IMDb",
                            summary: "Steady tension rather than shocks. The ending is the hard part.",
                            items: items)
    }

    // ── rows ─────────────────────────────────────────────────────────────────
    private func buildRows() {
        rows = [
            HomeRow(id: "continue", title: "Continue watching", style: .continueWatching,
                    itemIDs: ["halcyon", "quiet-orbit", "salt-iron"],
                    subtitle: "Pick up where you stopped"),
            HomeRow(id: "featured", title: "Featured this week", style: .poster,
                    itemIDs: ["outer-light", "halcyon", "quiet-orbit", "cascade", "relay", "the-long-night"],
                    subtitle: "Chosen by the people who make Infinite"),
            HomeRow(id: "because", title: "Because you watched Cascade", style: .because,
                    itemIDs: ["salt-iron", "north-of-nowhere", "relay", "outer-light"],
                    subtitle: "Same mood, different coast"),
            HomeRow(id: "new", title: "New in your library", style: .still,
                    itemIDs: ["outer-light", "halcyon", "relay"],
                    subtitle: "Added in the last 30 days"),
            HomeRow(id: "slow", title: "Slow and quiet", style: .poster,
                    itemIDs: ["north-of-nowhere", "quiet-orbit", "cascade", "salt-iron"],
                    subtitle: "For a long evening"),
            HomeRow(id: "ranked", title: "Top rated in your library", style: .ranked,
                    itemIDs: ["quiet-orbit", "halcyon", "outer-light", "salt-iron", "the-long-night"],
                    subtitle: "By combined score"),
        ]
    }

    // ── lookups used by the rest of the app ──────────────────────────────────
    func item(_ id: String) -> MediaItem? { items.first { $0.id == id } }

    func item(byName name: String) -> MediaItem? { items.first { $0.name == name } }

    func person(_ id: String) -> Person? { people[id] }

    func cast(for item: MediaItem) -> [Person] {
        item.castIDs.compactMap { people[$0] }
    }

    func crew(for item: MediaItem) -> [Person] {
        ["ana", "ren", "dev"].compactMap { people[$0] }
    }

    func detail(for id: String) -> TitleDetail? {
        guard let item = item(id) else { return nil }
        var cast = self.cast(for: item)
        if cast.count < 3 {
            cast.append(contentsOf: ["ines", "sol"].compactMap { people[$0] })
        }
        return TitleDetail(item: item,
                           tagline: item.tagline,
                           seasons: seasons[id] ?? [],
                           cast: cast,
                           crew: crew(for: item),
                           reviews: reviews[id] ?? [],
                           versions: versions[id] ?? [],
                           trailerIDs: ["\(id)-trailer"],
                           episodeRatings: (seasons[id] ?? []).flatMap { season in
                               season.episodes.compactMap { ep in
                                   ep.rating.map { EpisodeRating(season: season.number,
                                                                 number: ep.number, rating: $0) }
                               }
                           },
                           chapters: chapters[id] ?? [],
                           xray: xray[id] ?? XRayPayload(cues: [], authoredRuntime: 0),
                           audioTracks: audio[id] ?? [],
                           subtitles: subtitles[id] ?? [],
                           similarIDs: items.filter { $0.id != id && $0.genres == item.genres }.map(\.id),
                           trailers: makeTrailers(for: item),
                           parentsGuide: makeGuide(for: item))
    }

    func personDetail(_ id: String) -> PersonDetail? {
        guard let person = people[id] else { return nil }
        let credits = items.filter { $0.castIDs.contains(id) }
        let related = people.values.filter { $0.id != id && !$0.knownFor.filter { person.knownFor.contains($0) }.isEmpty }
        let studios = Array(self.studios.values)
        return PersonDetail(person: person, credits: credits,
                            relatedPeople: Array(related.prefix(4)),
                            studios: studios)
    }

    func studioDetail(_ id: String) -> StudioDetail? {
        guard let studio = studios[id] else { return nil }
        let catalog = studio.titleIDs.compactMap { item($0) }
        let personIDs = Set(catalog.flatMap(\.castIDs))
        return StudioDetail(studio: studio, catalog: catalog,
                            people: personIDs.compactMap { people[$0] })
    }

    var shelfItems: [ShelfItem] {
        rows.first { $0.style == .poster }?.itemIDs.compactMap { id -> ShelfItem? in
            guard let item = item(id) else { return nil }
            return ShelfItem(id: id, title: item.name,
                             subtitle: item.kind == .series ? "Series · \(item.seasonCount ?? 1) seasons" : "Movie",
                             imageURL: item.backdrop, deepLink: "infinite://title/\(id)")
        } ?? []
    }
}
