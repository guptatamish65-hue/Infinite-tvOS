import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  The in-player sheets. Everything about playback is adjustable from here and
//  nothing else in the app exposes it — that was the rule.
// ─────────────────────────────────────────────────────────────────────────────

struct PlayerSheetView: View {
    @ObservedObject var vm: PlayerViewModel
    var sheet: PlayerSheet
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        HStack {
            Spacer()
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text(title).font(.system(size: 30, weight: .bold))
                    Spacer()
                    Button {
                        vm.sheet = nil
                        vm.resumeAfterSheet()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .padding(11)
                            .background(Circle().fill(.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }

                ScrollView(.vertical, showsIndicators: false) {
                    switch sheet {
                    case .episodes:  episodes
                    case .streams:   streams
                    case .subtitles: subtitles
                    case .audio:     audio
                    case .xray:      xray
                    }
                }
            }
            .padding(34)
            .frame(width: 620)
            .frame(maxHeight: .infinity)
            .background(
                Rectangle().fill(.ultraThinMaterial)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(.white.opacity(0.10)).frame(width: 1)
                    }
            )
        }
        .ignoresSafeArea()
    }

    private var title: String {
        switch sheet {
        case .episodes: return "Episodes"
        case .streams: return "Streams"
        case .subtitles: return "Subtitles & audio"
        case .audio: return "Audio"
        case .xray: return "X-Ray"
        }
    }

    // ── episodes ─────────────────────────────────────────────────────────────
    private var episodes: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(vm.detail?.seasons ?? []) { season in
                Text("SEASON \(season.number)")
                    .font(.system(size: 12, weight: .heavy)).tracking(2.2)
                    .foregroundStyle(.white.opacity(0.4))
                    .padding(.top, 10)
                ForEach(season.episodes) { episode in
                    Button {
                        vm.episode = episode
                        vm.seek(to: 0)
                        vm.sheet = nil
                        vm.resumeAfterSheet()
                    } label: {
                        HStack(spacing: 14) {
                            ArtworkView(source: episode.still, seed: episode.id)
                                .frame(width: 128, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 7))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(episode.code) · \(episode.name)")
                                    .font(.system(size: 16, weight: .semibold))
                                    .lineLimit(2)
                                Text("\(episode.runtimeMinutes) min" +
                                     (episode.rating.map { String(format: " · ★ %.1f", $0) } ?? ""))
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            Spacer()
                            if episode.id == vm.episode?.id {
                                Image(systemName: "waveform")
                                    .foregroundStyle(Theme.current.accent)
                            }
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .fill(episode.id == vm.episode?.id ? Color.white.opacity(0.10) : .clear))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(IndexRowStyle())
                }
            }
        }
    }

    // ── streams ──────────────────────────────────────────────────────────────
    private var streams: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(vm.detail?.versions ?? []) { source in
                Button {
                    vm.source = source
                    vm.sheet = nil
                    vm.resumeAfterSheet()
                } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(spacing: 8) {
                            Pill(text: source.quality, tint: .white.opacity(0.14))
                            if let hdr = source.hdr { Pill(text: hdr, tint: Brand.loopFrom.opacity(0.20)) }
                            if let audio = source.audio { Pill(text: audio, tint: .white.opacity(0.10)) }
                            if !source.isPlayable { Pill(text: "P2P · not playable", tint: Brand.alarm.opacity(0.20)) }
                            Spacer()
                            Text(String(format: "%.1f GB", source.sizeGB))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Text(source.title)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.42))
                            .lineLimit(2)
                        Text("\(source.addon) · \(source.language)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                    .padding(13)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(source.id == vm.source?.id ? Color.white.opacity(0.10) : Color.white.opacity(0.04)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(IndexRowStyle())
            }
        }
    }

    // ── subtitles ────────────────────────────────────────────────────────────
    private var subtitles: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("TRACKS").font(.system(size: 12, weight: .heavy)).tracking(2.2)
                .foregroundStyle(.white.opacity(0.4))

            Button { vm.select(nil) } label: {
                trackRow(title: "Off", detail: "", selected: vm.activeSubtitle == nil, remembered: false)
            }
            .buttonStyle(IndexRowStyle())

            ForEach(vm.tracks) { track in
                Button { vm.select(track) } label: {
                    trackRow(title: track.displayLabel,
                             detail: track.provider + (track.isEmbedded ? "" : " · addon"),
                             selected: vm.activeSubtitle?.id == track.id,
                             remembered: SubtitleMemory.shared.hasMemory(slug: vm.episode?.id ?? vm.detail?.item.id ?? "",
                                                                         episode: vm.episode?.id))
                }
                .buttonStyle(IndexRowStyle())
            }

            Rectangle().fill(.white.opacity(0.10)).frame(height: 1).padding(.vertical, 8)

            Text("APPEARANCE").font(.system(size: 12, weight: .heavy)).tracking(2.2)
                .foregroundStyle(.white.opacity(0.4))

            inSheetSegmented("Size", options: ["S", "M", "L", "XL"], key: "subSize")
            inSheetSegmented("Background", options: ["Box", "Shadow", "None"], key: "subBg")
            inSheetSegmented("Typeface", options: ["Rounded", "Serif", "Mono"], key: "subFont")

            Rectangle().fill(.white.opacity(0.10)).frame(height: 1).padding(.vertical, 8)

            HStack {
                Text("SYNC").font(.system(size: 12, weight: .heavy)).tracking(2.2)
                    .foregroundStyle(.white.opacity(0.4))
                Spacer()
                Text("\(vm.subtitleOffset > 0 ? "+" : "")\(vm.subtitleOffset) ms")
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.5))
            }
            HStack(spacing: 10) {
                SecondaryButton(title: "−0.25", symbol: "minus") { vm.nudgeSubtitle(-250) }
                SecondaryButton(title: "+0.25", symbol: "plus") { vm.nudgeSubtitle(250) }
                SecondaryButton(title: "Now", symbol: "target") { vm.retimeSubtitle(to: vm.time) }
            }
            Text("The track you pick is remembered for this \(vm.episode == nil ? "title" : "episode") — addon tracks included — and it comes back exactly here next time.")
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.35))
        }
    }

    private func trackRow(title: String, detail: String, selected: Bool, remembered: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(selected ? Theme.current.accent : .white.opacity(0.3))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 17, weight: .semibold))
                if !detail.isEmpty {
                    Text(detail).font(.system(size: 13)).foregroundStyle(.white.opacity(0.42))
                }
            }
            Spacer()
            if remembered {
                Pill(text: "Remembered", tint: Brand.signal.opacity(0.20))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(selected ? 0.10 : 0.04)))
        .contentShape(Rectangle())
    }

    private func inSheetSegmented(_ label: String, options: [String], key: String) -> some View {
        HStack {
            Text(label).font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Spacer()
            SegmentedControl(options: options, selected: settings.string(key)) { choice in
                settings.set(key, .text(choice))
            }
        }
    }

    // ── audio ────────────────────────────────────────────────────────────────
    private var audio: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(vm.detail?.audioTracks ?? []) { track in
                Button { vm.audio = track } label: {
                    HStack(spacing: 12) {
                        Image(systemName: vm.audio?.id == track.id ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(vm.audio?.id == track.id ? Theme.current.accent : .white.opacity(0.3))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(track.label) · \(track.channels)")
                                .font(.system(size: 17, weight: .semibold))
                            Text(track.codec + (track.isDefault ? " · default" : ""))
                                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.42))
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(vm.audio?.id == track.id ? Color.white.opacity(0.10) : Color.white.opacity(0.04)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(IndexRowStyle())
            }
        }
    }

    // ── X-Ray ────────────────────────────────────────────────────────────────
    private var xray: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let payload = vm.xray {
                ForEach(payload.cues) { cue in
                    let mapped = vm.remap(cue.time)
                    Button { vm.seek(to: mapped.time) } label: {
                        HStack(alignment: .top, spacing: 14) {
                            Circle()
                                .fill(cue.kind == .music ? Brand.loopTo : Brand.loopFrom)
                                .frame(width: 9, height: 9)
                                .padding(.top, 6)
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 8) {
                                    Text(cue.headline)
                                        .font(.system(size: 16, weight: .semibold))
                                    if mapped.approximate {
                                        Pill(text: "approximate", tint: Brand.amber.opacity(0.20))
                                    }
                                    Spacer()
                                    Text(timecode(mapped.time))
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(.white.opacity(0.4))
                                }
                                Text(cue.detail)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white.opacity(0.5))
                                    .lineSpacing(2)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.04)))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(IndexRowStyle())
                }
            } else {
                Text("No X-Ray data for this title yet.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
    }

    private func timecode(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// ── the pause screen ────────────────────────────────────────────────────────

struct PauseScreen: View {
    var detail: TitleDetail?
    var episode: Episode?
    var trivia: XRayCue?

    var body: some View {
        VStack(spacing: 22) {
            InfiniteMark(treatment: .open)
                .frame(width: 118, height: 59)
                .opacity(0.38)
            if let detail {
                Text(detail.item.name).font(.system(size: 40, weight: .semibold))
                if let episode {
                    Text("\(episode.code) · \(episode.name)")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                    Text(episode.synopsis)
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.42))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 720)
                        .lineSpacing(3)
                }
            }
            if let trivia {
                HStack(spacing: 10) {
                    Circle().fill(Brand.loopFrom).frame(width: 7, height: 7)
                    Text(trivia.headline)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.top, 6)
            }
        }
    }
}
