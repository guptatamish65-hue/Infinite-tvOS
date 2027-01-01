import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Cards and rails. Every one of these is a button — a card opens a title, it
//  never plays by accident.
// ─────────────────────────────────────────────────────────────────────────────

struct PosterCard: View {
    var item: MediaItem
    var width: CGFloat
    var showScore: Bool = true
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .bottom) {
                    ArtworkView(source: item.poster, seed: item.id, titleID: item.id)
                        .frame(width: width, height: width * 1.5)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(spacing: 0) {
                        if let progress = item.progress, progress > 0.01 {
                            ProgressBar(value: progress)
                                .padding(.horizontal, 10)
                                .padding(.bottom, 10)
                        }
                        if !item.badges.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(item.badges.prefix(2), id: \.self) { badge in
                                    Text(badge)
                                        .font(.system(size: 11, weight: .heavy))
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(RoundedRectangle(cornerRadius: 4).fill(.black.opacity(0.55)))
                                        .foregroundStyle(.white)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.bottom, 10)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.system(size: 20, weight: .semibold))
                        .lineLimit(1)
                        .foregroundStyle(.white)
                    if showScore {
                        Text(metaLine)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.48))
                            .lineLimit(1)
                    }
                }
                .frame(width: width, alignment: .leading)
            }
            .frame(width: width)
        }
        .buttonStyle(CardButtonStyle(corner: 14, scale: 1.07))
    }

    private var metaLine: String {
        var parts = ["\(item.year)"]
        if let seasons = item.seasonCount { parts.append("\(seasons) seasons") }
        let top = item.scores.max { $0.value < $1.value }
        if let top { parts.append(String(format: "★ %.1f", top.value)) }
        return parts.joined(separator: " · ")
    }
}

struct ContinueCard: View {
    var item: MediaItem
    var episode: Episode?
    var width: CGFloat
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .bottomLeading) {
                    ArtworkView(source: item.backdrop, seed: item.id, titleID: item.id)
                        .frame(width: width, height: width * 0.5625)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            LinearGradient(colors: [.clear, .black.opacity(0.7)],
                                           startPoint: .center, endPoint: .bottom)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        )

                    VStack(alignment: .leading, spacing: 8) {
                        if let episode {
                            Text(episode.code)
                                .font(.system(size: 13, weight: .heavy))
                                .tracking(1.2)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        if let progress = item.progress {
                            ProgressBar(value: progress).frame(width: width - 44)
                        }
                    }
                    .padding(22)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.system(size: 20, weight: .semibold))
                        .lineLimit(1)
                    Text(episode.map { $0.name } ?? "Resume")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.48))
                        .lineLimit(1)
                }
                .frame(width: width, alignment: .leading)
            }
            .frame(width: width)
        }
        .buttonStyle(CardButtonStyle(corner: 14, scale: 1.06))
    }
}

struct RankedCard: View {
    var rank: Int
    var item: MediaItem
    var width: CGFloat
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .bottom, spacing: 0) {
                Text("\(rank)")
                    .font(.system(size: width * 0.62, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.20))
                    .offset(x: 10, y: 6)
                ArtworkView(source: item.poster, seed: item.id, titleID: item.id)
                    .frame(width: width, height: width * 1.5)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .frame(width: width + 34, height: width * 1.5, alignment: .leading)
        }
        .buttonStyle(CardButtonStyle(corner: 12, scale: 1.06))
    }
}

struct ProgressBar: View {
    var value: Double
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.22))
                Capsule().fill(Brand.accent(settings.accentChoice))
                    .frame(width: max(4, geo.size.width * value))
            }
        }
        .frame(height: 5)
    }
}

struct RailView<Content: View>: View {
    var title: String
    var subtitle: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 30, weight: .bold))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.42))
                }
            }
            .padding(.horizontal, Metrics.sidePad)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 26) { content() }
                    .padding(.horizontal, Metrics.sidePad)
                    .padding(.vertical, 16)
            }
        }
    }
}

