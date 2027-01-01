import TVServices
import Foundation

// ─────────────────────────────────────────────────────────────────────────────
//  Top Shelf.
//
//  The extension reads the content the app wrote into the shared container and
//  turns it into the carousel you see above every other app on the home screen.
//  Without an App Group entitlement (personal Apple Developer teams cannot use
//  them) it falls back to the sample bundled inside the extension, so the shelf
//  still renders — it just does not follow your history.
//
//  Enabling the live shelf is one line in project.yml:
//      CODE_SIGN_ENTITLEMENTS: InfiniteTopShelf/InfiniteTopShelf.entitlements
//  plus an App Group called group.com.infinite.tv on both targets.
// ─────────────────────────────────────────────────────────────────────────────

struct ShelfItem: Codable {
    var id: String
    var title: String
    var subtitle: String
    var imageURL: String
    var deepLink: String
}

struct ShelfContent: Codable {
    var mode: String
    var rotationSeconds: Int
    var items: [ShelfItem]
}

final class TopShelfProvider: TVTopShelfContentProvider {

    override func topShelfContent(completionHandler: @escaping (TVTopShelfContent?) -> Void) {
        let content = loadContent()
        guard !content.items.isEmpty else {
            completionHandler(nil)
            return
        }

        let collection = TVTopShelfItemCollection(items: content.items.compactMap { makeItem($0) })
        collection.title = "Continue watching"

        let sectioned = TVTopShelfSectionedContent(sections: [collection])
        completionHandler(sectioned)
    }

    private func makeItem(_ entry: ShelfItem) -> TVTopShelfItem? {
        let item = TVTopShelfItem()
        item.identifier = entry.id
        item.title = entry.title
        if let image = artwork(for: entry) {
            item.setImage(image, for: .screenScale1x)
            item.setImage(image, for: .screenScale2x)
        }
        if let url = URL(string: entry.deepLink) {
            item.displayAction = TVTopShelfAction(url: url)
            item.playAction = TVTopShelfAction(url: url)
        }
        return item
    }

    private func artwork(for entry: ShelfItem) -> UIImage? {
        // a file URL in the shared container wins; otherwise the bundled sample
        if let url = URL(string: entry.imageURL), url.isFileURL,
           let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
            return image
        }
        for index in 1...3 {
            if let path = Bundle(for: TopShelfProvider.self)
                .path(forResource: "shelf-\(index)", ofType: "jpg"),
               let image = UIImage(contentsOfFile: path) {
                return image
            }
        }
        return nil
    }

    private func loadContent() -> ShelfContent {
        // 1 · shared container (live)
        if let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.com.infinite.tv") {
            let url = container.appendingPathComponent("topshelf.json")
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(ShelfContent.self, from: data) {
                return decoded
            }
        }
        // 2 · bundled sample
        if let path = Bundle(for: TopShelfProvider.self).path(forResource: "Content", ofType: "json"),
           let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
           let decoded = try? JSONDecoder().decode(ShelfContent.self, from: data) {
            return decoded
        }
        return ShelfContent(mode: "Carousel", rotationSeconds: 8, items: [])
    }
}
