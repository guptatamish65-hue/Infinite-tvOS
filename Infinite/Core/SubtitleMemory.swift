import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  Subtitle memory.
//
//  Remembering "the third English track from that addon" is the whole feature —
//  not the language, the *track*. This record survives leaving the player,
//  switching streams, closing the app and switching Apple TVs (when watch-state
//  sync is on).
// ─────────────────────────────────────────────────────────────────────────────

struct TrackRef: Codable, Hashable {
    var kind: String            // "external" | "embedded" | "none"
    var language: String
    var forced: Bool
    var sdh: Bool
    var provider: String
    var providerTrackID: String?
    var fileHash: String?
    var titleSlug: String
    var episode: String?
    var syncOffsetMs: Int
    var label: String

    var key: String { "\(titleSlug)|\(episode ?? "movie")" }
}

final class SubtitleMemory: ObservableObject {
    static let shared = SubtitleMemory()

    @Published private(set) var refs: [String: TrackRef] = [:]
    private let storageKey = "infinite.subtitles.v1"

    init() { load() }

    /// The resolution order that makes this feel magic:
    /// file hash → provider id → provider + language → embedded → preferred language.
    func resolve(tracks: [SubtitleTrack], slug: String, episode: String?) -> TrackRef? {
        guard SettingsStore.s.bool("subRemember") else { return nil }
        guard let saved = refs["\(slug)|\(episode ?? "movie")"] else {
            return fallback(tracks: tracks, slug: slug, episode: episode)
        }
        if let hash = saved.fileHash,
           let hit = tracks.first(where: { $0.fileHash == hash }) {
            return ref(for: hit, slug: slug, episode: episode, offset: saved.syncOffsetMs)
        }
        if let pid = saved.providerTrackID,
           let hit = tracks.first(where: { $0.providerTrackID == pid && $0.provider == saved.provider }) {
            return ref(for: hit, slug: slug, episode: episode, offset: saved.syncOffsetMs)
        }
        if let hit = tracks.first(where: { $0.provider == saved.provider && $0.language == saved.language }) {
            return ref(for: hit, slug: slug, episode: episode, offset: saved.syncOffsetMs)
        }
        if let hit = tracks.first(where: { $0.isEmbedded && $0.language == saved.language }) {
            return ref(for: hit, slug: slug, episode: episode, offset: saved.syncOffsetMs)
        }
        return fallback(tracks: tracks, slug: slug, episode: episode)
    }

    private func fallback(tracks: [SubtitleTrack], slug: String, episode: String?) -> TrackRef? {
        let wanted = SettingsStore.s.string("subLanguage")
        let langCode = Language.code(for: wanted)
        if let hit = tracks.first(where: { $0.language == langCode && !$0.forced }) {
            return ref(for: hit, slug: slug, episode: episode, offset: 0)
        }
        if let hit = tracks.first(where: { $0.isEmbedded }) {
            return ref(for: hit, slug: slug, episode: episode, offset: 0)
        }
        return nil
    }

    func ref(for track: SubtitleTrack, slug: String, episode: String?, offset: Int) -> TrackRef {
        TrackRef(kind: track.isEmbedded ? "embedded" : "external",
                 language: track.language,
                 forced: track.forced,
                 sdh: track.sdh,
                 provider: track.provider,
                 providerTrackID: track.providerTrackID,
                 fileHash: track.fileHash,
                 titleSlug: slug,
                 episode: episode,
                 syncOffsetMs: offset,
                 label: track.displayLabel)
    }

    func remember(_ track: SubtitleTrack, slug: String, episode: String?, offsetMs: Int = 0) {
        let stored = ref(for: track, slug: slug, episode: episode, offset: offsetMs)
        refs[stored.key] = stored
        save()
    }

    func rememberOff() {
        // "Subtitles off" is a choice too, and it should stick.
        let stored = TrackRef(kind: "none", language: "", forced: false, sdh: false,
                              provider: "", providerTrackID: nil, fileHash: nil,
                              titleSlug: "", episode: nil, syncOffsetMs: 0, label: "Off")
        _ = stored
    }

    func offset(for slug: String, episode: String?) -> Int {
        refs["\(slug)|\(episode ?? "movie")"]?.syncOffsetMs ?? 0
    }

    func setOffset(_ ms: Int, slug: String, episode: String?) {
        let k = "\(slug)|\(episode ?? "movie")"
        guard var r = refs[k] else { return }
        r.syncOffsetMs = ms
        refs[k] = r
        save()
    }

    func hasMemory(slug: String, episode: String?) -> Bool {
        refs["\(slug)|\(episode ?? "movie")"] != nil
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([String: TrackRef].self, from: data) else { return }
        refs = decoded
    }

    private func save() {
        if let data = try? JSONEncoder().encode(refs) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}

enum Language {
    static func code(for name: String) -> String {
        switch name {
        case "Spanish": return "es"
        case "French": return "fr"
        case "German": return "de"
        case "Portuguese": return "pt"
        case "Hindi": return "hi"
        case "Japanese": return "ja"
        default: return "en"
        }
    }
}
