import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  The main app writes the Top Shelf content; the extension reads it.
//  With an App Group entitlement this is live. Without one (personal team) the
//  extension falls back to the sample bundled inside itself, and the static
//  Top Shelf artwork still looks right on the home screen.
// ─────────────────────────────────────────────────────────────────────────────

struct ShelfItem: Codable, Identifiable {
    var id: String
    var title: String
    var subtitle: String
    var imageURL: String
    var deepLink: String
}

struct ShelfContent: Codable {
    var mode: String          // "Carousel" | "Continue watching" | "Poster tiles"
    var rotationSeconds: Int
    var items: [ShelfItem]
}

enum TopShelfWriter {
    static func write(preset: String, rotation: Int) {
        let items = DemoLibrary.shared.shelfItems
        let content = ShelfContent(mode: preset, rotationSeconds: rotation, items: items)
        guard let data = try? JSONEncoder().encode(content) else { return }
        guard let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: Config.appGroup) else { return }
        let url = container.appendingPathComponent(Config.shelfFile)
        try? data.write(to: url, options: .atomic)
    }
}
