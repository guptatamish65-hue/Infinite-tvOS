import SwiftUI

struct SettingsScreen: View {
    @State private var section: SettingsSection = .appearance
    @Namespace private var sidebarScope
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var cache: CacheManager
    @EnvironmentObject private var css: CSSEngine
    @EnvironmentObject private var server: ServerMonitor
    @EnvironmentObject private var profiles: ProfileStore

    private var rows: [SettingRow] { SettingsSchema.all.filter { $0.section == section } }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            sidebar

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 16) {
                            InfiniteMark(treatment: .lemniscate)
                                .frame(width: 52, height: 26)
                                .opacity(0.9)
                            Text(section.rawValue)
                                .font(.system(size: 44, weight: .bold))
                        }
                        Text(section.blurb)
                            .font(.system(size: 17))
                            .foregroundStyle(.white.opacity(0.45))
                            .frame(maxWidth: 900, alignment: .leading)
                        HStack(spacing: 10) {
                            Circle().fill(Brand.signal).frame(width: 8, height: 8)
                            Text("\(SettingsSchema.all.count) rows · \(SettingsStore.wiredControlCount) live controls · every one of them changes something")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Brand.signal.opacity(0.9))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 11)
                            .fill(Brand.signal.opacity(0.10)))
                        .padding(.top, 6)
                    }
                    .padding(.bottom, 10)

                    switch section {
                    case .cache:     cacheMeter
                    case .presets:   presetGrids
                    case .theme:     cssEditor
                    case .server:    serverStatus
                    default:         EmptyView()
                    }

                    ForEach(rows) { row in
                        SettingsRowView(row: row)
                    }

                    if section == .presets {
                        Text("Cinema is the default for both surfaces. Changing your look here never changes what the next profile starts as — that is the “Default for new profiles” row above.")
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.35))
                            .frame(maxWidth: 820, alignment: .leading)
                            .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 56)
                .padding(.top, 132)
                .padding(.bottom, 120)
            }
            // switching section starts at the top of the new section
            .id(section.rawValue)
        }
    }

    // ── sidebar ──────────────────────────────────────────────────────────────
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 6) {
                Text("SETTINGS").font(.system(size: 12, weight: .heavy)).tracking(2.6)
                    .foregroundStyle(.white.opacity(0.35))
                Text(profiles.current?.name ?? "Profile")
                    .font(.system(size: 20, weight: .semibold))
            }
            .padding(.bottom, 18)
            .padding(.leading, 6)

            ForEach(SettingsSection.allCases) { item in
                Button { section = item } label: {
                    HStack(spacing: 14) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 16, weight: .medium))
                            .frame(width: 24)
                        Text(item.rawValue)
                            .font(.system(size: 17, weight: item == section ? .semibold : .regular))
                        Spacer()
                    }
                    .foregroundStyle(item == section ? .black : .white.opacity(0.72))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 11)
                            .fill(item == section ? Color.white : .clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(SidebarStyle())
                .prefersDefaultFocus(item == section, in: sidebarScope)
            }
            Spacer()
        }
        .focusScope(sidebarScope)
        .padding(.leading, 44)
        .padding(.top, 130)
        .frame(width: 340, alignment: .leading)
    }

    // ── cache meter ──────────────────────────────────────────────────────────
    private var cacheMeter: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("What is cached").font(.system(size: 26, weight: .bold))
                Spacer()
                Text("\(String(format: "%.1f", cache.stats.totalGB)) GB of \(Int(settings.cacheCeilingGB)) GB")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }

            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(segments) { segment in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(segment.colour)
                            .frame(width: max(0, geo.size.width *
                                              CGFloat(segment.value / max(settings.cacheCeilingGB, 0.1))))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 14)

            HStack(spacing: 26) {
                ForEach(segments) { segment in
                    HStack(spacing: 8) {
                        Circle().fill(segment.colour).frame(width: 9, height: 9)
                        Text("\(segment.id) \(String(format: "%.1f", segment.value)) GB")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }
                Spacer()
                Text(expiryLine)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .padding(26)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.07)))
        .padding(.bottom, 8)
    }

    private var segments: [CacheSegment] {
        [CacheSegment(id: "Backdrops", value: cache.stats.backdropsGB, colour: Brand.loopFrom),
         CacheSegment(id: "Posters", value: cache.stats.postersGB, colour: Brand.loopTo),
         CacheSegment(id: "Metadata", value: cache.stats.metadataGB, colour: Brand.signal),
         CacheSegment(id: "Subtitles", value: cache.stats.subtitlesGB, colour: Brand.amber)]
    }

    private var expiryLine: String {
        switch settings.string("ttl") {
        case "Forever": return "kept forever"
        default: return "expires in \(settings.string("ttl"))"
        }
    }

    // ── preset grids ─────────────────────────────────────────────────────────
    private var presetGrids: some View {
        VStack(alignment: .leading, spacing: 26) {
            presetRow(title: "Home screen look", key: "presetHome",
                      names: ["1 · Cinema", "2 · Gallery", "3 · Zine", "4 · Quiet", "5 · Bento"],
                      blurbs: ["Full-bleed rotating hero", "Poster wall and a side index",
                               "Split screen, editorial", "Typographic, monochrome",
                               "Modular tiles"])
            presetRow(title: "Title page look", key: "presetItem",
                      names: ["1 · Cinema", "2 · Split", "3 · Editorial", "4 · Timeline", "5 · Bento"],
                      blurbs: ["Backdrop hero, one column", "Poster and a sticky panel",
                               "Magazine columns, serif", "Episode-first story spine",
                               "Every block a glass module"])
        }
    }

    private func presetRow(title: String, key: String, names: [String], blurbs: [String]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(title).font(.system(size: 24, weight: .bold))
                Pill(text: "Default · Cinema", tint: .white.opacity(0.10))
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(names.indices, id: \.self) { index in
                        let name = names[index]
                        let selected = settings.string(key) == name
                        Button {
                            settings.set(key, .text(name))
                            router.say("\(title) · \(name) — applied to this profile")
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                PresetGlyph(index: index)
                                    .frame(width: 300, height: 168)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(selected ? Color.white : .clear, lineWidth: 3)
                                    )
                                    .overlay(alignment: .topLeading) {
                                        if selected {
                                            Text("CURRENT")
                                                .font(.system(size: 9, weight: .heavy)).tracking(1.2)
                                                .padding(.horizontal, 7).padding(.vertical, 4)
                                                .background(RoundedRectangle(cornerRadius: 5).fill(.black.opacity(0.7)))
                                                .padding(8)
                                        }
                                    }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(name).font(.system(size: 17, weight: .semibold))
                                    Text(blurbs[index])
                                        .font(.system(size: 13))
                                        .foregroundStyle(.white.opacity(0.42))
                                        .lineLimit(1)
                                }
                            }
                            .frame(width: 300, alignment: .leading)
                        }
                        .buttonStyle(CardButtonStyle(corner: 12, scale: 1.05))
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .padding(.bottom, 10)
    }

    // ── custom CSS ───────────────────────────────────────────────────────────
    private var cssEditor: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Stylesheet").font(.system(size: 26, weight: .bold))
                Spacer()
                Pill(text: "\(css.rules.count) rules parsed",
                     tint: css.rules.isEmpty ? Brand.alarm.opacity(0.2) : Brand.signal.opacity(0.2))
            }
            TextEditorBox(text: Binding(get: { css.source },
                                        set: { css.source = $0 }))
                .frame(height: 300)
            HStack(spacing: 16) {
                SecondaryButton(title: "Reset to sample", symbol: "arrow.counterclockwise") {
                    css.source = CSSEngine.defaultStylesheet
                    router.say("Stylesheet reset · \(css.rules.count) rules live")
                }
                SecondaryButton(title: "Hide trailers", symbol: "eye.slash") {
                    css.source += "\n[data-ui=\"trailers\"] { display: none; }"
                    router.say("Trailers hidden on the title page — open a title to see it")
                }
                SecondaryButton(title: "Reverse blocks", symbol: "arrow.up.arrow.down") {
                    css.source += "\n[data-ui=\"cast\"] { order: 1; }\n[data-ui=\"reviews\"] { order: 2; }"
                    router.say("Block order changed")
                }
            }
        }
        .padding(26)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.04)))
        .padding(.bottom, 10)
    }

    private var serverStatus: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Circle().fill(server.isReachable ? Brand.signal : Brand.amber)
                    .frame(width: 10, height: 10)
                Text(server.isReachable ? "Connected to \(server.config.name)" : "Using the bundled library")
                    .font(.system(size: 20, weight: .semibold))
                Spacer()
                Text("ETag \(server.config.etag.prefix(14))")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.4))
            }
            Text("Last request · \(APIClient.shared.lastStatus)")
                .font(.system(size: 15, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
            Text("A change on your server is picked up within a second — the ETag poll runs while this screen is open.")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(26)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(.white.opacity(0.05)))
        .padding(.bottom, 10)
    }
}

