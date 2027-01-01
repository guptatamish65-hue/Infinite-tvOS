import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Title-page blocks. Each one carries the data-ui id that custom CSS targets, so
//  anything here can be restyled, reordered or hidden from Settings → Theme.
// ─────────────────────────────────────────────────────────────────────────────

struct ScoreStrip: View {
    var item: MediaItem
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        CSSBlock(id: "score-strip", classes: ["score-chip"]) {
            HStack(spacing: 0) {
                ForEach(Array(item.sortedScores.prefix(4))) { pair in
                    VStack(spacing: 4) {
                        Text(pair.id.uppercased())
                            .font(.system(size: 11, weight: .heavy)).tracking(1.6)
                            .foregroundStyle(.white.opacity(0.45))
                        Text(format(pair.value))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .frame(minWidth: 108)
                    .padding(.horizontal, 18)
                    if pair.id != item.sortedScores.prefix(4).last?.id {
                        Rectangle().fill(.white.opacity(0.10)).frame(width: 1, height: 34)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 16)
        }
    }

    private func format(_ v: Double) -> String {
        switch settings.string("ratingFormat") {
        case "5-star": return String(format: "%.1f", v / 2)
        case "Percent": return "\(Int(v * 10))%"
        default: return String(format: "%.1f", v)
        }
    }
}

struct EpisodeGraph: View {
    var ratings: [EpisodeRating]
    var average: Double
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        CSSBlock(id: "episode-graph", classes: ["graph"]) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Episode ratings")
                        .font(.system(size: 24, weight: .bold))
                    Spacer()
                    Text(String(format: "series average %.2f", average))
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                }
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(ratings.indices, id: \.self) { i in
                        let r = ratings[i]
                        let normalised = (r.rating - 5) / 5
                        RoundedRectangle(cornerRadius: 2)
                            .fill(barColour.opacity(0.30 + normalised * 0.7))
                            .frame(width: 12, height: max(6, CGFloat(normalised) * 96))
                    }
                }
                .frame(height: 100, alignment: .bottom)
                Text("Season 1 → \(ratings.last.map { "\($0.season)" } ?? "—")")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.32))
            }
        }
    }

    private var barColour: Color {
        switch settings.string("graphBars") {
        case "Signal": return Brand.signal
        case "Monochrome": return .white
        default: return Theme.current.accent
        }
    }
}

struct EpisodesBlock: View {
    var detail: TitleDetail
    var onPlay: (Episode) -> Void
    @State private var seasonIndex = 0
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        CSSBlock(id: "episodes", classes: ["episodes"]) {
            VStack(alignment: .leading, spacing: 24) {
                HStack(alignment: .center, spacing: 20) {
                    Text("Episodes").font(.system(size: 28, weight: .bold))
                    if detail.seasons.count > 1 {
                        HStack(spacing: 10) {
                            ForEach(detail.seasons.indices, id: \.self) { i in
                                let season = detail.seasons[i]
                                Button { seasonIndex = i } label: {
                                    Text("Season \(season.number)")
                                        .font(.system(size: 16, weight: .semibold))
                                        .padding(.horizontal, 16).padding(.vertical, 8)
                                        .background(Capsule().fill(seasonIndex == i
                                                                   ? Color.white
                                                                   : Color.white.opacity(0.12)))
                                        .foregroundStyle(seasonIndex == i ? .black : .white)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Spacer()
                }

                if let season = detail.seasons[safe: seasonIndex] {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 24) {
                            ForEach(season.episodes) { episode in
                                Button { onPlay(episode) } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        ZStack(alignment: .bottomLeading) {
                                            ArtworkView(source: episode.still, seed: episode.id)
                                                .frame(width: 360, height: 202)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                .overlay(
                                                    LinearGradient(colors: [.clear, .black.opacity(0.72)],
                                                                   startPoint: .center, endPoint: .bottom)
                                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                )
                                            HStack(spacing: 10) {
                                                Text(episode.code)
                                                    .font(.system(size: 12, weight: .heavy)).tracking(1.2)
                                                if let r = episode.rating {
                                                    Text(String(format: "★ %.1f", r))
                                                        .font(.system(size: 12, weight: .semibold))
                                                        .foregroundStyle(.white.opacity(0.7))
                                                }
                                            }
                                            .padding(14)
                                            if let p = episode.progress, p > 0.01 {
                                                ProgressBar(value: p).frame(width: 332).padding(14)
                                            }
                                        }
                                        Text(episode.name)
                                            .font(.system(size: 18, weight: .semibold))
                                            .lineLimit(1)
                                        Text("\(episode.runtimeMinutes) min")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.42))
                                    }
                                    .frame(width: 360, alignment: .leading)
                                }
                                .buttonStyle(CardButtonStyle(corner: 12, scale: 1.05))
                            }
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
        }
    }
}

struct CastBlock: View {
    var cast: [Person]
    var crew: [Person]
    @EnvironmentObject private var router: Router

