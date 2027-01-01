import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Launch.
//
//  The ring draws, the mark comes up inside it, the wordmark settles, a 2.2 s bar
//  creeps to the right, and a hard cap at 2.7 s hands over to the profile picker
//  whether or not the server has answered. Nobody waits for a spinner on a TV.
// ─────────────────────────────────────────────────────────────────────────────

struct LaunchView: View {
    var onFinish: () -> Void

    @EnvironmentObject private var settings: SettingsStore
    @State private var ring: CGFloat = 0
    @State private var markOpacity: Double = 0
    @State private var wordmark: Double = 0
    @State private var bar: CGFloat = 0

    private var reduced: Bool { settings.motionChoice == "Reduced" }

    var body: some View {
        ZStack {
            Brand.obsidian.ignoresSafeArea()

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .trim(from: 0, to: ring)
                        .stroke(Color.white.opacity(0.92),
                                style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 168, height: 168)

                    InfiniteMark(treatment: .thread)
                        .frame(width: 104, height: 52)
                        .opacity(markOpacity)
                }
                .padding(.bottom, 46)

                Text("INFINITE")
                    .font(.system(size: 44, weight: .semibold))
                    .tracking(22)
                    .foregroundStyle(.white)
                    .opacity(wordmark)

                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.white.opacity(0.16))
                    .frame(width: 240, height: 3)
                    .overlay(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(Color.white.opacity(0.9))
                            .frame(width: 240 * bar, height: 3)
                    }
                    .padding(.top, 54)
                    .opacity(wordmark)
            }
        }
        .task { await run() }
    }

    private func run() async {
        if reduced {
            ring = 1; markOpacity = 1; wordmark = 1; bar = 1
            try? await Task.sleep(nanoseconds: 900_000_000)
            onFinish()
            return
        }
        withAnimation(.easeOut(duration: 0.9)) { ring = 1 }
        try? await Task.sleep(nanoseconds: 420_000_000)
        withAnimation(.easeInOut(duration: 0.5)) { markOpacity = 1 }
        try? await Task.sleep(nanoseconds: 260_000_000)
        withAnimation(.easeOut(duration: 0.45)) { wordmark = 1 }
        withAnimation(.easeInOut(duration: 2.2)) { bar = 1 }
        // hard cap — the animation never decides when the app opens
        try? await Task.sleep(nanoseconds: 2_700_000_000)
        onFinish()
    }
}
