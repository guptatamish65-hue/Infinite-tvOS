import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  The whole data model of Infinite. Everything is Codable so it can come from
//  the proxy, from the on-device cache, or from the bundled demo library.
// ─────────────────────────────────────────────────────────────────────────────

enum MediaKind: String, Codable, Hashable {
    case movie, series
    var label: String { self == .movie ? "Movie" : "Series" }
}

/// Artwork is addressed by string so the same view renders bundled demo art and
/// remote cached art:  "bundle:person-ana"  ·  "https://…/poster.jpg"
enum Art {
    static let bundlePrefix = "bundle:"
    static func isBundled(_ s: String) -> Bool { s.hasPrefix(bundlePrefix) }
    static func bundledName(_ s: String) -> String { String(s.dropFirst(bundlePrefix.count)) }
    static func remote(_ s: String) -> URL? { s.hasPrefix("http") ? URL(string: s) : nil }
}

struct MediaItem: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var year: Int
    var kind: MediaKind
    var runtimeMinutes: Int? = nil
    var seasonCount: Int? = nil
    var episodeCount: Int? = nil
    var genres: [String] = []
    var moods: [String] = []
    var tone: [String] = []
    var synopsis: String = ""
    var tagline: String? = nil
    var scores: [String: Double] = [:]      // "tmdb": 8.1, "imdb": 7.9, …
    var poster: String = ""
    var backdrop: String = ""
    var logo: String? = nil
    var studioID: String? = nil
    var castIDs: [String] = []
    var certification: String? = nil
    var badges: [String] = []                // "4K", "HDR", "Dolby Vision", "Atmos"
    var progress: Double? = nil              // 0…1 for continue-watching
    var resumeEpisodeID: String? = nil
    var isNew: Bool = false
    var imdbID: String? = nil                // filled by your proxy if it has one
    var externalIDs: [String: String] = [:]  // "tmdb": "603", "imdb": "tt1234567", …

    var scoreLine: String {
        scores.sorted { $0.value > $1.value }
              .prefix(3)
              .map { "\($0.key.uppercased()) \(String(format: "%.1f", $0.value))" }
              .joined(separator: "  ·  ")
    }
}

struct Episode: Identifiable, Codable, Hashable {
    var id: String
    var season: Int
    var number: Int
    var name: String
    var runtimeMinutes: Int
    var still: String
    var synopsis: String
    var rating: Double? = nil
    var airDate: String? = nil
    var progress: Double? = nil
    var code: String { "S\(season) E\(number)" }
}

struct Season: Identifiable, Codable, Hashable {
    var id: String
    var number: Int
    var name: String
    var poster: String
    var episodes: [Episode]
    var episodeCount: Int { episodes.count }
}

struct Person: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var role: String            // Actor · Director · Writer · Composer
    var character: String? = nil
    var bio: String = ""
    var birthYear: Int? = nil
    var birthPlace: String? = nil
    var portrait: String = ""
    var knownFor: [String] = []
    var creditCount: Int = 0
    var ownedCount: Int = 0
}

struct Studio: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var founded: Int? = nil
    var about: String = ""
    var logo: String = ""
    var titleIDs: [String] = []
}

struct Review: Identifiable, Codable, Hashable {
    var id: String
    var author: String
    var source: String          // "IMDb", "TMDB", "Sightline"…
    var isUserComment: Bool = false   // IMDb/TMDB user comments vs. a critic quote
    var score: Double? = nil
    var text: String
    var date: String? = nil
}


// ── trailers ─────────────────────────────────────────────────────────────────
//  tvOS has NO web view: there is no WebKit on Apple TV, so a YouTube *embed* is
//  impossible. A trailer can only be played by AVPlayer, which means the proxy
//  has to turn a YouTube id into an HLS manifest. This type carries both, so the
//  app plays whatever it is given and says plainly when only an id arrived.

enum TrailerKind: String, Codable { case hls, file, youTube }

struct TrailerSource: Identifiable, Codable, Hashable {
    var id: String
    var kind: TrailerKind = .youTube
    var label: String = "Trailer"
    var language: String = "English"
    var durationSeconds: Int? = nil
    var youTubeKey: String? = nil
    var url: String? = nil              // playable HLS/file, when the proxy resolved it
    var thumbnail: String = ""
    var isPlayable: Bool { !(url ?? "").isEmpty }
}

// ── parents guide ────────────────────────────────────────────────────────────

enum GuideSeverity: String, Codable, CaseIterable {
    case none, mild, moderate, severe
    var order: Int {
        switch self { case .none: return 0; case .mild: return 1
                      case .moderate: return 2; case .severe: return 3 }
    }
    var label: String { rawValue.capitalized }
}

struct GuideItem: Identifiable, Codable, Hashable {
    var id: String
    var category: String          // violence · language · sex · drugs · frightening
    var severity: String          // none · mild · moderate · severe
    var text: String
    var spoiler: Bool = false

    var severityValue: GuideSeverity { GuideSeverity(rawValue: severity) ?? .none }
    var symbol: String {
        switch category {
        case "violence": return "bolt.fill"
        case "language": return "text.bubble"
        case "sex": return "heart"
        case "drugs": return "pills"
        default: return "exclamationmark.triangle"
        }
    }
}

struct ParentsGuide: Codable, Hashable {
    var source: String = "IMDb"
    var summary: String? = nil
    var items: [GuideItem] = []
    /// highest severity present — what the badge on the title page shows
    var peak: GuideSeverity {
        items.map(\.severityValue).max { $0.order < $1.order } ?? .none
    }
}

