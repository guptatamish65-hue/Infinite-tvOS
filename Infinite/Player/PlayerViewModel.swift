import SwiftUI
import AVFoundation
import Combine

// ─────────────────────────────────────────────────────────────────────────────
//  The player.
//
//  Every player-related control lives in here — episodes, streams, audio,
//  subtitles, subtitle appearance, sync, X-Ray, next episode. Nothing opens a
//  settings screen; the settings screen only sets defaults.
//
//  If your server hands back a playable URL, AVPlayer plays it. If it does not
//  (offline, demo library, dead source), the player runs a simulated clock so the
//  entire control surface, X-Ray remap and subtitle memory still behave exactly
//  as they do with real media. No screen ever says "cannot play".
// ─────────────────────────────────────────────────────────────────────────────

struct SubtitleCue: Identifiable, Hashable {
    var id = UUID()
    var start: Double
    var end: Double
    var text: String
}

enum PlayerSheet: String, Identifiable {
    case episodes, streams, subtitles, xray, audio
    var id: String { rawValue }
}

final class PlayerViewModel: ObservableObject {
    // media
    @Published var detail: TitleDetail?
    @Published var episode: Episode?
    @Published var source: StreamSource?
    @Published var duration: Double = 3120
    @Published var time: Double = 0
    @Published var playing = true
    @Published var buffering = false
    @Published var simulated = true

    // subtitles & audio
    @Published var tracks: [SubtitleTrack] = []
    @Published var activeSubtitle: SubtitleTrack?
    @Published var subtitleOffset: Int = 0
    @Published var cues: [SubtitleCue] = []
    @Published var currentCue: String = ""
    @Published var audio: AudioTrack?

    // chrome
    @Published var showControls = true
    @Published var sheet: PlayerSheet?
    @Published var paused = false
    @Published var upNextVisible = false
    @Published var upNextCountdown = 10
    @Published var notice: String?
    @Published var isTrailer = false

    // x-ray
    @Published var xray: XRayPayload?
    @Published var chapters: [ChapterMark] = []

    private var player: AVPlayer?
    private var directURL: URL?
    private var clock: Task<Void, Never>?
    private var hideTask: Task<Void, Never>?
    private var observer: Any?

    let request: PlayerRequest

    init(request: PlayerRequest) {
        self.request = request
    }

    // ── load ─────────────────────────────────────────────────────────────────
    func load() async {
        guard let detail = await APIClient.shared.title(request.titleID) else { return }
        self.detail = detail

        // ── a trailer: no episodes, no streams, no X-Ray — just the film's URL
        if let raw = request.url {
            isTrailer = true
            directURL = URL(string: raw)
            duration = Double(request.startAt > 0 ? request.startAt : 0)
            if duration == 0 { duration = 132 }
            time = 0
            xray = nil
            chapters = []
            tracks = []
            cues = []
            startPlayback()
            scheduleControlHide()
            return
        }

        self.xray = detail.xray
        self.chapters = detail.chapters
        self.tracks = await APIClient.shared.subtitles(for: detail.item.id)

        if let epID = request.episodeID {
            episode = detail.allEpisodes.first { $0.id == epID } ?? detail.allEpisodes.first
        } else if detail.item.kind == .series {
            episode = detail.allEpisodes.first
        }

        duration = Double((episode?.runtimeMinutes ?? detail.item.runtimeMinutes ?? 52) * 60)
        let versions = await APIClient.shared.streams(for: detail.item.id)
        source = versions.first { $0.isPlayable } ?? versions.first

        // subtitle memory: pick the track you used last time, if any
        let slug = episode?.id ?? detail.item.id
        if let remembered = SubtitleMemory.shared.resolve(tracks: tracks,
                                                          slug: slug,
                                                          episode: episode?.id) {
            activeSubtitle = tracks.first { $0.language == remembered.language &&
                                            $0.provider == remembered.provider }
            subtitleOffset = remembered.syncOffsetMs
        }
        cues = PlayerViewModel.demoCues(for: detail, episode: episode)

        time = request.startAt > 0 ? request.startAt : (episode?.progress ?? detail.item.progress ?? 0) * duration

        startPlayback()
        scheduleControlHide()
    }