// ── a tiny wireframe of each preset, drawn from shapes ─────────────────────
struct PresetGlyph: View {
    var index: Int
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                LinearGradient(colors: [Brand.graphite, Brand.obsidian],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                switch index {
                case 0: // cinema
                    VStack(spacing: 6) {
                        Rectangle().fill(.white.opacity(0.16)).frame(height: h * 0.52)
                        HStack(spacing: 6) {
                            ForEach(0..<5) { _ in
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(.white.opacity(0.10))
                                    .frame(height: h * 0.24)
                            }
                        }
                    }
                    .padding(10)
                case 1: // gallery
                    HStack(spacing: 6) {
                        VStack(spacing: 6) {
                            ForEach(0..<3) { _ in
                                RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.10))
                            }
                        }
                        .frame(width: w * 0.22)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4),
                                  spacing: 6) {
                            ForEach(0..<8) { _ in
                                RoundedRectangle(cornerRadius: 2).fill(.white.opacity(0.13))
                            }
                        }
                    }
                    .padding(10)
                case 2: // zine
                    HStack(spacing: 6) {
                        Rectangle().fill(.white.opacity(0.18)).frame(width: w * 0.55)
                        VStack(alignment: .leading, spacing: 5) {
                            ForEach(0..<6) { i in
                                Capsule().fill(.white.opacity(i == 0 ? 0.22 : 0.10))
                                    .frame(height: i == 0 ? 8 : 5)
                                    .padding(.trailing, CGFloat(i) * 8)
                            }
                        }
                    }
                    .padding(10)
                case 3: // quiet
                    VStack(alignment: .leading, spacing: 8) {
                        Capsule().fill(.white.opacity(0.24)).frame(width: w * 0.4, height: 10)
                        Capsule().fill(.white.opacity(0.10)).frame(width: w * 0.6, height: 5)
                        Rectangle().fill(.white.opacity(0.14)).frame(height: h * 0.34)
                        Capsule().fill(.white.opacity(0.10)).frame(width: w * 0.5, height: 5)
                    }
                    .padding(12)
                default: // bento
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 4).fill(.white.opacity(0.16))
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.10))
                                RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.10))
                            }
                        }
                        HStack(spacing: 6) {
                            ForEach(0..<4) { _ in
                                RoundedRectangle(cornerRadius: 3).fill(.white.opacity(0.08))
                            }
                        }
                        .frame(height: h * 0.22)
                    }
                    .padding(10)
                }
            }
        }
    }
}

