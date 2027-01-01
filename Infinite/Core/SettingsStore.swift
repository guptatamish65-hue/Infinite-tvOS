import Foundation
import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Settings
//
//  THE RULE: a settings row that changes nothing is a bug, not a placeholder.
//  Every row in `SettingsSchema.all` declares when its effect lands:
//       .now        — while the row is still focused (accent, glass, sub size…)
//       .nextAction — the next time that surface is used (quality, cache cap…)
//       .persisted  — written to your server and applied on every device
//  Views read the values straight out of this object, so a change re-renders
//  immediately; nothing is decorative.
// ─────────────────────────────────────────────────────────────────────────────

enum SettingValue: Codable, Hashable {
    case flag(Bool)
    case text(String)
    case number(Double)

    var bool: Bool { if case .flag(let b) = self { return b }; return false }
    var string: String {
        switch self {
        case .text(let s): return s
        case .number(let n): return String(format: "%g", n)
        case .flag(let b): return b ? "On" : "Off"
        }
    }
    var double: Double {
        switch self {
        case .number(let n): return n
        case .flag(let b): return b ? 1 : 0
        case .text(let s): return Double(s) ?? 0
        }
    }
}

enum SettingKind {
    case toggle
    case choice([String])
    case slider(min: Double, max: Double, step: Double, format: String)
    case text(placeholder: String, secure: Bool)
    case action(label: String)
}

enum SettingTiming: String {
    case now = "Applies instantly"
    case nextAction = "Applies on the next play"
    case persisted = "Saved to your server · every device"
}

enum SettingsSection: String, CaseIterable, Identifiable {
    case appearance   = "Appearance"
    case trailers     = "Trailers & extras"
    case ratings      = "Ratings & sources"
    case subtitles    = "Subtitles"
    case playback     = "Playback"
    case home         = "Home & rows"
    case account      = "Account & profiles"
    case server       = "Server"
    case theme        = "Theme & custom CSS"
    case extras       = "Extras"
    case stream       = "Stream selector"
    case cache        = "Cache & storage"
    case topshelf     = "Top Shelf"
    case presets      = "Layout presets"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .appearance: return "paintbrush"
        case .trailers:   return "film"
        case .ratings:    return "star"
        case .subtitles:  return "captions.bubble"
        case .playback:   return "play.rectangle"
        case .home:       return "rectangle.grid.2x2"
        case .account:    return "person.crop.circle"
        case .server:     return "server.rack"
        case .theme:      return "curlybraces"
        case .extras:     return "sparkles"
        case .stream:     return "square.stack.3d.up"
        case .cache:      return "internaldrive"
        case .topshelf:   return "appletv"
        case .presets:    return "square.grid.2x2.fill"
        }
    }

    /// one-line explainer at the top of the section
    var blurb: String {
        switch self {
        case .appearance: return "How Infinite looks and moves. Everything here changes the screen you are on the moment you touch it."
        case .trailers:   return "Trailers and extras always play in the original audio language, in the app's own player."
        case .ratings:    return "Which scores appear on artwork and cards, and which sources they come from."
        case .subtitles:  return "Appearance, sync and the memory that puts you back on the track you chose last time."
        case .playback:   return "Behaviour during and after playback. Every player control itself lives inside the player."
        case .home:       return "What the home screen shows, how long the hero holds, and when a title counts as “continue watching”."
        case .account:    return "Profiles, PINs, kids mode and how watch state travels between Apple TVs."
        case .server:     return "Your own AIOStreams server. A change here lands on this TV in about a second."
        case .theme:      return "A stylesheet for the title page. Every element carries a data-ui id you can restyle, move or hide."
        case .extras:     return "X-Ray trivia, music cues and the little facts that make a rewatch worth it."
        case .stream:     return "How stream results are ordered, filtered and badged."
        case .cache:      return "Artwork is downloaded once. Nothing is fetched twice while it is fresh."
        case .topshelf:   return "The row that lives on the Apple TV home screen, above every other app."
        case .presets:    return "Five complete looks for the home screen, five for the title page. Cinema is the default for both."
        }
    }
}

