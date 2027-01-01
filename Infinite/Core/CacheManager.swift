import Foundation
import CryptoKit
import SwiftUI
import UIKit

// ─────────────────────────────────────────────────────────────────────────────
//  Cache & storage — so artwork never loads twice.
//
//  Four buckets (backdrops, posters, metadata, subtitles), a lifetime, a ceiling,
//  LRU eviction that never touches the row you are looking at, and conditional
//  requests on expiry so an unchanged poster costs nothing.
// ─────────────────────────────────────────────────────────────────────────────

enum CacheKind: String, Codable, CaseIterable {
    case backdrop, poster, metadata, subtitle
}

struct CacheEntry: Codable {
    var kind: CacheKind
    var bytes: Int
    var created: Date
    var lastUsed: Date
    var etag: String?
    var titleID: String?
}

final class CacheManager: ObservableObject {
    static let shared = CacheManager()

    @Published private(set) var entries: [String: CacheEntry] = [:]
    @Published private(set) var stats: CacheStats = .zero
    @Published private(set) var lastCleared: Date?
    /// the artwork of the focused title is never evicted
    @Published var protectedTitleID: String?

    private let fm = FileManager.default

    private var root: URL {
        let base = fm.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base.appendingPathComponent("Infinite", isDirectory: true)
    }
    private var indexURL: URL { root.appendingPathComponent("index.json") }

    init() {
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        loadIndex()
        recalc()
        if entries.isEmpty { seedDemoStats() }
    }

    func seedDemoStats() {
        // a fresh install has nothing cached; the Settings meter starts honest and
        // fills as you browse. This is only used by the demo screenshots.
        stats = .zero
    }

    // ── keys ─────────────────────────────────────────────────────────────────
    static func key(for url: URL) -> String {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    func fileURL(for key: String) -> URL { root.appendingPathComponent(key) }

    // ── read / write ─────────────────────────────────────────────────────────
    func cached(_ url: URL, kind: CacheKind = .poster) -> Data? {
        let key = CacheManager.key(for: url)
        guard var entry = entries[key] else { return nil }
        let ttl = SettingsStore.s.cacheTTLHours * 3600
        let age = Date().timeIntervalSince(entry.created)
        guard age < ttl else { return nil }          // expired → caller revalidates
        entry.lastUsed = Date()
        entries[key] = entry
        return try? Data(contentsOf: fileURL(for: key))
    }

    func store(_ data: Data, for url: URL, kind: CacheKind, etag: String?, titleID: String?) {
        let key = CacheManager.key(for: url)
        try? data.write(to: fileURL(for: key), options: .atomic)
        entries[key] = CacheEntry(kind: kind, bytes: data.count, created: Date(),
                                  lastUsed: Date(), etag: etag, titleID: titleID)
        recalc()
        enforceCeiling()
        saveIndex()
    }

    /// Conditional request: if nothing changed, the server answers 304 and we keep
    /// what we already have, which is the whole point of the "keep artwork for" row.
    func load(_ url: URL, kind: CacheKind = .poster, titleID: String? = nil) async -> Data? {
        let key = CacheManager.key(for: url)
        if let cached = cached(url, kind: kind) { return cached }

        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        if let tag = entries[key]?.etag { request.setValue(tag, forHTTPHeaderField: "If-None-Match") }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let http = response as? HTTPURLResponse
            if http?.statusCode == 304, let existing = try? Data(contentsOf: fileURL(for: key)) {
                if var entry = entries[key] {
                    entry.created = Date()
                    entry.lastUsed = Date()
                    entries[key] = entry
                    saveIndex()
                }
                return existing
            }
            guard http?.statusCode == 200 else { return nil }
            store(data, for: url, kind: kind,
                  etag: http?.value(forHTTPHeaderField: "ETag"), titleID: titleID)
            return data
        } catch {
            return nil
        }
    }

