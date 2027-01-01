import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  The title page.
//
//  Five ways to read the same page, one block set. Every block is wrapped in
//  CSSBlock so a stylesheet can hide it, move it, re-tint it or inset it — and
//  because the block order is data, `order:` genuinely reorders the page.
// ─────────────────────────────────────────────────────────────────────────────

enum DetailsBlockID: String, CaseIterable {
    case synopsis, actions, scoreStrip, trailers, episodes, episodeGraph,
         cast, reviews, versions, similar, parentsGuide
}

final class DetailsViewModel: ObservableObject {
    @Published var detail: TitleDetail?
    @Published var loading = true

    func load(_ id: String) async {
        loading = true
        detail = await APIClient.shared.title(id)
        loading = false
    }
}

struct DetailsScreen: View {
    var titleID: String

    @StateObject private var vm = DetailsViewModel()
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var css: CSSEngine
    @EnvironmentObject private var cache: CacheManager

    var body: some View {
        ZStack {
            if let detail = vm.detail {
                AmbientBackground(colours: [Brand.tint(for: detail.item.id),
                                            Brand.tint(for: detail.item.genres.first ?? "")],
                                  seed: detail.item.id)

                switch settings.itemPreset {
                case "2 · Split":     SplitDetails(detail: detail, blocks: orderedBlocks)
                case "3 · Editorial": EditorialDetails(detail: detail, blocks: orderedBlocks)
                case "4 · Timeline":  TimelineDetails(detail: detail, blocks: orderedBlocks)
                case "5 · Bento":     BentoDetails(detail: detail, blocks: orderedBlocks)
                default:              CinemaDetails(detail: detail, blocks: orderedBlocks)
                }
            } else {
                ProgressView().tint(.white.opacity(0.6))
            }
        }
        .task(id: titleID) {
            await vm.load(titleID)
            cache.protectedTitleID = titleID
        }
    }

    /// the preset's order, then whatever the stylesheet says
    private var orderedBlocks: [DetailsBlockID] {
        let base: [DetailsBlockID]
        switch settings.itemPreset {
        case "2 · Split":     base = [.scoreStrip, .synopsis, .versions, .cast, .reviews, .parentsGuide, .trailers, .episodes, .episodeGraph, .similar]
        case "3 · Editorial": base = [.synopsis, .scoreStrip, .reviews, .parentsGuide, .cast, .episodes, .episodeGraph, .trailers, .versions, .similar]
        case "4 · Timeline":  base = [.episodes, .episodeGraph, .versions, .cast, .trailers, .parentsGuide, .synopsis, .reviews, .scoreStrip, .similar]
        case "5 · Bento":     base = [.scoreStrip, .versions, .episodes, .cast, .trailers, .episodeGraph, .reviews, .parentsGuide, .synopsis, .similar]
        default:              base = [.actions, .scoreStrip, .synopsis, .versions, .episodes, .episodeGraph, .trailers, .cast, .reviews, .parentsGuide, .similar]
        }
        return base.sorted { lhs, rhs in
            let l = css.style(for: lhs.rawValue).order ?? 100 + (base.firstIndex(of: lhs) ?? 0)
            let r = css.style(for: rhs.rawValue).order ?? 100 + (base.firstIndex(of: rhs) ?? 0)
            return l < r
        }
    }
}

// ── shared header pieces ────────────────────────────────────────────────────