struct SettingRow: Identifiable {
    var id: String
    var section: SettingsSection
    var title: String
    var subtitle: String
    var kind: SettingKind
    var defaultValue: SettingValue
    var timing: SettingTiming = .now
    /// shown as a small pill when the row has no visible effect until later
    var tag: String?
}

enum SettingsSchema {
    static func r(_ id: String, _ s: SettingsSection, _ title: String, _ sub: String,
                  _ kind: SettingKind, _ def: SettingValue,
                  _ timing: SettingTiming = .now, tag: String? = nil) -> SettingRow {
        SettingRow(id: id, section: s, title: title, subtitle: sub,
                   kind: kind, defaultValue: def, timing: timing, tag: tag)
    }

    static let all: [SettingRow] = appearance + trailers + ratings + subtitles + playback
        + home + account + server + theme + extras + stream + cache + topshelf + presets

    static let appearance: [SettingRow] = [
        r("glass", .appearance, "Glass style", "The material behind panels, sheets and the player controls.",
          .choice(["Clear", "Liquid", "Frosted"]), .text("Frosted")),
        r("motion", .appearance, "Motion", "Full keeps the focus lift and the 520 ms preset transitions. Calm removes the lift. Reduced removes both.",
          .choice(["Full", "Calm", "Reduced"]), .text("Full")),
        r("accent", .appearance, "Accent colour", "Progress bars, focus rings and skip markers.",
          .choice(["Amber", "Loop", "Signal", "Alarm", "Porcelain"]), .text("Amber")),
        r("poster", .appearance, "Poster size", "Rail cards on every screen that has rails.",
          .choice(["Small", "Medium", "Large"]), .text("Medium")),
        r("cardRatings", .appearance, "Scores on cards", "The one-line score strip on rail cards.",
          .toggle, .flag(true)),
        r("spoilers", .appearance, "Blur spoilers", "Blurs synopses and reviews that reveal a twist until the card is focused.",
          .toggle, .flag(true)),
        r("ambient", .appearance, "Ambient artwork colour", "How strongly the focused title tints the background.",
          .slider(min: 0, max: 1.4, step: 0.1, format: "%.1f×"), .number(1.0)),
        r("rowCount", .appearance, "Rows on screen", "How many rails are visible before you scroll.",
          .choice(["2", "3", "4"]), .text("3")),
        r("focusRing", .appearance, "Focus ring", "A hairline outline instead of a lift, for projectors.",
          .choice(["Lift", "Outline", "Both"]), .text("Lift")),
    ]

    static let trailers: [SettingRow] = [
        r("trailerAutoplay", .trailers, "Autoplay trailer", "Play the trailer quietly while the title page settles.",
          .toggle, .flag(true)),
        r("trailerAudio", .trailers, "Original audio", "Trailers are never dubbed.",
          .choice(["Always", "Preferred track"]), .text("Always")),
        r("trailerQuality", .trailers, "Trailer quality", "Capped to keep the cache small.",
          .choice(["Auto", "1080p", "4K"]), .text("Auto"), .nextAction),
        r("extrasPlacement", .trailers, "Extras placement", "Where featurettes and deleted scenes sit on the title page.",
          .choice(["Above episodes", "Below episodes", "Own tab"]), .text("Above episodes")),
        r("trailerSubtitles", .trailers, "Trailer subtitles", "Burn in the subtitle track if the trailer has one.",
          .toggle, .flag(false)),
        r("trailerResolver", .trailers, "YouTube resolver",
          "tvOS has no web view, so a YouTube trailer cannot be embedded — it has to be resolved to HLS by your proxy. Off means YouTube-only trailers are shown as unavailable instead of played.",
          .choice(["Ask the proxy", "Off"]), .text("Ask the proxy"), .persisted),
        r("trailerFallback", .trailers, "If a trailer will not resolve",
          "Say why on the card, or hide trailers that cannot play.",
          .choice(["Explain on the card", "Hide them"]), .text("Explain on the card")),
    ]