    // ── accounting ───────────────────────────────────────────────────────────
    func recalc() {
        var backdrop = 0, poster = 0, metadata = 0, subtitle = 0
        for (_, e) in entries {
            switch e.kind {
            case .backdrop: backdrop += e.bytes
            case .poster:   poster += e.bytes
            case .metadata: metadata += e.bytes
            case .subtitle: subtitle += e.bytes
            }
        }
        let gb = 1024.0 * 1024 * 1024
        stats = CacheStats(backdropsGB: Double(backdrop) / gb,
                           postersGB: Double(poster) / gb,
                           metadataGB: Double(metadata) / gb,
                           subtitlesGB: Double(subtitle) / gb)
    }

    func enforceCeiling() {
        let ceiling = SettingsStore.s.cacheCeilingGB
        guard stats.totalGB > ceiling else { return }
        // least-recently-used first, but never the title being looked at
        let ordered = entries
            .filter { $0.value.titleID == nil || $0.value.titleID != protectedTitleID }
            .sorted { $0.value.lastUsed < $1.value.lastUsed }
        var total = stats.totalGB
        for (key, entry) in ordered {
            guard total > ceiling else { break }
            try? fm.removeItem(at: fileURL(for: key))
            entries.removeValue(forKey: key)
            total -= Double(entry.bytes) / (1024 * 1024 * 1024)
        }
        recalc()
        saveIndex()
    }

    // ── clearing ─────────────────────────────────────────────────────────────
    func clearArtwork() {
        for (key, entry) in entries where entry.kind == .backdrop || entry.kind == .poster {
            try? fm.removeItem(at: fileURL(for: key))
            entries.removeValue(forKey: key)
        }
        recalc(); saveIndex(); lastCleared = Date()
    }

    func clearAll() {
        for (key, _) in entries { try? fm.removeItem(at: fileURL(for: key)) }
        entries.removeAll()
        recalc(); saveIndex(); lastCleared = Date()
    }

    func clear(kind: CacheKind) {
        for (key, entry) in entries where entry.kind == kind {
            try? fm.removeItem(at: fileURL(for: key))
            entries.removeValue(forKey: key)
        }
        recalc(); saveIndex(); lastCleared = Date()
    }

    // ── index ────────────────────────────────────────────────────────────────
    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([String: CacheEntry].self, from: data)
        else { return }
        entries = decoded
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}

// ── artwork ──────────────────────────────────────────────────────────────────

final class ImageStore: ObservableObject {
    static let shared = ImageStore()
    private var memory: [String: UIImage] = [:]

    func image(named name: String) -> UIImage? {
        if let hit = memory[name] { return hit }
        let path = Bundle.main.path(forResource: name, ofType: nil)
        guard let path, let img = UIImage(contentsOfFile: path) else { return nil }
        memory[name] = img
        return img
    }
}

/// Renders both bundled demo art and remote, cached art through one API.
struct ArtworkView: View {
    var source: String
    var seed: String = ""
    var contentMode: ContentMode = .fill
    var titleID: String?

    @State private var image: UIImage?
    @State private var loading = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    LinearGradient(colors: [Brand.tint(for: seed.isEmpty ? source : seed),
                                            Brand.obsidian],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    if loading {
                        ProgressView().tint(.white.opacity(0.5))
                    }
                }
            }
            .task(id: source) { await load() }
        }
    }

    private func load() async {
        if let cached = Self.bundled(source) { image = cached; return }
        guard let url = Art.remote(source) else { return }
        loading = true
        let data = await CacheManager.shared.load(url,
                                                  kind: .poster,
                                                  titleID: titleID ?? seed)
        loading = false
        if let data, let img = UIImage(data: data) { image = img }
    }

    static func bundled(_ source: String) -> UIImage? {
        guard Art.isBundled(source) else { return nil }
        let name = Art.bundledName(source)
        return ImageStore.shared.image(named: name)
    }
}
