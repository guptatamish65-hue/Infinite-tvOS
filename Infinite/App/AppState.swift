import SwiftUI
import Combine

// ─────────────────────────────────────────────────────────────────────────────
//  App shell: phases, navigation stack, profiles, toasts.
//  tvOS has no navigation bar worth trusting, so the stack is explicit and every
//  screen has an exit route — a click is never a dead end.
// ─────────────────────────────────────────────────────────────────────────────

enum AppPhase {
    case launch, profiles, app
}

enum Screen: Hashable {
    case home
    case search
    case settings
    case details(String)
    case person(String)
    case studio(String)
}

struct Profile: Identifiable, Hashable, Codable {
    var id: String
    var name: String
    var initial: String
    var tint: String
    var isKids: Bool
    var pin: String?
}

final class ProfileStore: ObservableObject {
    @Published var profiles: [Profile] = [
        Profile(id: "nadia", name: "Nadia", initial: "N", tint: "C08BFF", isKids: false, pin: nil),
        Profile(id: "ravi", name: "Ravi", initial: "R", tint: "6FD6E8", isKids: false, pin: nil),
        Profile(id: "mira", name: "Mira", initial: "M", tint: "FFB259", isKids: false, pin: nil),
        Profile(id: "kids", name: "Kids", initial: "K", tint: "9FE6B0", isKids: true, pin: nil),
    ]
    @Published var current: Profile?

    func select(_ profile: Profile) {
        current = profile
        SettingsStore.s.switchProfile(profile.id)
    }
}

final class Router: ObservableObject {
    @Published var stack: [Screen] = [.home]
    @Published var phase: AppPhase = .launch
    @Published var toast: String?
    /// kept on the router so the search screen survives a push/pop
    @Published var searchQuery: String = "movies that will make me cry"
    @Published var player: PlayerRequest?
    /// guard so a Menu press can never be handled twice by two layers
    private var lastExit = Date.distantPast

    var top: Screen { stack.last ?? .home }

    func push(_ screen: Screen) {
        guard stack.last != screen else { return }
        stack.append(screen)
    }

    func pop() {
        if stack.count > 1 { stack.removeLast() }
    }

    func popToRoot() { stack = [.home] }

    /// THE back button. One policy, everywhere:
    ///   player open      → close it
    ///   in a pushed page → pop
    ///   on Search/Settings → back to Home
    ///   on Home          → the profile picker (so you are never stuck, and never
    ///                      kicked out of the app by accident)
    func exit() {
        let now = Date()
        guard now.timeIntervalSince(lastExit) > 0.28 else { return }
        lastExit = now

        if player != nil {
            player = nil
            return
        }
        if stack.count > 1 {
            stack.removeLast()
            return
        }
        if stack.last != .home {
            stack = [.home]
            return
        }
        phase = .profiles
        say("Profile picker · pick anyone to carry on")
    }

    func open(_ screen: Screen) {
        switch screen {
        case .home, .search, .settings:
            stack = [screen]
        default:
            push(screen)
        }
    }

    func play(titleID: String, episodeID: String? = nil, startAt: Double = 0) {
        player = PlayerRequest(titleID: titleID, episodeID: episodeID, startAt: startAt)
    }

    /// Trailers play in the same player, from a resolved URL. If the trailer only
    /// has a YouTube id there is nothing to play — tvOS has no web view — and the
    /// title page says so rather than opening a black screen.
    func playTrailer(titleID: String, trailer: TrailerSource) {
        guard let url = trailer.url, !url.isEmpty else {
            say("This trailer is a YouTube id only · your proxy has to resolve it to HLS (tvOS has no web view)")
            return
        }
        player = PlayerRequest(titleID: titleID, episodeID: nil, startAt: 0,
                               url: url, label: trailer.label)
    }

    func say(_ message: String) {
        toast = message
        let captured = message
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if toast == captured { toast = nil }
        }
    }
}

struct PlayerRequest: Identifiable, Hashable {
    var id = UUID()
    var titleID: String
    var episodeID: String?
    var startAt: Double = 0
    /// set for trailers and any other direct URL playback
    var url: String? = nil
    var label: String? = nil
}