    var body: some View {
        CSSBlock(id: "cast", classes: ["cast"]) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Cast & crew").font(.system(size: 28, weight: .bold))
                    Spacer()
                    if cast.count > 8 {
                        Text("\(cast.count - 8) more")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 30) {
                        ForEach(cast) { person in
                            PersonCard(person: person) { router.open(.person(person.id)) }
                        }
                        ForEach(crew) { person in
                            PersonCard(person: person) { router.open(.person(person.id)) }
                        }
                    }
                    .padding(.vertical, 10)
                }
            }
        }
    }
}

struct PersonCard: View {
    var person: Person
    var diameter: CGFloat = 132
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(spacing: 12) {
                ArtworkView(source: person.portrait, seed: person.id)
                    .frame(width: diameter, height: diameter)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(.white.opacity(0.12), lineWidth: 1))
                VStack(spacing: 3) {
                    Text(person.name)
                        .font(.system(size: 17, weight: .semibold))
                    Text(person.character ?? person.role)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.44))
                }
                .frame(width: diameter + 40)
            }
        }
        .buttonStyle(CardButtonStyle(corner: 70, scale: 1.07))
    }
}

struct ReviewsBlock: View {
    var reviews: [Review]
    @EnvironmentObject private var settings: SettingsStore

    private var visible: [Review] {
        settings.bool("imdbComments") ? reviews : reviews.filter { !$0.isUserComment }
    }

    var body: some View {
        CSSBlock(id: "reviews", classes: ["review-card"]) {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Reviews").font(.system(size: 28, weight: .bold))
                    Spacer()
                    Text(settings.bool("imdbComments")
                         ? "critic quotes + IMDb user comments"
                         : "critic quotes only")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        ForEach(visible) { review in
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    Text(review.source.uppercased())
                                        .font(.system(size: 11, weight: .heavy)).tracking(1.8)
                                        .foregroundStyle(review.isUserComment
                                                         ? Brand.loopTo.opacity(0.85)
                                                         : .white.opacity(0.45))
                                    Spacer()
                                    if let score = review.score {
                                        Text(String(format: "%.1f", score))
                                            .font(.system(size: 18, weight: .bold, design: .rounded))
                                    }
                                }
                                Text(review.text)
                                    .font(.system(size: 18))
                                    .foregroundStyle(.white.opacity(0.78))
                                    .lineSpacing(3)
                                    .lineLimit(4)
                                    .blur(radius: settings.bool("spoilers") ? 0 : 0)
                                Text("— \(review.author)")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.45))
                                Spacer(minLength: 0)
                            }
                            .padding(24)
                            .frame(width: 440, height: 250, alignment: .topLeading)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.white.opacity(0.06)))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(.white.opacity(0.08)))
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }
}