struct TitleActions: View {
    var detail: TitleDetail
    var centred: Bool = false
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        HStack(spacing: 16) {
            PrimaryButton(title: resumeLabel, symbol: "play.fill") {
                router.play(titleID: detail.item.id,
                            episodeID: resumeEpisode?.id ?? detail.allEpisodes.first?.id,
                            startAt: resumeEpisode?.progress.map { $0 * 52 * 60 } ?? 0)
            }
            SecondaryButton(title: "Trailer", symbol: "film") {
                if let trailer = detail.trailers.first(where: { $0.isPlayable }) ?? detail.trailers.first {
                    router.playTrailer(titleID: detail.item.id, trailer: trailer)
                } else {
                    router.say("No trailer for this title yet")
                }
            }
            if let pid = detail.item.studioID, detail.item.castIDs.isEmpty == false {
                SecondaryButton(title: "Studio", symbol: "building.2") {
                    router.open(.studio(pid))
                }
            }
        }
    }

    private var resumeEpisode: Episode? {
        guard let id = detail.item.resumeEpisodeID else { return nil }
        return detail.allEpisodes.first { $0.id == id }
    }

    private var resumeLabel: String {
        guard detail.item.kind == .series else { return "Play" }
        return resumeEpisode.map { "Resume \($0.code)" } ?? "Play S1 E1"
    }
}

struct TitleMetaLine: View {
    var detail: TitleDetail
    var body: some View {
        HStack(spacing: 12) {
            Text("\(detail.item.year)")
            if let cert = detail.item.certification { Text(cert).padding(.horizontal, 6)
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(.white.opacity(0.3))) }
            if let run = detail.item.runtimeMinutes { Text(SearchEngine.runtime(run)) }
            if let seasons = detail.item.seasonCount { Text("\(seasons) seasons") }
            Text(detail.item.genres.joined(separator: " · "))
        }
        .font(.system(size: 17, weight: .medium))
        .foregroundStyle(.white.opacity(0.55))
    }
}

// the block renderer used by every preset
struct BlockRenderer: View {
    var id: DetailsBlockID
    var detail: TitleDetail
    var onTrailer: (TrailerSource) -> Void
    @EnvironmentObject private var router: Router

    var body: some View {
        switch id {
        case .actions:
            TitleActions(detail: detail)
        case .synopsis:
            CSSBlock(id: "synopsis", classes: ["synopsis"]) {
                Text(detail.item.synopsis)
                    .font(.system(size: 22))
                    .lineSpacing(6)
                    .foregroundStyle(.white.opacity(0.76))
                    .frame(maxWidth: 980, alignment: .leading)
            }
        case .scoreStrip:
            ScoreStrip(item: detail.item)
        case .trailers:
            if !detail.trailers.isEmpty {
                TrailersBlock(trailers: detail.trailers, item: detail.item) { trailer in
                    onTrailer(trailer)
                }
            }
        case .episodes:
            if detail.item.kind == .series {
                EpisodesBlock(detail: detail) { episode in
                    router.play(titleID: detail.item.id, episodeID: episode.id)
                }
            }
        case .episodeGraph:
            if detail.item.kind == .series, !detail.episodeRatings.isEmpty {
                EpisodeGraph(ratings: detail.episodeRatings,
                             average: detail.averageEpisodeRating)
            }
        case .cast:
            CastBlock(cast: detail.cast, crew: detail.crew)
        case .reviews:
            if !detail.reviews.isEmpty { ReviewsBlock(reviews: detail.reviews) }
        case .parentsGuide:
            if let guide = detail.parentsGuide, !guide.items.isEmpty,
               SettingsStore.s.bool("parentsGuide") {
                ParentsGuideBlock(guide: guide)
            }
        case .versions:
            VersionsBlock(versions: detail.versions, item: detail.item)
        case .similar:
            SimilarBlock(ids: detail.similarIDs)
        }
    }
}

// ── 1 · CINEMA — backdrop hero, centred title, blocks in one calm column ────