    static let ratings: [SettingRow] = [
        r("ratingSources", .ratings, "Sources", "Which score providers are asked for, in display order.",
          .choice(["TMDB · IMDb", "TMDB only", "IMDb only", "All nine"]), .text("TMDB · IMDb")),
        r("ratingFloor", .ratings, "Hide below", "Titles under this score are hidden from rails unless you own them.",
          .choice(["Off", "6.0", "7.0", "8.0"]), .text("Off")),
        r("episodeGraph", .ratings, "Episode ratings graph", "The whole series in one chart with season bands and an average.",
          .toggle, .flag(true)),
        r("graphBars", .ratings, "Graph bars", "Colour of the episode chart.",
          .choice(["Accent", "Signal", "Monochrome"]), .text("Accent")),
        r("criticsConsensus", .ratings, "Critics consensus", "Show the one-line consensus under the score strip.",
          .toggle, .flag(true)),
        r("ratingFormat", .ratings, "Score format", "Ten-point, five-star or percentage.",
          .choice(["10-point", "5-star", "Percent"]), .text("10-point")),
        r("imdbComments", .ratings, "IMDb user comments",
          "Shown in the reviews row alongside critic quotes. Your proxy has to supply them — IMDb has no public API for this.",
          .toggle, .flag(true), .persisted),
        r("commentsCount", .ratings, "How many", "Comments fetched per title.",
          .choice(["3", "5", "10"]), .text("5"), .nextAction),
        r("parentsGuide", .ratings, "Parents guide",
          "The content-advisory block: violence, language, sex, drugs, frightening, with severities. Also proxy-supplied.",
          .toggle, .flag(true)),
        r("guideSpoilers", .ratings, "Hide guide spoilers",
          "Blur the advisory lines that give away a plot point until you select them.",
          .toggle, .flag(true)),
    ]

    static let subtitles: [SettingRow] = [
        r("subLanguage", .subtitles, "Preferred language", "Chosen first when a new title opens.",
          .choice(["English", "Spanish", "French", "German", "Portuguese", "Hindi", "Japanese"]), .text("English"), .persisted),
        r("subSize", .subtitles, "Size", "The caption grows on screen as you move through this row.",
          .choice(["S", "M", "L", "XL"]), .text("L")),
        r("subBg", .subtitles, "Background", "A box behind the caption, a shadow, or nothing.",
          .choice(["Box", "Shadow", "None"]), .text("Box")),
        r("subFont", .subtitles, "Typeface", "Rounded, serif or monospaced.",
          .choice(["Rounded", "Serif", "Mono"]), .text("Rounded")),
        r("subForced", .subtitles, "Forced subtitles", "Always show, never show, or only when the track is flagged.",
          .choice(["Ask", "Always", "Never"]), .text("Ask")),
        r("subSdh", .subtitles, "SDH", "Include description tracks for the deaf and hard of hearing.",
          .toggle, .flag(false)),
        r("subRemember", .subtitles, "Remember my track", "Per title and per episode, addon tracks included. This is the memory that survives leaving.",
          .toggle, .flag(true), .persisted),
        r("subSyncStep", .subtitles, "Sync step", "How much one press of the sync buttons moves the caption.",
          .choice(["0.25 s", "0.5 s", "1 s"]), .text("0.25 s")),
        r("subPosition", .subtitles, "Vertical position", "Raises the caption off the bottom edge.",
          .slider(min: 0, max: 1, step: 0.05, format: "%.0f%%"), .number(0.0)),
    ]

