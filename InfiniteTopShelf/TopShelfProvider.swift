import TVServices
import Foundation

// -----------------------------------------------------------------------------
// Top Shelf provider for Infinite.
//
// API notes (these are what the first CI build tripped on):
//  - TVTopShelfContentProvider is a class; its entry point is
//    loadTopShelfContent(completionHandler:). There is no
//    topShelfContent(completionHandler:), hence "method does not override".
//  - Items take an image URL, not a UIImage: TVServices fetches the image, so
//    this file must not import UIKit.
//  - TVTopShelfItem has no usable init() and identifier is read-only:
//    use TVTopShelfSectionedItem(identifier:).
//  - Sectioned content only accepts
//    TVTopShelfItemCollection<TVTopShelfSectionedItem>.
// -----------------------------------------------------------------------------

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

    override func loadTopShelfContent(completionHandler: @escaping (TVTopShelfContent?) -> Void) {
        let content = loadContent()

        let items: [TVTopShelfSectionedItem] = content.items.compactMap { makeItem($0) }
        guard !items.isEmpty else {
            completionHandler(nil)
            return
        }

        let row = TVTopShelfItemCollection(items: items)
        row.title = "Continue watching"

        completionHandler(TVTopShelfSectionedContent(sections: [row]))
    }

    private func makeItem(_ entry: ShelfItem) -> TVTopShelfSectionedItem? {
        let item = TVTopShelfSectionedItem(identifier: entry.id)
        item.title = entry.title

        // Our bundled stills are 1600x900; use .poster for 2:3 artwork.
        item.imageShape = .hdtv
        if let url = artworkURL(for: entry) {
            // imageURL is a getter (imageURL(for:)); the setter is setImageURL.
            item.setImageURL(url, for: .screenScale2x)
        }
        if let url = URL(string: entry.deepLink) {
            item.displayAction = TVTopShelfAction(url: url)
            item.playAction = TVTopShelfAction(url: url)
        }
        return item
    }

    // TVServices wants a URL it can fetch itself. A file URL inside the shared
    // container is fine, and so is the sample bundled with the extension.
    private func artworkURL(for entry: ShelfItem) -> URL? {
        if let url = URL(string: entry.imageURL), url.isFileURL,
           FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        for index in 1...3 {
            if let path = Bundle(for: TopShelfProvider.self)
                .path(forResource: "shelf-\(index)", ofType: "jpg") {
                return URL(fileURLWithPath: path)
            }
        }
        return nil
    }

    private func loadContent() -> ShelfContent {
        // 1 - shared container (live)
        if let container = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.com.infinite.tv") {
            let url = container.appendingPathComponent("topshelf.json")
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(ShelfContent.self, from: data) {
                return decoded
            }
        }
        // 2 - bundled sample
        if let path = Bundle(for: TopShelfProvider.self).path(forResource: "Content", ofType: "json"),
           let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
           let decoded = try? JSONDecoder().decode(ShelfContent.self, from: data) {
            return decoded
        }
        return ShelfContent(mode: "Carousel", rotationSeconds: 8, items: [])
    }
}
