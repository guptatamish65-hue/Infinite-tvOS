import SwiftUI

struct RootView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var profiles: ProfileStore

    var body: some View {
        ZStack {
            Brand.obsidian.ignoresSafeArea()

            switch router.phase {
            case .launch:
                LaunchView { withAnimation(.easeInOut(duration: 0.5)) { router.phase = .profiles } }
                    .transition(.opacity)
            case .profiles:
                ProfilePickerView { profile in
                    profiles.select(profile)
                    router.stack = [.home]
                    withAnimation(.easeInOut(duration: 0.45)) { router.phase = .app }
                    router.say("Signed in as \(profile.name)")
                }
                .transition(.opacity)
            case .app:
                MainShell()
                    .transition(.opacity)
            }

            if let toast = router.toast {
                VStack {
                    Spacer()
                    ToastView(text: toast)
                        .padding(.bottom, 64)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .animation(.easeOut(duration: 0.3), value: router.toast)
        .fullScreenCover(item: $router.player) { request in
            PlayerView(request: request)
                .environmentObject(settings)
                .environmentObject(router)
        }
    }
}

// ── the app: a ∞ in the corner, three tabs, and a stack underneath ──────────

struct MainShell: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ZStack(alignment: .top) {
            switch router.top {
            case .home:     HomeScreen()
            case .search:   SearchScreen()
            case .settings: SettingsScreen()
            case .details(let id):
                DetailsScreen(titleID: id)
            case .person(let id):
                PersonScreen(personID: id)
            case .studio(let id):
                StudioScreen(studioID: id)
            }

            TopBar()
        }
        .background(Brand.obsidian)
        // ONE back button for every screen in the app (see Router.exit)
        .onExitCommand { router.exit() }
    }
}

struct TopBar: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var profiles: ProfileStore
    @State private var focusedTab: String?

    private var tabs: [(String, Screen)] {
        [("Home", .home), ("Search", .search), ("Settings", .settings)]
    }

    var body: some View {
        HStack(spacing: 26) {
            InfiniteMark(treatment: .lemniscate)
                .frame(width: 54, height: 27)
                .opacity(0.92)

            Text("INFINITE")
                .font(.system(size: 17, weight: .semibold))
                .tracking(7)
                .foregroundStyle(.white.opacity(0.75))

            Spacer().frame(width: 40)

            ForEach(tabs.indices, id: \.self) { index in
                TabButton(label: tabs[index].0,
                          active: router.stack == [tabs[index].1],
                          action: { router.open(tabs[index].1) })
            }

            Spacer()

            if let profile = profiles.current {
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color(hex: profile.tint).opacity(0.85))
                        .frame(width: 34, height: 34)
                        .overlay(Text(profile.initial)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.black))
                    Text(profile.name)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
        .padding(.horizontal, 72)
        .padding(.top, 34)
        .padding(.bottom, 20)
        .background(
            LinearGradient(colors: [Brand.obsidian.opacity(0.96), Brand.obsidian.opacity(0)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .top)
        )
        .allowsHitTesting(true)
    }
}

struct TabButton: View {
    var label: String
    var active: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(active ? .black : .white.opacity(0.68))
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
                .background(
                    Capsule().fill(active ? Color.white : Color.white.opacity(0.001))
                )
        }
        .buttonStyle(TabButtonStyle())
    }
}

struct TabButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .background(
                    Capsule().fill(focused ? Color.white.opacity(0.16) : .clear)
                )
                .scaleEffect(focused ? 1.06 : 1)
                .animation(.easeOut(duration: 0.14), value: focused)
        }
    }
}

struct ToastView: View {
    var text: String
    var body: some View {
        HStack(spacing: 12) {
            InfiniteMark(treatment: .loop).frame(width: 34, height: 17)
            Text(text)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 15)
        .background(
            Capsule().fill(.ultraThinMaterial)
                .overlay(Capsule().strokeBorder(.white.opacity(0.16)))
        )
    }
}