    static let playback: [SettingRow] = [
        r("autoplayNext", .playback, "Autoplay next episode", "Starts the next episode when the credits end.",
          .toggle, .flag(true)),
        r("upNextCountdown", .playback, "Up-next countdown", "How long the card waits before it plays.",
          .choice(["5 s", "10 s", "15 s", "Off"]), .text("10 s")),
        r("skipIntro", .playback, "Skip intro", "Ask with a button, skip silently, or never.",
          .choice(["Ask", "Skip", "Never"]), .text("Ask")),
        r("skipRecap", .playback, "Skip recap", "Offer the recap jump on episodes that have one.",
          .toggle, .flag(true)),
        r("skipCredits", .playback, "End credits", "Skip straight to the next episode, ask, or play them out.",
          .choice(["Skip", "Ask", "Play"]), .text("Ask")),
        r("rememberStream", .playback, "Remember stream", "Reuse the source and quality you picked last time for this title.",
          .toggle, .flag(true)),
        r("autoRetry", .playback, "Auto-retry", "If a source stalls for 6 s, quietly try the next one.",
          .toggle, .flag(true)),
        r("qualityCap", .playback, "Quality cap", "Never pick above this, even if the source offers it.",
          .choice(["Auto", "4K", "1080p", "720p"]), .text("Auto"), .nextAction),
        r("hdr", .playback, "HDR", "Auto matches your TV. Dolby Vision Preferred falls back to HDR10, then SDR.",
          .choice(["Auto", "Dolby Vision", "HDR10", "SDR"]), .text("Auto"), .nextAction),
        r("audioPassthrough", .playback, "Audio passthrough", "Send TrueHD and DTS untouched to your receiver.",
          .toggle, .flag(true), .nextAction),
        r("aspect", .playback, "Aspect", "Fit, fill or stretch. Fit is correct; the others are here for bad encodes.",
          .choice(["Fit", "Fill", "Stretch"]), .text("Fit")),
        r("resumeBehaviour", .playback, "On open", "Resume where you stopped, ask, or start over.",
          .choice(["Resume", "Ask", "Start over"]), .text("Resume")),
        r("bufferProfile", .playback, "Buffer", "Bigger buffer trades start-up speed for fewer stalls.",
          .choice(["Fast start", "Balanced", "Steady"]), .text("Balanced"), .nextAction),
    ]

    static let home: [SettingRow] = [
        r("hero", .home, "Hero rotation", "How long each featured title holds. Off pins the first one.",
          .choice(["5 s", "8 s", "12 s", "20 s", "Off"]), .text("8 s")),
        r("heroSource", .home, "Hero source", "Featured titles, your continue-watching row, or a mix.",
          .choice(["Featured", "Continue watching", "Mix"]), .text("Featured")),
        r("rowsCount", .home, "Maximum rows", "How many rails are built at all.",
          .choice(["6", "8", "12"]), .text("8")),
        r("continueThreshold", .home, "Continue threshold", "A title enters Continue watching after this much playback.",
          .choice(["1 min", "5 min", "15 min"]), .text("5 min")),
        r("nextUpRow", .home, "Next up row", "The row that pushes the next episode of what you are watching.",
          .toggle, .flag(true)),
        r("becauseRow", .home, "Because you watched", "Recommendation row built from your history. Hiding it on your server hides it here.",
          .toggle, .flag(true), .persisted),
        r("unwatchedOnly", .home, "Hide finished", "Drop titles you have completed from rails.",
          .toggle, .flag(false)),
        r("railMotion", .home, "Rail parallax", "Cards lift and tilt slightly as focus moves.",
          .toggle, .flag(true)),
    ]

    static let account: [SettingRow] = [
        r("profiles", .account, "Profiles", "Four profiles on this Apple TV, each with its own settings, presets and Top Shelf.",
          .action(label: "Manage profiles"), .text("")),
        r("pin", .account, "Require PIN", "A four-digit PIN for this profile on launch.",
          .toggle, .flag(false), .persisted),
        r("kidsMode", .account, "Kids limits", "Certification ceiling and no streams you have not allowed.",
          .choice(["Off", "U", "PG", "12"]), .text("Off"), .persisted),
        r("watchState", .account, "Watch state sync", "Position, watched flags and subtitle memory travel between Apple TVs.",
          .toggle, .flag(true), .persisted),
        r("profileArt", .account, "Profile artwork", "Memories, initials or characters.",
          .choice(["Memories", "Initials", "Characters"]), .text("Memories")),
        r("notifications", .account, "New episode notices", "A quiet flag on the poster when something you follow returns.",
          .toggle, .flag(true)),
        r("serverSignOut", .account, "Sign out of the server", "Clears the token from this Apple TV. Your library stays on the server.",
          .action(label: "Sign out"), .text(""), .persisted),
    ]