    private func startPlayback() {
        // try the real thing first
        let candidate = directURL ?? source.flatMap { URL(string: $0.url) }
        if let url = candidate,
           url.scheme == "https" || url.scheme == "http" {
            let item = AVPlayerItem(url: url)
            let player = AVPlayer(playerItem: item)
            self.player = player
            player.play()
            observer = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25,
                                                                         preferredTimescale: 600),
                                                      queue: .main) { [weak self] t in
                guard let self else { return }
                self.time = t.seconds
                if let seconds = player.currentItem?.duration.seconds, seconds.isFinite, seconds > 0 {
                    self.duration = seconds
                }
                self.tick()
            }
            // if it never becomes ready, fall back to the simulated clock
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                guard let self else { return }
                if (self.player?.currentItem?.status ?? .unknown) != .readyToPlay {
                    self.simulated = true
                    self.startClock()
                }
            }
            return
        }
        simulated = true
        startClock()
    }

    private func startClock() {
        clock?.cancel()
        clock = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard let self else { return }
                if self.playing && self.sheet == nil {
                    self.time = min(self.duration, self.time + 0.1)
                }
                self.tick()
            }
        }
    }

    // ── the tick: subtitles, skip caps, up next ──────────────────────────────
    var titleLine: String {
        guard let name = detail?.item.name else { return request.label ?? "" }
        if isTrailer, let label = request.label { return "\(name) · \(label)" }
        return name
    }

    private func tick() {
        if isTrailer { return }
        let adjusted = time - Double(subtitleOffset) / 1000
        currentCue = cues.first { adjusted >= $0.start && adjusted <= $0.end }?.text ?? ""

        if let credits = xray?.creditsStart, duration - credits > 60 {
            let creditsAt = remap(credits).time
            if time >= creditsAt - Double(upNextCountdown) && episode != nil {
                if !upNextVisible {
                    upNextVisible = episode != nil
                    upNextCountdown = Self.countdownSeconds()
                }
            } else {
                upNextVisible = false
                upNextCountdown = Self.countdownSeconds()
            }
        }
    }

    private static func countdownSeconds() -> Int {
        switch SettingsStore.s.string("upNextCountdown") {
        case "5 s": return 5
        case "15 s": return 15
        case "Off": return 0
        default: return 10
        }
    }

    // ── transport ────────────────────────────────────────────────────────────
    func togglePlay() {
        playing.toggle()
        if simulated {
            paused = !playing
        } else if playing {
            player?.play()
        } else {
            player?.pause()
        }
        showControlsTemporarily()
    }

    func skip(_ seconds: Double) {
        time = max(0, min(duration, time + seconds))
        if !simulated { player?.seek(to: CMTime(seconds: time, preferredTimescale: 600)) }
        showControlsTemporarily()
    }

    func seek(to seconds: Double) {
        time = max(0, min(duration, seconds))
        if !simulated { player?.seek(to: CMTime(seconds: time, preferredTimescale: 600)) }
        showControlsTemporarily()
    }

    func pauseForSheet() { playing = false; if !simulated { player?.pause() } }
    func resumeAfterSheet() { playing = true; if !simulated { player?.play() } }

    var position: Double { duration > 0 ? time / duration : 0 }

    // ── X-Ray timestamp remap ────────────────────────────────────────────────
    /// Cues are authored against a runtime. If the version you are watching is
    /// cut differently, every cue is remapped and flagged approximate when the
    /// delta passes 3%.
    func remap(_ authored: Double) -> (time: Double, approximate: Bool) {
        guard let xray, xray.authoredRuntime > 0, duration > 0 else { return (authored, false) }
        let intro = xray.introEnd ?? 0
        let playing = max(1, duration - intro)
        let authoredPlay = max(1, xray.authoredRuntime - intro)
        let mapped = intro + (authored - intro) * playing / authoredPlay
        let delta = abs(duration - xray.authoredRuntime) / xray.authoredRuntime
        return (mapped, delta >= 0.03)
    }

    var introRange: ClosedRange<Double>? {
        guard let xray, let start = xray.introStart, let end = xray.introEnd,
              end > start, duration - end > 60 else { return nil }
        return remap(start).time...remap(end).time
    }

    func skipIntro() {
        if let range = introRange { seek(to: range.upperBound + 1) }
        say("Intro skipped")
    }

    // ── subtitles ────────────────────────────────────────────────────────────
    func select(_ track: SubtitleTrack?) {
        activeSubtitle = track
        let slug = episode?.id ?? detail?.item.id ?? request.titleID
        if let track {
            SubtitleMemory.shared.remember(track, slug: slug, episode: episode?.id)
        }
        say(track == nil ? "Subtitles off" : "\(track!.displayLabel) · remembered for this \(episode == nil ? "title" : "episode")")
    }

    func nudgeSubtitle(_ ms: Int) {
        subtitleOffset += ms
        let slug = episode?.id ?? detail?.item.id ?? request.titleID
        SubtitleMemory.shared.setOffset(subtitleOffset, slug: slug, episode: episode?.id)
        say("Subtitle sync \(subtitleOffset > 0 ? "+" : "")\(subtitleOffset) ms")
    }

    func retimeSubtitle(to seconds: Double) {
        // re-anchor the cues so the line you are reading lines up with the picture
        guard let first = cues.first else { return }
        let shift = seconds - first.start
        cues = cues.map { SubtitleCue(start: $0.start + shift, end: $0.end + shift, text: $0.text) }
        say("Subtitle timing re-anchored")
    }

    // ── next episode ─────────────────────────────────────────────────────────
    func nextEpisode() -> Episode? {
        guard let detail, let episode else { return nil }
        let all = detail.allEpisodes
        guard let idx = all.firstIndex(where: { $0.id == episode.id }),
              idx + 1 < all.count else { return nil }
        return all[idx + 1]
    }

    func playNext() {
        guard let next = nextEpisode(), let detail else { return }
        episode = next
        time = 0
        duration = Double(next.runtimeMinutes * 60)
        cues = PlayerViewModel.demoCues(for: detail, episode: next)
        upNextVisible = false
        playing = true
        say("Now playing \(next.code) · \(next.name)")
    }

    // ── chrome ───────────────────────────────────────────────────────────────
    func showControlsTemporarily() {
        showControls = true
        scheduleControlHide()
    }

    private func scheduleControlHide() {
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            guard let self else { return }
            if self.sheet == nil { self.showControls = false }
        }
    }

    private var noticeTask: Task<Void, Never>?

    /// The player has its own notice line, so confirming a subtitle change never
    /// throws you out of the film.
    func say(_ text: String) {
        notice = text
        noticeTask?.cancel()
        noticeTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            if self?.notice == text { self?.notice = nil }
        }
    }

    func teardown() {
        clock?.cancel()
        hideTask?.cancel()
        if let observer, let player { player.removeTimeObserver(observer) }
        player?.pause()
        player = nil
    }

    // ── demo subtitle cues ───────────────────────────────────────────────────
    static func demoCues(for detail: TitleDetail, episode: Episode?) -> [SubtitleCue] {
        let lines = [
            "You kept the light on. All these years, you kept it on.",
            "I didn't know what else to do with the nights.",
            "There's a word for a house that waits. I can't remember it.",
            "Then don't. Let it be a house.",
            "Everything ends up somewhere. Even this.",
            "Say it again, slower.",
        ]
        let base = Double((episode?.runtimeMinutes ?? detail.item.runtimeMinutes ?? 52) * 60)
        return lines.enumerated().map { i, line in
            let start = base * (0.06 + Double(i) * 0.115)
            return SubtitleCue(start: start, end: start + 7, text: line)
        }
    }
}