struct VersionsBlock: View {
    var versions: [StreamSource]
    var item: MediaItem
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        CSSBlock(id: "versions", classes: ["versions"]) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Versions").font(.system(size: 28, weight: .bold))
                    Spacer()
                    Text("\(versions.count) sources · sorted by \(settings.string("streamSort").lowercased())")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
                ForEach(sorted.prefix(3)) { source in
                    Button {
                        router.play(titleID: item.id, episodeID: item.resumeEpisodeID)
                    } label: {
                        HStack(spacing: 18) {
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 10) {
                                    Pill(text: source.quality, tint: .white.opacity(0.14))
                                    if let hdr = source.hdr { Pill(text: hdr, tint: Brand.loopFrom.opacity(0.22)) }
                                    if let audio = source.audio { Pill(text: audio, tint: .white.opacity(0.10)) }
                                    if !source.isPlayable { Pill(text: "P2P", tint: Brand.alarm.opacity(0.22)) }
                                    if source.isCached { Pill(text: "Cached", tint: Brand.signal.opacity(0.20)) }
                                }
                                Text(source.title)
                                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.45))
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(String(format: "%.1f GB", source.sizeGB))
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.6))
                            Text(source.addon)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white.opacity(0.4))
                        }
                        .padding(.horizontal, 22)
                        .padding(.vertical, 18)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white.opacity(0.05)))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(IndexRowStyle())
                }
            }
        }
    }

    private var sorted: [StreamSource] {
        switch settings.string("streamSort") {
        case "Size": sortSize
        case "Seeds": versions.sorted { ($0.seeds ?? 0) > ($1.seeds ?? 0) }
        case "Addon": versions.sorted { $0.addon < $1.addon }
        default: versions.sorted { rank($0.quality) < rank($1.quality) }
        }
    }
    private var sortSize: [StreamSource] { versions.sorted { $0.sizeGB > $1.sizeGB } }
    private func rank(_ quality: String) -> Int {
        switch quality {
        case "4K": return 0
        case "1080p": return 1
        default: return 2
        }
    }
}

struct TrailersBlock: View {
    var trailers: [TrailerSource]
    var item: MediaItem
    var onPlay: (TrailerSource) -> Void

    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    private var visible: [TrailerSource] {
        guard settings.string("trailerFallback") == "Hide them" else { return trailers }
        return trailers.filter { $0.isPlayable }
    }

    private var unresolved: Int { trailers.filter { !$0.isPlayable }.count }

    var body: some View {
        CSSBlock(id: "trailers", classes: ["trailer-card"]) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Trailers & extras").font(.system(size: 28, weight: .bold))
                    Spacer()
                    Text("\(visible.count) clips · original audio")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 24) {
                        ForEach(visible) { trailer in
                            card(trailer)
                        }
                    }
                    .padding(.vertical, 10)
                }

                if unresolved > 0 && settings.string("trailerResolver") == "Ask the proxy" {
                    HStack(spacing: 9) {
                        Image(systemName: "info.circle").font(.system(size: 13, weight: .semibold))
                        Text("\(unresolved) clip\(unresolved == 1 ? "" : "s") arrived as a YouTube id only. tvOS has no web view, so your proxy has to resolve it to an HLS manifest before it can play.")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundStyle(Brand.amber.opacity(0.85))
                    .padding(.top, 2)
                }
            }
        }
    }

    private func card(_ trailer: TrailerSource) -> some View {
        Button {
            if trailer.isPlayable {
                onPlay(trailer)
            } else {
                router.say("YouTube id \(trailer.youTubeKey ?? "—") · needs the proxy to resolve it to HLS")
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    ArtworkView(source: trailer.thumbnail.isEmpty ? item.backdrop : trailer.thumbnail,
                                seed: trailer.id)
                        .frame(width: 400, height: 225)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            LinearGradient(colors: [.clear, .black.opacity(0.55)],
                                           startPoint: .center, endPoint: .bottom)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        )

                    if trailer.isPlayable {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(.white.opacity(0.94))
                            .shadow(color: .black.opacity(0.4), radius: 10)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "link.badge.plus")
                                .font(.system(size: 26))
                                .foregroundStyle(.white.opacity(0.75))
                            Text("needs HLS")
                                .font(.system(size: 12, weight: .heavy)).tracking(1.4)
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }

                    VStack {
                        HStack {
                            Pill(text: trailer.kind == .youTube ? "YouTube" : "HLS",
                                 tint: .black.opacity(0.55))
                            Spacer()
                            if let seconds = trailer.durationSeconds {
                                Text("\(seconds / 60):\(String(format: "%02d", seconds % 60))")
                                    .font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Capsule().fill(.black.opacity(0.55)))
                            }
                        }
                        Spacer()
                    }
                    .padding(12)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(trailer.label)
                        .font(.system(size: 17, weight: .semibold))
                    Text(trailer.language + (trailer.isPlayable ? " · plays in the app player"
                                                                 : " · id only, no stream"))
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.42))
                }
            }
            .frame(width: 400, alignment: .leading)
        }
        .buttonStyle(CardButtonStyle(corner: 12, scale: 1.05))
    }
}

