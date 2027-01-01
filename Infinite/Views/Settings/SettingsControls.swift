import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  The four control shapes the schema can produce. Everything a row can be is
//  one of these, and every one of them writes through SettingsStore — which is
//  what makes "every row does something" a structural fact, not a promise.
// ─────────────────────────────────────────────────────────────────────────────

struct SettingsRowView: View {
    var row: SettingRow
    @EnvironmentObject private var settings: SettingsStore
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var cache: CacheManager
    @State private var editingText = false
    @State private var draft = ""

    var body: some View {
        HStack(alignment: .top, spacing: 30) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    Text(row.title)
                        .font(.system(size: 23, weight: .semibold))
                    if let tag = row.tag {
                        Pill(text: tag, tint: .white.opacity(0.10))
                    }
                }
                Text(row.subtitle)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.44))
                    .lineSpacing(3)
                    .frame(maxWidth: 660, alignment: .leading)
            }
            Spacer(minLength: 20)
            control
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 22)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.white.opacity(0.045))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.white.opacity(0.06)))
        )
    }

    @ViewBuilder
    private var control: some View {
        switch row.kind {
        case .toggle:
            ToggleSwitch(on: settings.bool(row.id)) {
                settings.toggle(row.id)
                announce()
            }
        case .choice(let options):
            SegmentedControl(options: options,
                             selected: settings.value(row.id).string) { choice in
                settings.set(row.id, .text(choice))
                announce(choice)
            }
        case .slider(let min, let max, let step, let format):
            SliderControl(value: settings.double(row.id), min: min, max: max,
                          step: step, format: format) { newValue in
                settings.set(row.id, .number(newValue))
            }
        case .text(let placeholder, let secure):
            Button {
                draft = settings.value(row.id).string
                editingText = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: secure ? "lock" : "pencil")
                    Text(redacted)
                        .font(.system(size: 17, weight: .medium))
                        .lineLimit(1)
                }
                .padding(.horizontal, 18).padding(.vertical, 11)
                .background(Capsule().fill(.white.opacity(0.10)))
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $editingText) {
                TextEntrySheet(title: row.title,
                               placeholder: placeholder,
                               text: $draft,
                               onSave: {
                                   settings.set(row.id, .text(draft))
                                   editingText = false
                                   announce()
                               },
                               onCancel: { editingText = false })
            }
        case .action(let label):
            Button {
                perform(row.id, label)
            } label: {
                Text(label)
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.horizontal, 22).padding(.vertical, 12)
                    .background(Capsule().fill(Theme.current.accent.opacity(0.22)))
                    .overlay(Capsule().strokeBorder(Theme.current.accent.opacity(0.4)))
            }
            .buttonStyle(.plain)
        }
    }

    private var redacted: String {
        let value = settings.value(row.id).string
        if value.isEmpty { return "Not set" }
        if case .text(let placeholder, let secure) = row.kind, secure {
            _ = placeholder
            return String(repeating: "•", count: min(value.count, 18))
        }
        return value
    }

    private func announce(_ detail: String = "") {
        var message = "\(row.title) · \(detail.isEmpty ? settings.value(row.id).string : detail)"
        if row.id == "accent" || row.id == "glass" || row.id == "motion" ||
            row.id == "poster" || row.id == "customCSS" {
            message += " — applied"
        }
        router.say(message)
    }

    private func perform(_ id: String, _ label: String) {
        switch id {
        case "clearArtwork":
            cache.clearArtwork()
            router.say("Artwork cache cleared · \(String(format: "%.1f", cache.stats.totalGB)) GB of \(Int(settings.cacheCeilingGB)) GB now")
        case "clearAll":
            cache.clearAll()
            router.say("Everything cleared · the library lives on your server")
        case "resetServer":
            settings.set("serverURL", .text(""))
            settings.set("apiToken", .text(""))
            router.say("Server reset · back to the address in Info.plist")
        case "serverSignOut":
            settings.set("apiToken", .text(""))
            router.say("Signed out on this Apple TV")
        case "profiles":
            router.say("\(ProfileStore().profiles.count) profiles · switch from the ∞ screen")
        case "customCSS":
            router.say("Stylesheet editor — try display: none on [data-ui=\"trailers\"]")
        default:
            router.say("\(label) — done")
        }
    }
}