struct CinemaDetails: View {
    var detail: TitleDetail
    var blocks: [DetailsBlockID]
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 34) {
                ZStack(alignment: .bottom) {
                    ArtworkView(source: detail.item.backdrop, seed: detail.item.id, titleID: detail.item.id)
                        .frame(height: 620)
                        .overlay(
                            LinearGradient(stops: [
                                .init(color: Brand.obsidian.opacity(0.2), location: 0),
                                .init(color: Brand.obsidian.opacity(0.55), location: 0.55),
                                .init(color: Brand.obsidian, location: 1),
                            ], startPoint: .top, endPoint: .bottom)
                        )

                    VStack(spacing: 18) {
                        Spacer()
                        Text(detail.item.name)
                            .font(.system(size: 82, weight: .bold))
                            .tracking(-2)
                            .multilineTextAlignment(.center)
                        if let tagline = detail.tagline {
                            Text(tagline)
                                .font(.system(size: 21, weight: .regular, design: .serif))
                                .italic()
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        TitleMetaLine(detail: detail)
                        TitleActions(detail: detail, centred: true)
                            .padding(.top, 6)
                    }
                    .padding(.horizontal, 120)
                    .padding(.bottom, 26)
                }
                .frame(height: 620)

                VStack(alignment: .leading, spacing: 46) {
                    ForEach(blocks.filter { $0 != .actions }, id: \.self) { block in
                        BlockRenderer(id: block, detail: detail, onTrailer: { trailer in
                            router.playTrailer(titleID: detail.item.id, trailer: trailer)
                        })
                    }
                }
                .padding(.horizontal, Metrics.sidePad)
                .padding(.bottom, 100)
            }
        }
    }
}

// ── 2 · SPLIT — poster and facts in a sticky side panel ─────────────────────

struct SplitDetails: View {
    var detail: TitleDetail
    var blocks: [DetailsBlockID]
    @EnvironmentObject private var router: Router

    var body: some View {
        HStack(alignment: .top, spacing: 48) {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 44) {
                    ForEach(blocks.filter { $0 != .cast && $0 != .similar }, id: \.self) { block in
                        BlockRenderer(id: block, detail: detail, onTrailer: { trailer in
                            router.playTrailer(titleID: detail.item.id, trailer: trailer)
                        })
                    }
                }
                .padding(.leading, 300)
                .padding(.trailing, Metrics.sidePad)
                .padding(.top, 160)
                .padding(.bottom, 90)
            }

            VStack(alignment: .leading, spacing: 22) {
                ArtworkView(source: detail.item.poster, seed: detail.item.id, titleID: detail.item.id)
                    .frame(width: 300, height: 450)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.5), radius: 30, y: 18)
                Text(detail.item.name)
                    .font(.system(size: 34, weight: .bold))
                TitleMetaLine(detail: detail)
                TitleActions(detail: detail)
                    .padding(.top, 4)
            }
            .frame(width: 340, alignment: .leading)
            .padding(.top, 160)
            .padding(.trailing, 40)
        }
    }
}

// ── 3 · EDITORIAL — magazine columns, serif headline ────────────────────────

struct EditorialDetails: View {
    var detail: TitleDetail
    var blocks: [DetailsBlockID]
    @EnvironmentObject private var router: Router

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 30) {
                Text(detail.item.genres.joined(separator: " · ").uppercased())
                    .font(.system(size: 13, weight: .heavy)).tracking(3.6)
                    .foregroundStyle(.white.opacity(0.45))
                Text(detail.item.name)
                    .font(.custom("Georgia-Bold", size: 88))
                HStack(alignment: .top, spacing: 46) {
                    VStack(alignment: .leading, spacing: 26) {
                        Text(detail.item.synopsis)
                            .font(.custom("Georgia", size: 25))
                            .lineSpacing(9)
                            .foregroundStyle(.white.opacity(0.8))
                        TitleActions(detail: detail)
                    }
                    .frame(maxWidth: 720, alignment: .leading)

                    VStack(alignment: .leading, spacing: 18) {
                        ArtworkView(source: detail.item.backdrop, seed: detail.item.id, titleID: detail.item.id)
                            .frame(width: 720, height: 405)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        TitleMetaLine(detail: detail)
                        ScoreStrip(item: detail.item)
                    }
                }
                Rectangle().fill(.white.opacity(0.14)).frame(height: 1).padding(.vertical, 10)

                VStack(alignment: .leading, spacing: 46) {
                    ForEach(blocks.filter { $0 != .synopsis && $0 != .scoreStrip && $0 != .actions },
                            id: \.self) { block in
                        BlockRenderer(id: block, detail: detail, onTrailer: { trailer in
                            router.playTrailer(titleID: detail.item.id, trailer: trailer)
                        })
                    }
                }
            }
            .padding(.horizontal, Metrics.sidePad)
            .padding(.top, 150)
            .padding(.bottom, 100)
        }
    }
}

