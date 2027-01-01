import SwiftUI

struct HomeScreen: View {
    @StateObject private var vm = HomeViewModel()
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var cache: CacheManager

    var body: some View {
        ZStack {
            if let hero = vm.hero {
                AmbientBackground(colours: [Brand.tint(for: hero.id),
                                            Brand.tint(for: hero.genres.first ?? hero.id)],
                                  seed: hero.id)
            } else {
                AmbientBackground(colours: [], seed: "infinite")
            }

            if vm.loaded {
                switch settings.heroPreset {
                case "2 · Gallery": GalleryHome(vm: vm)
                case "3 · Zine":    ZineHome(vm: vm)
                case "4 · Quiet":   QuietHome(vm: vm)
                case "5 · Bento":   BentoHome(vm: vm)
                default:            CinemaHome(vm: vm)
                }
            } else {
                HomeSkeleton()
            }
        }
        .task {
            if !vm.loaded { await vm.load() }
            cache.protectedTitleID = vm.hero?.id
        }
        .onChange(of: settings.values.count) { _, _ in
            vm.startRotation()
        }
    }
}

struct HomeSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            InfiniteMark(treatment: .thread).frame(width: 80, height: 40).opacity(0.25)
            Text("Reading your library…")
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

// ── shared rail builder ─────────────────────────────────────────────────────

struct RailContent: View {
    var row: HomeRow
    var vm: HomeViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        let width = Theme.current.posterWidth
        ForEach(row.itemIDs.indices, id: \.self) { index in
            let id = row.itemIDs[index]
            if let item = vm.item(id) {
                if row.style == .continueWatching {
                    ContinueCard(item: item,
                                 episode: resumeEpisode(for: item),
                                 width: width * 1.7) {
                        router.open(.details(item.id))
                    }
                } else if row.style == .ranked {
                    RankedCard(rank: index + 1, item: item, width: width * 0.86) {
                        router.open(.details(item.id))
                    }
                } else {
                    PosterCard(item: item, width: width,
                               showScore: settings.bool("cardRatings")) {
                        router.open(.details(item.id))
                    }
                }
            }
        }
    }

    private func resumeEpisode(for item: MediaItem) -> Episode? {
        guard let detail = DemoLibrary.shared.detail(for: item.id),
              let epID = item.resumeEpisodeID else { return nil }
        return detail.allEpisodes.first { $0.id == epID }
    }
}