struct StreamSource: Identifiable, Codable, Hashable {
    var id: String
    var addon: String
    var provider: String
    var quality: String          // "4K", "1080p"
    var hdr: String? = nil       // "Dolby Vision", "HDR10"
    var audio: String? = nil     // "TrueHD 7.1", "Atmos"
    var sizeGB: Double
    var seeds: Int? = nil
    var isP2P: Bool = false
    var isCached: Bool = true
    var language: String = "English"
    var url: String
    var title: String            // the raw release name, for the info line

    var isPlayable: Bool { URL(string: url) != nil && !isP2P }
}

struct SubtitleTrack: Identifiable, Codable, Hashable {
    var id: String
    var label: String
    var language: String         // BCP-47-ish, "en", "es", "pt-BR"
    var provider: String         // "Embedded", "OpenSubtitles", "Addic7ed", addon name
    var providerTrackID: String? = nil
    var forced: Bool = false
    var sdh: Bool = false
    var url: String? = nil
    var fileHash: String? = nil
    var isEmbedded: Bool { provider == "Embedded" }

    var displayLabel: String {
        var parts = [language.uppercased()]
        if sdh { parts.append("SDH") }
        if forced { parts.append("Forced") }
        return parts.joined(separator: " · ")
    }
}

struct AudioTrack: Identifiable, Codable, Hashable {
    var id: String
    var label: String
    var language: String
    var channels: String         // "5.1", "7.1", "Stereo"
    var codec: String            // "TrueHD", "E-AC3"
    var isDefault: Bool = false
}

enum XRayKind: String, Codable { case trivia, music, fact, person, location }

struct XRayCue: Identifiable, Codable, Hashable {
    var id: String
    var time: Double             // authored timestamp, in seconds
    var kind: XRayKind
    var headline: String
    var detail: String
    var artwork: String? = nil
}

struct XRayPayload: Codable {
    var cues: [XRayCue]
    var authoredRuntime: Double      // seconds the cues were written against
    var introStart: Double? = nil
    var introEnd: Double? = nil
    var recapEnd: Double? = nil
    var creditsStart: Double? = nil
}

struct ChapterMark: Identifiable, Codable, Hashable {
    var id: String
    var start: Double
    var title: String
}

struct HomeRow: Identifiable, Codable, Hashable {
    enum Style: String, Codable { case hero, continueWatching, poster, still, ranked, genre, because }
    var id: String
    var title: String
    var style: Style
    var itemIDs: [String]
    var subtitle: String?
}

struct TitleDetail: Codable {
    var item: MediaItem
    var tagline: String? = nil
    var seasons: [Season]
    var cast: [Person]
    var crew: [Person]
    var reviews: [Review]
    var versions: [StreamSource]
    var trailerIDs: [String]
    var episodeRatings: [EpisodeRating]
    var chapters: [ChapterMark]
    var xray: XRayPayload
    var audioTracks: [AudioTrack]
    var subtitles: [SubtitleTrack]
    var similarIDs: [String]
    var trailers: [TrailerSource] = []
    var parentsGuide: ParentsGuide? = nil

    var allEpisodes: [Episode] { seasons.flatMap(\.episodes) }
}

struct EpisodeRating: Codable, Hashable {
    var season: Int
    var number: Int
    var rating: Double
}

struct PersonDetail: Codable {
    var person: Person
    var credits: [MediaItem]
    var relatedPeople: [Person]
    var studios: [Studio]
}

struct StudioDetail: Codable {
    var studio: Studio
    var catalog: [MediaItem]
    var people: [Person]
}

// ── search ───────────────────────────────────────────────────────────────────

struct SearchIntent: Codable, Hashable {
    var mood: [String] = []
    var genre: [String] = []
    var tone: [String] = []
    var exclude: [String] = []
    var kind: [MediaKind] = []
    var runtimeMax: Int? = nil

    var isEmpty: Bool {
        mood.isEmpty && genre.isEmpty && tone.isEmpty && exclude.isEmpty && runtimeMax == nil
    }
}

enum SearchEntity: String, Codable { case movie, series, person, studio }

struct SearchHit: Identifiable, Codable, Hashable {
    var id: String
    var entity: SearchEntity
    var refID: String            // title id, person id or studio id
    var name: String
    var artwork: String
    var meta: String             // "2019 · 1 h 52 m · Drama"
    var why: [String] = []       // the reasons this matched
    var matched: Int = 0
    var of: Int = 0
    var score: Double = 0
    var chips: [String] = []     // "2 seasons"
}

struct SearchResponse: Codable {
    var intent: SearchIntent
    var hits: [SearchHit]
    var tookMilliseconds: Int
    var interpretedBy: String      // "server" · "on-device"
}

struct ServerConfig: Codable {
    var name: String
    var version: String
    var etag: String
    var catalogCount: Int
    var capabilities: [String]
}

/// A score with a stable identity, so SwiftUI can diff it without tuple key paths.
struct ScorePair: Identifiable, Hashable {
    var id: String
    var value: Double
}

extension MediaItem {
    var sortedScores: [ScorePair] {
        scores.sorted { $0.value > $1.value }.map { ScorePair(id: $0.key, value: $0.value) }
    }
}

struct CacheStats: Codable, Hashable {
    var backdropsGB: Double
    var postersGB: Double
    var metadataGB: Double
    var subtitlesGB: Double
    var totalGB: Double { backdropsGB + postersGB + metadataGB + subtitlesGB }
    static let zero = CacheStats(backdropsGB: 0, postersGB: 0, metadataGB: 0, subtitlesGB: 0)
    static let demo = CacheStats(backdropsGB: 1.4, postersGB: 1.2, metadataGB: 0.7, subtitlesGB: 0.4)
}
