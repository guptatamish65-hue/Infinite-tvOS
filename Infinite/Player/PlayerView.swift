import SwiftUI

struct PlayerView: View {
    var request: PlayerRequest
    @StateObject private var vm: PlayerViewModel
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    init(request: PlayerRequest) {
        self.request = request
        _vm = StateObject(wrappedValue: PlayerViewModel(request: request))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            backdrop

            SubtitleOverlay(text: vm.currentCue,
                            size: settings.subtitleFontSize,
                            background: settings.string("subBg"),
                            fontDesign: settings.string("subFont"),
                            raised: settings.double("subPosition"))

            if !vm.playing && vm.sheet == nil {
                PauseScreen(detail: vm.detail, episode: vm.episode,
                            trivia: settings.bool("triviaOnPause")
                                ? vm.xray?.cues.first(where: { $0.kind == .trivia })
                                : nil)
                    .transition(.opacity)
            }

            if vm.showControls {
                PlayerControls(vm: vm) { dismiss() }
                    .transition(.opacity)
            }

            if vm.upNextVisible, let next = vm.nextEpisode() {
                UpNextCard(episode: next, countdown: vm.upNextCountdown,
                           onPlay: { vm.playNext() },
                           onDismiss: { vm.upNextVisible = false })
            }

            if let sheet = vm.sheet {
                PlayerSheetView(vm: vm, sheet: sheet)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: vm.showControls)
        .animation(.easeInOut(duration: 0.26), value: vm.sheet)
        .onAppear { vm.showControls = true }
        .task { await vm.load() }
        .onDisappear { vm.teardown() }
        .onPlayPauseCommand { vm.togglePlay() }
        .onExitCommand {
            if vm.sheet != nil { vm.sheet = nil; vm.resumeAfterSheet() }
            else { vm.teardown(); dismiss() }
        }
    }

    /// Real video when there is a playable URL; the title's own artwork, softly
    /// blurred, when there is not — never a black rectangle with a spinner.
    @ViewBuilder
    private var backdrop: some View {
        if let detail = vm.detail {
            ArtworkView(source: detail.item.backdrop, seed: detail.item.id)
                .blur(radius: vm.simulated ? 26 : 0)
                .opacity(vm.simulated ? 0.55 : 0)
                .ignoresSafeArea()
        }
    }
}

// ── the control layer ───────────────────────────────────────────────────────

struct PlayerControls: View {
    @ObservedObject var vm: PlayerViewModel
    var onClose: () -> Void
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        VStack {
            topBar
            Spacer()
            if vm.introRange != nil { skipIntroButton }
            Spacer()
            bottomBar
        }
        .background(
            LinearGradient(colors: [.black.opacity(0.75), .clear, .black.opacity(0.85)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 20) {
            InfiniteMark(treatment: .leminiscateOrOpen)
                .frame(width: 44, height: 22)
                .opacity(0.55)

            VStack(alignment: .leading, spacing: 5) {
                Text(vm.titleLine)
                    .font(.system(size: 25, weight: .semibold))
                if let episode = vm.episode {
                    Text("\(episode.code) · \(episode.name)")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            Spacer()
            if vm.simulated {
                Pill(text: "SIMULATED PLAYBACK", tint: Brand.amber.opacity(0.22))
            }
            if let source = vm.source {
                Pill(text: "\(source.quality)\(source.hdr.map { " · \($0)" } ?? "")",
                     tint: .white.opacity(0.14))
            }
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .padding(14)
                    .background(Circle().fill(.white.opacity(0.14)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 56)
        .padding(.top, 44)
    }

    private var skipIntroButton: some View {
        Button { vm.skipIntro() } label: {
            HStack(spacing: 10) {
                Image(systemName: "forward.fill")
                Text("Skip intro")
            }
            .font(.system(size: 19, weight: .semibold))
            .padding(.horizontal, 24).padding(.vertical, 13)
            .background(Capsule().fill(.white.opacity(0.18)))
            .overlay(Capsule().strokeBorder(.white.opacity(0.24)))
        }
        .buttonStyle(FillButtonStyle())
    }

    private var bottomBar: some View {
        VStack(spacing: 20) {
            ScrubBar(vm: vm)

            HStack(spacing: 22) {
                transport
                Spacer()
                if let notice = vm.notice {
                    Text(notice)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 18).padding(.vertical, 9)
                        .background(Capsule().fill(.white.opacity(0.12)))
                        .transition(.opacity)
                }
                inPlayerMenus
            }
        }
        .padding(.horizontal, 56)
        .padding(.bottom, 44)
    }

    private var transport: some View {
        HStack(spacing: 18) {
            PlayerButton(symbol: "gobackward.10") { vm.skip(-10) }
            PlayerButton(symbol: vm.playing ? "pause.fill" : "play.fill", large: true) { vm.togglePlay() }
            PlayerButton(symbol: "goforward.10") { vm.skip(10) }
            Text(timecode(vm.time) + " / " + timecode(vm.duration))
                .font(.system(size: 16, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.leading, 6)
        }
    }

    private var inPlayerMenus: some View {
        HStack(spacing: 12) {
            if vm.detail?.item.kind == .series && !vm.isTrailer {
                MenuChip(symbol: "rectangle.stack", label: "Episodes") { open(.episodes) }
            }
            MenuChip(symbol: "square.stack.3d.up", label: "Streams") { open(.streams) }
            MenuChip(symbol: "captions.bubble", label: "Subtitles") { open(.subtitles) }
            MenuChip(symbol: "speaker.wave.2", label: "Audio") { open(.audio) }
            if !vm.isTrailer { MenuChip(symbol: "sparkles", label: "X-Ray") { open(.xray) } }
            if vm.nextEpisode() != nil && !vm.isTrailer {
                MenuChip(symbol: "forward.end", label: "Next") { vm.playNext() }
            }
        }
    }

    private func open(_ sheet: PlayerSheet) {
        vm.sheet = sheet
        vm.pauseForSheet()
    }

    private func timecode(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct PlayerButton: View {
    var symbol: String
    var large: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: large ? 26 : 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: large ? 74 : 56, height: large ? 74 : 56)
                .background(Circle().fill(.white.opacity(large ? 0.22 : 0.12)))
                .overlay(Circle().strokeBorder(.white.opacity(0.16)))
        }
        .buttonStyle(FillButtonStyle())
    }
}

struct MenuChip: View {
    var symbol: String
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                Text(label).font(.system(size: 16, weight: .medium))
            }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(Capsule().fill(.white.opacity(0.10)))
            .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
        }
        .buttonStyle(FillButtonStyle())
    }
}

// ── scrub bar with chapters, X-Ray markers and scene thumbs ─────────────────

struct ScrubBar: View {
    @ObservedObject var vm: PlayerViewModel
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.20)).frame(height: 7)

                Capsule()
                    .fill(Theme.current.accent)
                    .frame(width: max(6, w * vm.position), height: 7)

                // buffered
                Capsule()
                    .fill(.white.opacity(0.10))
                    .frame(width: w * min(1, vm.position + 0.08), height: 7)

                // chapters
                ForEach(vm.chapters) { chapter in
                    Rectangle()
                        .fill(.white.opacity(0.55))
                        .frame(width: 2, height: 7)
                        .offset(x: w * CGFloat(chapter.start / max(vm.duration, 1)))
                }

                // X-Ray markers
                if settings.bool("xray"), let xray = vm.xray {
                    ForEach(xray.cues) { cue in
                        let mapped = vm.remap(cue.time).time
                        Circle()
                            .fill(cue.kind == .music ? Brand.loopTo : Brand.loopFrom)
                            .frame(width: 8, height: 8)
                            .offset(x: w * CGFloat(mapped / max(vm.duration, 1)) - 4, y: -14)
                    }
                }

                // playhead
                Circle()
                    .fill(.white)
                    .frame(width: 16, height: 16)
                    .offset(x: w * vm.position - 8)
                    .shadow(color: .black.opacity(0.4), radius: 6)
            }
            .frame(height: 16)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        vm.seek(to: Double(value.location.x / w) * vm.duration)
                    }
            )
        }
        .frame(height: 16)
    }
}