struct CacheSegment: Identifiable {
    var id: String
    var value: Double
    var colour: Color
}

struct SidebarStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .background(
                    RoundedRectangle(cornerRadius: 11)
                        .fill(focused ? Color.white.opacity(0.16) : .clear)
                )
                .animation(.easeOut(duration: 0.12), value: focused)
        }
    }
}

/// tvOS 16+ has a vertical TextField; that is the stylesheet box.
struct TextEditorBox: View {
    @Binding var text: String
    @FocusState private var editing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("", text: $text, axis: .vertical)
                .font(.system(size: 16, weight: .regular, design: .monospaced))
                .textFieldStyle(.plain)
                .focused($editing)
                .padding(18)
                .background(RoundedRectangle(cornerRadius: 12).fill(.black.opacity(0.35)))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(editing ? Color.white.opacity(0.5) : .white.opacity(0.09),
                                  lineWidth: editing ? 2 : 1))

            HStack(spacing: 10) {
                Image(systemName: "keyboard").font(.system(size: 12, weight: .semibold))
                Text(editing
                     ? "Editing · Menu closes the keyboard, then select Done"
                     : "\(text.split(separator: "\n").count) lines · select the box to edit")
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                Button { editing = false } label: {
                    Text("Done")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 16).padding(.vertical, 7)
                        .background(Capsule().fill(.white.opacity(editing ? 0.16 : 0.06)))
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(.white.opacity(0.34))
        }
    }
}