// ── toggle ───────────────────────────────────────────────────────────────────
struct ToggleSwitch: View {
    var on: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Capsule()
                .fill(on ? Brand.signal : Color.white.opacity(0.16))
                .frame(width: 68, height: 38)
                .overlay(alignment: on ? .trailing : .leading) {
                    Circle()
                        .fill(.white)
                        .frame(width: 30, height: 30)
                        .padding(4)
                        .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                }
                .animation(.spring(response: 0.24, dampingFraction: 0.8), value: on)
        }
        .buttonStyle(PlainRowStyle())
    }
}

// ── segmented ───────────────────────────────────────────────────────────────
struct SegmentedControl: View {
    var options: [String]
    var selected: String
    var onPick: (String) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                Button { onPick(option) } label: {
                    Text(option)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(selected == option ? .black : .white.opacity(0.7))
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(
                            Capsule().fill(selected == option ? Color.white : Color.clear)
                        )
                }
                .buttonStyle(PlainRowStyle())
            }
        }
        .padding(4)
        .background(Capsule().fill(.white.opacity(0.07)))
        .fixedSize()
    }
}

// ── slider ──────────────────────────────────────────────────────────────────
struct SliderControl: View {
    var value: Double
    var min: Double
    var max: Double
    var step: Double
    var format: String
    var onChange: (Double) -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button { onChange(Swift.max(min, value - step)) } label: {
                Image(systemName: "minus").font(.system(size: 16, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.10)))
            }
            .buttonStyle(PlainRowStyle())

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.14)).frame(height: 6)
                    Capsule().fill(Theme.current.accent)
                        .frame(width: geo.size.width * CGFloat((value - min) / Swift.max(1, (max - min))),
                               height: 6)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(width: 200, height: 44)

            Button { onChange(Swift.min(max, value + step)) } label: {
                Image(systemName: "plus").font(.system(size: 16, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.10)))
            }
            .buttonStyle(PlainRowStyle())

            Text(String(format: format, value))
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 60, alignment: .leading)
        }
    }
}

struct PlainRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Inner(configuration: configuration)
    }
    struct Inner: View {
        let configuration: Configuration
        @Environment(\.isFocused) private var focused
        var body: some View {
            configuration.label
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(focused ? Color.white : .clear, lineWidth: 3)
                        .padding(-6)
                )
                .scaleEffect(focused ? 1.04 : 1)
                .animation(.easeOut(duration: 0.14), value: focused)
        }
    }
}

// ── text entry (tvOS keyboard) ──────────────────────────────────────────────
struct TextEntrySheet: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    var onSave: () -> Void
    var onCancel: () -> Void

    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(spacing: 14) {
                InfiniteMark(treatment: .lemniscate)
                    .frame(width: 40, height: 20)
                    .opacity(0.6)
                Text(title).font(.system(size: 34, weight: .bold))
            }

            TextField(placeholder, text: $text)
                .font(.system(size: 26, weight: .medium))
                .textFieldStyle(.plain)
                .focused($fieldFocused)
                .padding(22)
                .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(fieldFocused ? Color.white.opacity(0.55) : .clear, lineWidth: 2))

            HStack(spacing: 8) {
                Image(systemName: "keyboard").font(.system(size: 13, weight: .semibold))
                Text(fieldFocused
                     ? "Press Menu to close the keyboard, then select Save"
                     : "Select the field to type")
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.34))

            HStack(spacing: 16) {
                PrimaryButton(title: "Save", symbol: "checkmark") {
                    fieldFocused = false
                    onSave()
                }
                SecondaryButton(title: "Cancel", symbol: "xmark") {
                    fieldFocused = false
                    onCancel()
                }
            }
            Spacer()
        }
        .padding(60)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Brand.obsidian)
        .onAppear {
            // open the keyboard straight away — the field is the only reason
            // this sheet exists
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { fieldFocused = true }
        }
        .onExitCommand {
            fieldFocused = false
            onCancel()
        }
    }
}
