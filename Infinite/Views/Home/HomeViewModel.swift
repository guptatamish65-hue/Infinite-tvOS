import SwiftUI
import Combine

final class HomeViewModel: ObservableObject {
    @Published var rows: [HomeRow] = []
    @Published var items: [String: MediaItem] = [:]
    @Published var featured: [MediaItem] = []
    @Published var featuredIndex = 0
    @Published var heroPaused = false
    @Published var loaded = false

    private var timer: Task<Void, Never>?

    func load() async {
        let rows = await APIClient.shared.home()
        var map: [String: MediaItem] = [:]
        for item in DemoLibrary.shared.items { map[item.id] = item }
        // titles referenced by rails come from the same source as everything else
        for id in Set(rows.flatMap(\.itemIDs)) {
            if map[id] == nil, let detail = await APIClient.shared.title(id) { map[id] = detail.item }
        }
        self.rows = rows
        self.items = map
        self.featured = rows.first(where: { $0.id == "featured" })?.itemIDs.compactMap { map[$0] } ?? []
        self.loaded = true
        startRotation()
    }

    func item(_ id: String) -> MediaItem? { items[id] }

    func row(_ id: String) -> HomeRow? { rows.first { $0.id == id } }

    func startRotation() {
        timer?.cancel()
        let interval = SettingsStore.s.heroInterval
        guard interval > 0, featured.count > 1 else { return }
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                guard let self, !self.heroPaused else { continue }
                withAnimation(.easeInOut(duration: 0.56)) {
                    self.featuredIndex = (self.featuredIndex + 1) % max(self.featured.count, 1)
                }
            }
        }
    }

    var hero: MediaItem? {
        guard !featured.isEmpty else { return nil }
        return featured[min(featuredIndex, featured.count - 1)]
    }
}