// ── parents guide ───────────────────────────────────────────────────────────

struct ParentsGuideBlock: View {
    var guide: ParentsGuide
    @EnvironmentObject private var settings: SettingsStore
    @State private var revealed: Set<String> = []

    private var peakColour: Color {
        switch guide.peak {
        case .severe: return Brand.alarm
        case .moderate: return Brand.amber
        case .mild: return Brand.signal
        default: return .white.opacity(0.4)
        }
    }

    var body: some View {
        CSSBlock(id: "parents-guide", classes: ["guide"]) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("Parents guide").font(.system(size: 28, weight: .bold))
                    Pill(text: "\(guide.peak.label) overall", tint: peakColour.opacity(0.20))
                    Spacer()
                    Text("Source: \(guide.source)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.35))
                }

                if let summary = guide.summary {
                    Text(summary)
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: 900, alignment: .leading)
                }

                VStack(spacing: 10) {
                    ForEach(guide.items) { item in
                        row(item)
                    }
                }
            }
        }
    }

    private func row(_ item: GuideItem) -> some View {
        let hidden = settings.bool("guideSpoilers") && item.spoiler && !revealed.contains(item.id)
        return Button {
            if hidden { revealed.insert(item.id) }
        } label: {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: item.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(colour(for: item.severityValue))
                    .frame(width: 26)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 10) {
                        Text(item.category.capitalized)
                            .font(.system(size: 17, weight: .semibold))
                        Text(item.severityValue.label.uppercased())
                            .font(.system(size: 10, weight: .heavy)).tracking(1.3)
                            .foregroundStyle(colour(for: item.severityValue))
                        if item.spoiler {
                            Pill(text: "spoiler", tint: .white.opacity(0.10))
                        }
                        Spacer()
                        if hidden {
                            Text("select to reveal")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                    Text(item.text)
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.66))
                        .blur(radius: hidden ? 5 : 0)
                        .lineSpacing(2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 15)
            .frame(maxWidth: 1000, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.04)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func colour(for severity: GuideSeverity) -> Color {
        switch severity {
        case .severe: return Brand.alarm
        case .moderate: return Brand.amber
        case .mild: return Brand.signal
        default: return .white.opacity(0.45)
        }
    }
}

struct SimilarBlock: View {
    var ids: [String]
    @EnvironmentObject private var router: Router

    var body: some View {
        CSSBlock(id: "similar", classes: ["similar"]) {
            RailView(title: "More like this", subtitle: nil) {
                ForEach(ids, id: \.self) { id in
                    if let item = DemoLibrary.shared.item(id) {
                        PosterCard(item: item, width: Theme.current.posterWidth * 0.86) {
                            router.open(.details(item.id))
                        }
                    }
                }
            }
            .padding(.horizontal, -Metrics.sidePad)
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension TitleDetail {
    var averageEpisodeRating: Double {
        guard !episodeRatings.isEmpty else { return 0 }
        return episodeRatings.map(\.rating).reduce(0, +) / Double(episodeRatings.count)
    }
}