// ── 4 · TIMELINE — episode-first, a story spine down the left ───────────────

struct TimelineDetails: View {
    var detail: TitleDetail
    var blocks: [DetailsBlockID]
    @EnvironmentObject private var router: Router

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .trailing, spacing: 16) {
                Text(detail.item.name)
                    .font(.system(size: 40, weight: .bold))
                    .multilineTextAlignment(.trailing)
                TitleMetaLine(detail: detail)
                    .multilineTextAlignment(.trailing)
                Spacer()
            }
            .frame(width: 420, alignment: .trailing)
            .padding(.trailing, 60)
            .padding(.top, 170)

            ZStack(alignment: .topLeading) {
                Rectangle().fill(.white.opacity(0.12)).frame(width: 1)
                    .padding(.leading, 1)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 46) {
                        ForEach(blocks, id: \.self) { block in
                            HStack(alignment: .top, spacing: 34) {
                                Circle().fill(Theme.current.accent)
                                    .frame(width: 9, height: 9)
                                    .padding(.top, 12)
                                BlockRenderer(id: block, detail: detail, onTrailer: { trailer in
                                    router.playTrailer(titleID: detail.item.id, trailer: trailer)
                                })
                            }
                        }
                    }
                    .padding(.top, 170)
                    .padding(.bottom, 90)
                    .padding(.trailing, Metrics.sidePad)
                }
            }
        }
    }
}

// ── 5 · BENTO — every block becomes a glass module ──────────────────────────

struct BentoDetails: View {
    var detail: TitleDetail
    var blocks: [DetailsBlockID]
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 24) {
                HStack(spacing: 24) {
                    Button { router.play(titleID: detail.item.id,
                                         episodeID: detail.item.resumeEpisodeID) } label: {
                        ZStack(alignment: .bottomLeading) {
                            ArtworkView(source: detail.item.backdrop, seed: detail.item.id, titleID: detail.item.id)
                            LinearGradient(colors: [.clear, .black.opacity(0.8)],
                                           startPoint: .center, endPoint: .bottom)
                            VStack(alignment: .leading, spacing: 10) {
                                Text(detail.item.name).font(.system(size: 46, weight: .bold))
                                TitleMetaLine(detail: detail)
                            }
                            .padding(30)
                        }
                        .frame(height: 420)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(CardButtonStyle(corner: 22, scale: 1.02))

                    VStack(spacing: 24) {
                        module { ScoreStrip(item: detail.item) }
                        module { TitleActions(detail: detail) }
                        if detail.item.kind == .series, !detail.episodeRatings.isEmpty {
                            module {
                                EpisodeGraph(ratings: detail.episodeRatings,
                                             average: detail.averageEpisodeRating)
                            }
                        }
                    }
                    .frame(width: 620)
                }

                ForEach(blocks.filter { ![.actions, .scoreStrip, .episodeGraph].contains($0) },
                        id: \.self) { block in
                    module {
                        BlockRenderer(id: block, detail: detail, onTrailer: { trailer in
                            router.playTrailer(titleID: detail.item.id, trailer: trailer)
                        })
                    }
                }
            }
            .padding(.horizontal, 64)
            .padding(.top, 150)
            .padding(.bottom, 90)
        }
    }

    private func module<C: View>(@ViewBuilder content: () -> C) -> some View {
        content()
            .padding(26)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.current.panelMaterial)
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(.white.opacity(0.08)))
            )
    }
}