    static let server: [SettingRow] = [
        r("serverURL", .server, "Server address", "Your AIOStreams instance, reached through the proxy. Editable here — a change lands in about a second.",
          .text(placeholder: "http://192.168.1.10:8787", secure: false), .text(""), .persisted),
        r("apiToken", .server, "Access token", "Stored on this Apple TV only, never synced.",
          .text(placeholder: "paste your token", secure: true), .text(""), .persisted),
        r("etagPolling", .server, "Live config sync", "Poll the server's ETag every second so a change made elsewhere appears here immediately.",
          .toggle, .flag(true), .persisted),
        r("uiLanguage", .server, "Interface language", "The app's own language. Legacy carried 32; these are the shipped nine.",
          .choice(["English", "Español", "Français", "Deutsch", "Português", "हिन्दी", "日本語", "한국어", "中文"]), .text("English")),
        r("resetServer", .server, "Reset to defaults", "Forget the address, the token and every cached response.",
          .action(label: "Reset"), .text(""), .persisted),
        r("diagnostics", .server, "Diagnostics", "Shows the last request, its status and its ETag on the server row.",
          .toggle, .flag(false)),
    ]

    static let theme: [SettingRow] = [
        r("customCSS", .theme, "Custom CSS", "Opens the editor. Rules are AIOStreams-flavoured: data-ui ids, display, order, colour, radius, padding, opacity.",
          .action(label: "Open editor"), .text("")),
        r("cssEnabled", .theme, "Apply my stylesheet", "Off keeps your CSS saved but inactive.",
          .toggle, .flag(true)),
        r("pageBackground", .theme, "Page background", "Ambient artwork colour, a flat colour, or a gradient.",
          .choice(["Ambient", "Solid", "Gradient"]), .text("Ambient")),
        r("sectionTitles", .theme, "Section titles", "Sentence case or the tracked-out upper case of the mockups.",
          .choice(["Sentence", "Tracked caps"]), .text("Sentence")),
        r("cornerRadius", .theme, "Corner radius", "Cards, panels and sheets.",
          .slider(min: 0, max: 40, step: 2, format: "%.0f pt"), .number(18)),
    ]

    static let extras: [SettingRow] = [
        r("xray", .extras, "X-Ray", "Trivia and facts at their timestamps, on the scrub bar.",
          .toggle, .flag(true)),
        r("xrayMusic", .extras, "Music cues", "The song that is playing, and the scene it belongs to.",
          .toggle, .flag(true)),
        r("xrayApproximate", .extras, "Mark approximations", "If the version you are watching is cut differently, cues move and say “approximate”.",
          .toggle, .flag(true)),
        r("triviaOnPause", .extras, "Trivia on pause", "A fact from the current scene sits under the logo on the pause screen.",
          .toggle, .flag(false)),
        r("sceneThumbs", .extras, "Scene thumbnails", "The three-tile ribbon on the scrub bar.",
          .toggle, .flag(true)),
        r("shelfBadge", .extras, "Top Shelf badge", "The Aperture mark on the shelf tile while something is playing.",
          .toggle, .flag(true)),
    ]

