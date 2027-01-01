import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Theme — the tokens from the brand sheet, plus everything the settings drive.
// ─────────────────────────────────────────────────────────────────────────────

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: Double
        if s.count == 8 {
            r = Double((v >> 24) & 0xFF) / 255
            g = Double((v >> 16) & 0xFF) / 255
            b = Double((v >> 8) & 0xFF) / 255
            a = Double(v & 0xFF) / 255
        } else {
            r = Double((v >> 16) & 0xFF) / 255
            g = Double((v >> 8) & 0xFF) / 255
            b = Double(v & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

enum Brand {
    static let obsidian  = Color(hex: "0B0B0D")
    static let ink       = Color.white
    static let graphite  = Color(hex: "17171B")
    static let loopFrom  = Color(hex: "C08BFF")
    static let loopTo    = Color(hex: "6FD6E8")
    static let amber     = Color(hex: "FFB259")
    static let signal    = Color(hex: "9FE6B0")
    static let alarm     = Color(hex: "FF6B6B")
    static let porcelain = Color(hex: "F2F2F4")

    static func accent(_ name: String) -> Color {
        switch name {
        case "Loop":      return loopFrom
        case "Signal":    return signal
        case "Alarm":     return alarm
        case "Porcelain": return porcelain
        default:          return amber
        }
    }

    /// A deterministic tint per title, used for ambient artwork colour and for
    /// the placeholder behind artwork that has not loaded yet.
    static func tint(for seed: String) -> Color {
        var h: UInt64 = 5381
        for b in seed.utf8 { h = (h &* 33) &+ UInt64(b) }
        let hue = Double(h % 360) / 360
        return Color(hue: hue, saturation: 0.32, brightness: 0.55)
    }
}

struct Theme {
    var accent: Color
    var glass: String
    var motion: String
    var posterSize: String
    var cardRatings: Bool
    var spoilers: Bool
    var ambient: Double
    var posterWidth: CGFloat
    var corner: CGFloat

    static var current: Theme {
        let s = SettingsStore.s
        let width: CGFloat
        switch s.posterSize {
        case "Small":  width = 196
        case "Large":  width = 300
        default:       width = 244
        }
        return Theme(accent: Brand.accent(s.accentChoice),
                     glass: s.glassChoice,
                     motion: s.motionChoice,
                     posterSize: s.posterSize,
                     cardRatings: s.bool("cardRatings"),
                     spoilers: s.bool("spoilers"),
                     ambient: s.ambientStrength,
                     posterWidth: width,
                     corner: CGFloat(s.double("cornerRadius")))
    }

    /// The material behind every panel. "Liquid" is the heaviest.
    var panelMaterial: Material {
        switch glass {
        case "Clear":  return .ultraThinMaterial
        case "Liquid": return .thickMaterial
        default:       return .regularMaterial
        }
    }

    var animationsEnabled: Bool { motion != "Reduced" }
    var focusLift: Bool { motion == "Full" }
}

// ── focus-aware card chrome ──────────────────────────────────────────────────

struct FocusableCard<Content: View>: View {
    var corner: CGFloat = 18
    var scale: CGFloat = 1.06
    var action: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        Button(action: action) { content() }
            .buttonStyle(CardButtonStyle(corner: corner, scale: scale))
    }
}

struct CardButtonStyle: ButtonStyle {
    var corner: CGFloat
    var scale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration, corner: corner, scale: scale)
    }

    struct Inner: View {
        let configuration: Configuration
        var corner: CGFloat
        var scale: CGFloat
        @Environment(\.isFocused) private var focused
        @EnvironmentObject private var settings: SettingsStore

        private var theme: Theme { Theme.current }

        var body: some View {
            configuration.label
                .scaleEffect(focused && theme.focusLift ? scale : 1)
                .shadow(color: .black.opacity(focused ? 0.55 : 0.25),
                        radius: focused ? 34 : 12, y: focused ? 20 : 8)
                .overlay(
                    RoundedRectangle(cornerRadius: corner + 4, style: .continuous)
                        .strokeBorder(focused ? Color.white.opacity(0.92) : .clear, lineWidth: 3)
                )
                .animation(.easeOut(duration: 0.16), value: focused)
                .animation(.easeOut(duration: 0.16), value: settings.values.count)
                .opacity(configuration.isPressed ? 0.85 : 1)
        }
    }
}

// ── small shared chrome ──────────────────────────────────────────────────────

struct Pill: View {
    var text: String
    var tint: Color = .white.opacity(0.14)
    var foreground: Color = .white

    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Capsule().fill(tint))
            .fixedSize()
    }
}

struct SectionTitle: View {
    var text: String
    var trailing: String?
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(settings.string("sectionTitles") == "Tracked caps" ? text.uppercased() : text)
                .font(.system(size: settings.string("sectionTitles") == "Tracked caps" ? 24 : 30,
                              weight: .bold))
                .tracking(settings.string("sectionTitles") == "Tracked caps" ? 3.2 : 0)
            Spacer()
            if let trailing {
                Text(trailing).font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
        .padding(.horizontal, 80)
    }
}

/// Ambient page background: the focused title tints the whole screen.
struct AmbientBackground: View {
    var colours: [Color]
    var seed: String
    @EnvironmentObject private var settings: SettingsStore

    var body: some View {
        ZStack {
            Brand.obsidian
            let strength = settings.ambientStrength
            let style = settings.string("pageBackground")
            if style == "Solid" {
                Brand.obsidian
            } else if style == "Gradient" {
                LinearGradient(colors: colours.isEmpty ? [Brand.graphite, Brand.obsidian] : colours,
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .opacity(0.55 * strength)
                    .blur(radius: 60)
            } else {
                GeometryReader { geo in
                    ZStack {
                        RadialGradient(colors: [(colours.first ?? Brand.tint(for: seed)).opacity(0.55 * strength),
                                                Brand.obsidian],
                                       center: .init(x: 0.22, y: 0.18),
                                       startRadius: 10,
                                       endRadius: geo.size.width * 0.95)
                        RadialGradient(colors: [(colours.last ?? Brand.tint(for: seed)).opacity(0.30 * strength),
                                                .clear],
                                       center: .init(x: 0.86, y: 0.10),
                                       startRadius: 10,
                                       endRadius: geo.size.width * 0.7)
                    }
                }
                .blur(radius: 40)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.9), value: seed)
    }
}

enum Metrics {
    static let sidePad: CGFloat = 80
    static let railSpacing: CGFloat = 28
    static let heroTitleSize: CGFloat = 96
    static let tvWidth: CGFloat = 1920
    static let tvHeight: CGFloat = 1080
}
