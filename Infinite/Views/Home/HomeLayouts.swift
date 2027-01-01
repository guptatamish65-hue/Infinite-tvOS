import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Five home screens. Not colour swaps: the hero behaviour, the shape of the
//  rails and the type scale travel together, and they animate between each other
//  in 520 ms. Cinema is the default for every new profile.
// ─────────────────────────────────────────────────────────────────────────────

// 1 · CINEMA — full-bleed rotating hero, floating glass rails
struct CinemaHome: View {
    @ObservedObject var vm: HomeViewModel
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 34) {
                if let hero = vm.hero {
                    HeroView(item: hero,
                             dotCount: vm.featured.count,
                             dotIndex: vm.featuredIndex,
                             onPlay: { router.play(titleID: hero.id, episodeID: hero.resumeEpisodeID) },
                             onOpen: { router.open(.details(hero.id)) })
                        .frame(height: 720)
                        .padding(.top, -120)
                        .animation(.easeInOut(duration: 0.56), value: hero.id)
                }

                ForEach(vm.rows.filter { $0.id != "featured" }) { row in
                    RailView(title: row.title, subtitle: row.subtitle) {
                        RailContent(row: row, vm: vm)
                    }
                }
            }
            .padding(.bottom, 90)
        }
    }
}

// 2 · GALLERY — no hero, a poster wall with a side index
struct GalleryHome: View {
    @ObservedObject var vm: HomeViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    private var wall: [MediaItem] {
        (vm.row("featured")?.itemIDs ?? []).compactMap { vm.item($0) }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 48) {
            VStack(alignment: .leading, spacing: 18) {
                InfiniteMark(treatment: .lemniscate).frame(width: 60, height: 30).opacity(0.6)
                Text("Your library")
                    .font(.system(size: 42, weight: .bold))
                Text("\(DemoLibrary.shared.items.count) titles · \(DemoLibrary.shared.seasons.count) series")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
                Spacer()
            }
            .padding(.leading, Metrics.sidePad)
            .padding(.top, 150)
            .frame(width: 320, alignment: .leading)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(230), spacing: 30), count: 6),
                          spacing: 34) {
                    ForEach(wall) { item in
                        PosterCard(item: item, width: 230,
                                   showScore: settings.bool("cardRatings")) {
                            router.open(.details(item.id))
                        }
                    }
                }
                .padding(.top, 150)
                .padding(.trailing, Metrics.sidePad)
                .padding(.bottom, 90)
            }
        }
    }
}

// 3 · ZINE — split screen: a still on the left, an editorial index on the right
struct ZineHome: View {
    @ObservedObject var vm: HomeViewModel
    @EnvironmentObject private var router: Router

    var body: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                if let hero = vm.hero {
                    ArtworkView(source: hero.backdrop, seed: hero.id, titleID: hero.id)
                        .id(hero.id)
                    LinearGradient(colors: [.clear, Brand.obsidian.opacity(0.9)],
                                   startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 14) {
                        Text(hero.genres.joined(separator: " · ").uppercased())
                            .font(.system(size: 13, weight: .heavy)).tracking(3)
                            .foregroundStyle(.white.opacity(0.6))
                        Text(hero.name)
                            .font(.custom("Georgia-Bold", size: 76))
                            .foregroundStyle(.white)
                    }
                    .padding(64)
                }
            }
            .frame(width: 1104)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("THE INDEX")
                        .font(.system(size: 13, weight: .heavy)).tracking(3.4)
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 26)

                    ForEach(DemoLibrary.shared.items.indices, id: \.self) { i in
                        let item = DemoLibrary.shared.items[i]
                        Button { router.open(.details(item.id)) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 18) {
                                Text(String(format: "%02d", i + 1))
                                    .font(.custom("Georgia", size: 17))
                                    .foregroundStyle(.white.opacity(0.35))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.name)
                                        .font(.custom("Georgia", size: 30))
                                    Text("\(item.year) · \(item.genres.joined(separator: ", "))")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.42))
                                }
                                Spacer()
                            }
                            .padding(.vertical, 18)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(IndexRowStyle())
                    }
                }
                .padding(.horizontal, 60)
                .padding(.top, 160)
                .padding(.bottom, 90)
            }
        }
    }
}