/// The hero used by four of the five home layouts.
struct HeroView: View {
    var item: MediaItem
    var dotCount: Int
    var dotIndex: Int
    var compact: Bool = false
    var onPlay: () -> Void
    var onOpen: () -> Void

    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ArtworkView(source: item.backdrop, seed: item.id, titleID: item.id)
                .id(item.id)
                .transition(.opacity)

            LinearGradient(stops: [
                .init(color: Brand.obsidian.opacity(0.95), location: 0.0),
                .init(color: Brand.obsidian.opacity(0.55), location: 0.32),
                .init(color: .clear, location: 0.62),
                .init(color: Brand.obsidian.opacity(0.80), location: 1.0),
            ], startPoint: .bottom, endPoint: .top)
            .allowsHitTesting(false)

            LinearGradient(colors: [Brand.obsidian.opacity(0.92), .clear],
                           startPoint: .leading, endPoint: .trailing)
                .frame(maxWidth: 1100)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 22) {
                InfiniteMark(treatment: .aperture)
                    .frame(width: 46, height: 23)
                    .opacity(0.5)

                Text(item.name)
                    .font(.system(size: compact ? 68 : 96, weight: .bold))
                    .tracking(-2.4)
                    .shadow(color: .black.opacity(0.5), radius: 26, y: 10)

                if !item.scoreLine.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(Array(item.sortedScores.prefix(3))) { pair in
                            Text("\(pair.id.uppercased()) \(String(format: "%.1f", pair.value))")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.72))
                            if pair.id != item.sortedScores.prefix(3).last?.id {
                                Circle().fill(.white.opacity(0.25)).frame(width: 3, height: 3)
                            }
                        }
                    }
                }

                Text(item.synopsis)
                    .font(.system(size: 21, weight: .regular))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineSpacing(4)
                    .frame(maxWidth: 880, alignment: .leading)
                    .lineLimit(3)

                HStack(spacing: 18) {
                    PrimaryButton(title: "Play", symbol: "play.fill", action: onPlay)
                    SecondaryButton(title: "More info", symbol: "info.circle", action: onOpen)
                    if item.kind == .series, let seasons = item.seasonCount {
                        Pill(text: "\(seasons) seasons", tint: .white.opacity(0.12))
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, Metrics.sidePad)
            .padding(.bottom, 96)

            if dotCount > 1 {
                HStack(spacing: 7) {
                    ForEach(0..<dotCount, id: \.self) { i in
                        Capsule()
                            .fill(.white.opacity(i == dotIndex ? 0.95 : 0.28))
                            .frame(width: i == dotIndex ? 22 : 7, height: 7)
                    }
                }
                .padding(.trailing, Metrics.sidePad)
                .padding(.bottom, 42)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }
}

struct PrimaryButton: View {
    var title: String
    var symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: symbol).font(.system(size: 18, weight: .bold))
                Text(title).font(.system(size: 21, weight: .semibold))
            }
            .foregroundStyle(.black)
            .padding(.horizontal, 30)
            .padding(.vertical, 15)
            .background(Capsule().fill(.white))
        }
        .buttonStyle(FillButtonStyle())
    }
}

struct SecondaryButton: View {
    var title: String
    var symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
                Text(title).font(.system(size: 21, weight: .medium))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 28)
            .padding(.vertical, 15)
            .background(Capsule().fill(.white.opacity(0.16)))
            .overlay(Capsule().strokeBorder(.white.opacity(0.18)))
        }
        .buttonStyle(FillButtonStyle())
    }
}

struct FillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .scaleEffect(focused ? 1.08 : 1)
                .brightness(focused ? 0.08 : 0)
                .shadow(color: .black.opacity(focused ? 0.5 : 0), radius: 24, y: 12)
                .animation(.spring(response: 0.28, dampingFraction: 0.8), value: focused)
        }
    }
}