// ── subtitles ───────────────────────────────────────────────────────────────

struct SubtitleOverlay: View {
    var text: String
    var size: CGFloat
    var background: String
    var fontDesign: String
    var raised: Double

    var body: some View {
        VStack {
            Spacer()
            if !text.isEmpty {
                Text(text)
                    .font(.system(size: size, weight: .medium,
                                  design: design))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(bg)
                    .shadow(color: .black.opacity(0.8), radius: 8, y: 2)
                    .frame(maxWidth: 1400)
                    .padding(.bottom, 132 + raised * 120)
            }
        }
        .animation(.easeOut(duration: 0.12), value: text)
        .allowsHitTesting(false)
    }

    private var design: Font.Design {
        switch fontDesign {
        case "Serif": return .serif
        case "Mono": return .monospaced
        default: return .rounded
        }
    }

    @ViewBuilder
    private var bg: some View {
        switch background {
        case "None": Color.clear
        case "Shadow": Color.clear
        default: RoundedRectangle(cornerRadius: 6).fill(.black.opacity(0.66))
        }
    }
}

// ── up next ─────────────────────────────────────────────────────────────────

struct UpNextCard: View {
    var episode: Episode
    var countdown: Int
    var onPlay: () -> Void
    var onDismiss: () -> Void

    var body: some View {
        VStack {
            Spacer()
            HStack(spacing: 22) {
                ArtworkView(source: episode.still, seed: episode.id)
                    .frame(width: 200, height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 6) {
                    Text("Up next · \(episode.code)")
                        .font(.system(size: 13, weight: .heavy)).tracking(1.6)
                        .foregroundStyle(.white.opacity(0.5))
                    Text(episode.name).font(.system(size: 24, weight: .semibold))
                    Text("Playing in \(countdown) s").font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.45))
                }
                Spacer()
                HStack(spacing: 12) {
                    PrimaryButton(title: "Play now", symbol: "play.fill", action: onPlay)
                    SecondaryButton(title: "Dismiss", symbol: "xmark", action: onDismiss)
                }
            }
            .padding(22)
            .background(RoundedRectangle(cornerRadius: 18).fill(.ultraThinMaterial))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.12)))
            .padding(.trailing, 56)
            .padding(.bottom, 210)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

extension InfiniteMark.Treatment {
    static var leminiscateOrOpen: InfiniteMark.Treatment { .open }
}
