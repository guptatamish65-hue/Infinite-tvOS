import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Who's watching?
//  The mark sits above the question at 40% — the only place in the app where the
//  logo appears on black with nothing else around it.
// ─────────────────────────────────────────────────────────────────────────────

struct ProfilePickerView: View {
    var onPick: (Profile) -> Void

    @EnvironmentObject private var profiles: ProfileStore
    @State private var appeared = false

    var body: some View {
        ZStack {
            Brand.obsidian.ignoresSafeArea()

            VStack(spacing: 0) {
                InfiniteMark(treatment: .lemniscate)
                    .frame(width: 118, height: 59)
                    .opacity(appeared ? 0.4 : 0)
                    .padding(.bottom, 28)

                Text("Who's watching?")
                    .font(.system(size: 58, weight: .semibold))
                    .tracking(-0.5)
                    .foregroundStyle(.white)
                    .opacity(appeared ? 1 : 0)

                HStack(spacing: 44) {
                    ForEach(profiles.profiles) { profile in
                        ProfileTile(profile: profile) { onPick(profile) }
                    }
                }
                .padding(.top, 76)

                HStack(spacing: 14) {
                    Text(Config.serverName)
                    Text("·")
                    Text(APIClient.shared.usingDemo ? "demo library" : "connected")
                        .foregroundStyle(APIClient.shared.usingDemo ? Brand.amber : Brand.signal)
                    Text("·")
                    Text(Config.version)
                }
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.white.opacity(0.34))
                .padding(.top, 70)
                    .opacity(appeared ? 1 : 0)
            }
            .offset(y: appeared ? 0 : 12)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7).delay(0.05)) { appeared = true }
        }
    }
}

struct ProfileTile: View {
    var profile: Profile
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 22) {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(
                        LinearGradient(colors: [Color(hex: profile.tint).opacity(0.92),
                                                Color(hex: profile.tint).opacity(0.36)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 218, height: 218)
                    .overlay(
                        Text(profile.initial)
                            .font(.system(size: 96, weight: .bold))
                            .foregroundStyle(.black.opacity(0.72))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .strokeBorder(.white.opacity(0.14), lineWidth: 1)
                    )

                Text(profile.name)
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
            }
        }
        .buttonStyle(ProfileTileStyle())
    }
}

struct ProfileTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .scaleEffect(focused ? 1.08 : 1)
                .shadow(color: .black.opacity(focused ? 0.6 : 0.2),
                        radius: focused ? 40 : 12, y: 20)
                .overlay(
                    RoundedRectangle(cornerRadius: 32, style: .continuous)
                        .strokeBorder(focused ? .white : .clear, lineWidth: 4)
                        .padding(-7)
                )
                .animation(.spring(response: 0.32, dampingFraction: 0.78), value: focused)
        }
    }
}