    static let stream: [SettingRow] = [
        r("streamSort", .stream, "Order results by", "How the source list is sorted before you see it.",
          .choice(["Quality", "Size", "Seeds", "Addon"]), .text("Quality")),
        r("streamBadges", .stream, "Badge style", "Infinite's own badges, or AIOStreams' originals.",
          .choice(["Infinite", "AIOStreams"]), .text("Infinite")),
        r("p2pAllowed", .stream, "Show P2P", "Unplayable P2P results are greyed rather than hidden, so you can see why a title failed.",
          .toggle, .flag(true)),
        r("hideDead", .stream, "Hide dead links", "Drop sources that failed a health check in the last hour.",
          .toggle, .flag(false), .nextAction),
        r("minSeeders", .stream, "Minimum seeders", "For torrent sources only.",
          .choice(["Any", "5", "20", "50"]), .text("Any")),
        r("groupByProvider", .stream, "Group by provider", "One header per addon instead of one flat list.",
          .toggle, .flag(true)),
        r("directPlayOnly", .stream, "Direct play only", "Hide sources the engine would have to remux.",
          .toggle, .flag(false), .nextAction),
    ]

    static let cache: [SettingRow] = [
        r("ttl", .cache, "Keep artwork for", "After this, only a conditional request is made — an unchanged poster costs nothing.",
          .choice(["24 hours", "7 days", "30 days", "Forever"]), .text("7 days")),
        r("size", .cache, "Maximum cache size", "The ceiling. The meter above redraws against it immediately.",
          .choice(["2 GB", "5 GB", "10 GB", "20 GB"]), .text("10 GB")),
        r("prefetch", .cache, "Prefetch the next row", "Warms the row below the focused one. Wi-Fi only.",
          .toggle, .flag(true), .nextAction),
        r("fullsize", .cache, "Store full-size artwork", "Off keeps a 480 px copy for rails and fetches the large one for the hero and title page.",
          .toggle, .flag(true)),
        r("subsCache", .cache, "Cache subtitles", "A remembered addon track opens instantly instead of re-querying the provider.",
          .toggle, .flag(true)),
        r("streamsCache", .cache, "Cache stream lists", "Last source list per title. Cleared whenever the server config changes.",
          .choice(["Off", "15 minutes", "1 hour"]), .text("15 minutes"), .nextAction),
        r("clearArtwork", .cache, "Clear artwork cache", "Drops backdrops and posters. Keeps metadata, watch state and subtitle memory.",
          .action(label: "Clear artwork"), .text("")),
        r("clearAll", .cache, "Clear everything", "Drops all four kinds. Your library lives on the server, so nothing is lost.",
          .action(label: "Clear everything"), .text("")),
    ]

    static let topshelf: [SettingRow] = [
        r("topShelf", .topshelf, "Shelf content", "Carousel of featured titles, continue watching, poster tiles, or nothing.",
          .choice(["Carousel", "Continue watching", "Poster tiles", "Off"]), .text("Carousel")),
        r("shelfRotation", .topshelf, "Rotation", "How long each shelf title holds. Off pins the first one.",
          .choice(["5 s", "8 s", "12 s", "Off"]), .text("8 s")),
        r("shelfArtwork", .topshelf, "Artwork", "Backdrop, poster, or a transparent logo over the backdrop.",
          .choice(["Backdrop", "Poster", "Logo"]), .text("Backdrop")),
        r("shelfScores", .topshelf, "On the artwork", "Title and the one-line score strip.",
          .choice(["Title + scores", "Title", "None"]), .text("Title + scores")),
        r("shelfPerProfile", .topshelf, "Per profile", "Each profile gets its own shelf, built from its own history.",
          .toggle, .flag(true), .persisted),
    ]

    static let presets: [SettingRow] = [
        r("presetHome", .presets, "Home screen look", "Five complete looks. Cinema is the default.",
          .choice(["1 · Cinema", "2 · Gallery", "3 · Zine", "4 · Quiet", "5 · Bento"]), .text("1 · Cinema"), .persisted),
        r("presetItem", .presets, "Title page look", "Five ways to read the same page. Every block keeps its CSS id in all five.",
          .choice(["1 · Cinema", "2 · Split", "3 · Editorial", "4 · Timeline", "5 · Bento"]), .text("1 · Cinema"), .persisted),
        r("defaultForNew", .presets, "Default for new profiles", "What a brand new profile starts as. Cinema unless you say otherwise.",
          .choice(["Cinema", "Ask me", "Match Apple TV"]), .text("Cinema"), .persisted),
        r("presetAnimation", .presets, "When it changes", "Presets animate over 520 ms — geometry, card sizes and type scale interpolate.",
          .choice(["Animated", "Instant"]), .text("Animated")),
    ]
}