struct IndexRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .padding(.horizontal, focused ? 16 : 0)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(focused ? Color.white.opacity(0.10) : .clear)
                )
                .animation(.easeOut(duration: 0.15), value: focused)
        }
    }
}

// 4 · QUIET — typographic, monochrome, wide stills only
struct QuietHome: View {
    @ObservedObject var vm: HomeViewModel
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 54) {
                VStack(alignment: .leading, spacing: 10) {
                    InfiniteMark(treatment: .open).frame(width: 58, height: 29).opacity(0.45)
                    Text("Tonight")
                        .font(.system(size: 84, weight: .light))
                        .tracking(-2)
                    Text("Eight titles. No noise.")
                        .font(.system(size: 21, weight: .regular))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.top, 160)
                .padding(.horizontal, Metrics.sidePad)

                ForEach(Array(DemoLibrary.shared.items.prefix(5))) { item in
                    Button { router.open(.details(item.id)) } label: {
                        HStack(spacing: 40) {
                            ArtworkView(source: item.backdrop, seed: item.id, titleID: item.id)
                                .frame(width: 520, height: 292)
                                .grayscale(1).opacity(0.9)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            VStack(alignment: .leading, spacing: 12) {
                                Text(item.name)
                                    .font(.system(size: 40, weight: .light))
                                Text(item.synopsis)
                                    .font(.system(size: 18))
                                    .foregroundStyle(.white.opacity(0.45))
                                    .lineLimit(2)
                                    .frame(maxWidth: 620, alignment: .leading)
                            }
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(IndexRowStyle())
                    .padding(.horizontal, Metrics.sidePad)
                }
            }
            .padding(.bottom, 100)
        }
    }
}

// 5 · BENTO — modular tiles: one hero module, continue, then three rows
struct BentoHome: View {
    @ObservedObject var vm: HomeViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        GeometryReader { geo in
            let pad: CGFloat = 64
            let gap: CGFloat = 26
            let w = geo.size.width - pad * 2
            let heroW = (w - gap) * 0.62

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: gap) {
                    HStack(spacing: gap) {
                        if let hero = vm.hero {
                            Button { router.open(.details(hero.id)) } label: {
                                ZStack(alignment: .bottomLeading) {
                                    ArtworkView(source: hero.backdrop, seed: hero.id, titleID: hero.id)
                                    LinearGradient(colors: [.clear, .black.opacity(0.82)],
                                                   startPoint: .center, endPoint: .bottom)
                                    VStack(alignment: .leading, spacing: 10) {
                                        Text(hero.name).font(.system(size: 44, weight: .bold))
                                        Text(hero.scoreLine)
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.white.opacity(0.6))
                                    }
                                    .padding(28)
                                }
                                .frame(width: heroW, height: 386)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                            .buttonStyle(CardButtonStyle(corner: 20, scale: 1.02))
                        }

                        VStack(spacing: gap) {
                            ForEach(Array(((vm.row("new")?.itemIDs) ?? []).prefix(2)), id: \.self) { id in
                                if let item = vm.item(id) {
                                    Button { router.open(.details(item.id)) } label: {
                                        ZStack(alignment: .bottomLeading) {
                                            ArtworkView(source: item.backdrop, seed: item.id, titleID: item.id)
                                            LinearGradient(colors: [.clear, .black.opacity(0.8)],
                                                           startPoint: .center, endPoint: .bottom)
                                            Text(item.name)
                                                .font(.system(size: 22, weight: .semibold))
                                                .padding(20)
                                        }
                                        .frame(height: 180)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    }
                                    .buttonStyle(CardButtonStyle(corner: 16, scale: 1.03))
                                }
                            }
                        }
                        .frame(width: w - heroW - gap)
                    }

                    ForEach(vm.rows.filter { ["continue", "featured", "ranked"].contains($0.id) }) { row in
                        RailView(title: row.title, subtitle: row.subtitle) {
                            RailContent(row: row, vm: vm)
                        }
                    }
                }
                .padding(.horizontal, pad)
                .padding(.top, 150)
                .padding(.bottom, 80)
            }
        }
    }
}