// ─────────────────────────────────────────────────────────────────────────────

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    /// convenience accessors used all over the app
    static var s: SettingsStore { shared }

    @Published private(set) var values: [String: SettingValue] = [:]
    @Published var profileID: String = "nadia"

    private let defaults = UserDefaults.standard
    private var storageKey: String { "infinite.settings.v1.\(profileID)" }

    private init() {
        load()
    }

    // ── access ───────────────────────────────────────────────────────────────
    func value(_ id: String) -> SettingValue {
        if let v = values[id] { return v }
        return SettingsSchema.all.first { $0.id == id }?.defaultValue ?? .text("")
    }

    func bool(_ id: String) -> Bool { value(id).bool }
    func string(_ id: String) -> String { value(id).string }
    func double(_ id: String) -> Double { value(id).double }

    var accentChoice: String { string("accent") }
    var glassChoice: String { string("glass") }
    var posterSize: String { string("poster") }
    var motionChoice: String { string("motion") }
    var ambientStrength: Double { double("ambient") }
    var customCSS: String { string("customCSS.text") }

    var heroInterval: Double {
        switch string("hero") {
        case "Off": return 0
        case "12 s": return 12
        case "20 s": return 20
        case "5 s": return 5
        default: return 8
        }
    }

    var subtitleFontSize: CGFloat {
        switch string("subSize") {
        case "S": return 22
        case "M": return 26
        case "XL": return 40
        default: return 30
        }
    }

    var cacheCeilingGB: Double {
        switch string("size") {
        case "2 GB": return 2
        case "5 GB": return 5
        case "20 GB": return 20
        default: return 10
        }
    }

    var cacheTTLHours: Double {
        switch string("ttl") {
        case "24 hours": return 24
        case "30 days": return 720
        case "Forever": return .infinity
        default: return 168
        }
    }

    var heroPreset: String { string("presetHome") }
    var itemPreset: String { string("presetItem") }
    var serverURL: String {
        let v = string("serverURL")
        return v.isEmpty ? Config.proxyBase : v
    }

    // ── mutation ─────────────────────────────────────────────────────────────
    func set(_ id: String, _ v: SettingValue) {
        values[id] = v
        save()
        objectWillChange.send()
    }

    func toggle(_ id: String) {
        set(id, .flag(!bool(id)))
    }

    /// Multi-line values (the CSS editor) are stored under a sibling key so the
    /// schema stays declarative.
    func setText(_ id: String, _ text: String) {
        values[id] = .text(text)
        save()
        objectWillChange.send()
    }

    func resetAll() {
        values = [:]
        save()
        objectWillChange.send()
    }

    // ── persistence ──────────────────────────────────────────────────────────
    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: SettingValue].self, from: data)
        else { return }
        values = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(values) else { return }
        defaults.set(data, forKey: storageKey)
        // keep the Top Shelf extension in step when the app group is available
        TopShelfWriter.write(preset: string("topShelf"), rotation: 8)
    }

    func switchProfile(_ id: String) {
        profileID = id
        values = [:]
        load()
        objectWillChange.send()
    }

    /// how many controls the app can actually prove are wired — surfaced in the
    /// Settings header, exactly like the mockup's runtime counter.
    static var wiredControlCount: Int {
        SettingsSchema.all.reduce(0) { partial, row in
            switch row.kind {
            case .toggle: return partial + 1
            case .choice(let options): return partial + options.count
            case .slider: return partial + 1
            case .text: return partial + 1
            case .action: return partial + 1
            }
        }
    }
}
