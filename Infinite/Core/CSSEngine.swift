import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Custom CSS for the title page.
//
//  SwiftUI is not a browser, so this is an honest, declared subset of the
//  AIOStreams stylesheet language: the same selector shapes, the declarations
//  that make sense on a television, applied to the very same data-ui ids the
//  mockup exposed. Anything unrecognised is kept in the file untouched so a
//  stylesheet written for the web version still round-trips.
//
//      [data-ui="trailers"] { order: 9; }
//      [data-ui="episodes"] { order: 2; }
//      [data-ui="ratings-graph"] { display: none; }
//      #review-card { border-radius: 4px; opacity: .9 }
//      .score-chip { background-color: #9FE6B0; color: #0B0B0D }
//
//  Supported: display, order, opacity, color, background-color, border-radius,
//  padding, margin-top, margin-bottom, font-size, scale, filter: blur(…).
// ─────────────────────────────────────────────────────────────────────────────

struct BlockStyle {
    var hidden = false
    var order: Int? = nil
    var opacity: Double = 1
    var foreground: Color? = nil
    var background: Color? = nil
    var radius: Double? = nil
    var padding: Double? = nil
    var marginTop: Double? = nil
    var marginBottom: Double? = nil
    var fontSize: Double? = nil
    var scale: Double? = nil
    var blur: Double = 0
}

struct CSSRule {
    enum Selector: Equatable {
        case all
        case dataUI(String)
        case cssClass(String)
        case id(String)
    }
    var selector: Selector
    var declarations: [String: String]
    var order: Int
}

final class CSSEngine: ObservableObject {
    static let shared = CSSEngine()

    @Published var source: String = CSSEngine.defaultStylesheet {
        didSet { rebuild(); persist() }
    }
    @Published private(set) var rules: [CSSRule] = []

    private let key = "infinite.customcss.v1"

    init() {
        if let saved = UserDefaults.standard.string(forKey: key), !saved.isEmpty {
            source = saved
        }
        rebuild()
    }

    private func persist() { UserDefaults.standard.set(source, forKey: key) }

    private func rebuild() {
        rules = CSSEngine.parse(source)
    }

    func style(for id: String, classes: [String] = []) -> BlockStyle {
        var style = BlockStyle()
        guard SettingsStore.s.bool("cssEnabled") else { return style }
        for rule in rules {
            let matches: Bool
            switch rule.selector {
            case .all: matches = true
            case .dataUI(let v): matches = (v == id)
            case .cssClass(let v): matches = classes.contains(v)
            case .id(let v): matches = (v == id)
            }
            guard matches else { continue }
            let d = rule.declarations
            if let v = d["display"], v.replacingOccurrences(of: " ", with: "") == "none" { style.hidden = true }
            if let v = d["order"], let n = Int(v) { style.order = n }
            if let v = d["opacity"], let n = Double(v) { style.opacity = n }
            if let v = d["color"] { style.foreground = Color(css: v) }
            if let v = d["background-color"] { style.background = Color(css: v) }
            if let v = d["background"] { style.background = Color(css: v) }
            if let v = d["border-radius"], let n = CSSEngine.points(v) { style.radius = n }
            if let v = d["padding"], let n = CSSEngine.points(v) { style.padding = n }
            if let v = d["margin-top"], let n = CSSEngine.points(v) { style.marginTop = n }
            if let v = d["margin-bottom"], let n = CSSEngine.points(v) { style.marginBottom = n }
            if let v = d["font-size"], let n = CSSEngine.points(v) { style.fontSize = n }
            if let v = d["scale"], let n = Double(v) { style.scale = n }
            if let v = d["filter"] {
                if let r = v.range(of: "blur("), let close = v[r.upperBound...].firstIndex(of: ")") {
                    let inner = String(v[r.upperBound..<close])
                    if let n = CSSEngine.points(inner) { style.blur = n }
                }
            }
        }
        return style
    }

    static func points(_ raw: String) -> Double? {
        var s = raw.replacingOccurrences(of: " ", with: "")
        if s.hasSuffix("px") { s.removeLast(2) }
        if s.hasSuffix("pt") { s.removeLast(2) }
        if s.hasSuffix("%") { s.removeLast(); return (Double(s) ?? 0) / 100 }
        if s.hasSuffix("em") { s.removeLast(2); return (Double(s) ?? 1) * 16 }
        return Double(s)
    }

    // ── a very small CSS parser ──────────────────────────────────────────────
    static func parse(_ text: String) -> [CSSRule] {
        var out: [CSSRule] = []
        var cleaned = text
        while let start = cleaned.range(of: "/*"),
              let end = cleaned.range(of: "*/", range: start.upperBound..<cleaned.endIndex) {
            cleaned.removeSubrange(start.lowerBound..<end.upperBound)
        }
        var index = 0
        for block in cleaned.split(separator: "}") {
            guard let brace = block.firstIndex(of: "{"),
                  let selector = parseSelector(String(block[block.startIndex..<brace])),
                  parseDeclarations(String(block[block.index(after: brace)...])).isEmpty == false
            else { continue }
            out.append(CSSRule(selector: selector,
                               declarations: parseDeclarations(String(block[block.index(after: brace)...])),
                               order: index))
            index += 1
        }
        return out
    }

    static func parseSelector(_ raw: String) -> CSSRule.Selector? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        // take the last simple selector of a compound ("body .x" → ".x")
        let piece = s.split(separator: " ").last.map(String.init) ?? s
        if piece == "*" { return .all }
        if piece.hasPrefix("[data-ui=") {
            let inner = piece.dropFirst("[data-ui=".count).dropLast()
            let v = inner.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            return .dataUI(v)
        }
        if piece.hasPrefix(".") { return .cssClass(String(piece.dropFirst())) }
        if piece.hasPrefix("#") { return .id(String(piece.dropFirst())) }
        return nil
    }

    static func parseDeclarations(_ raw: String) -> [String: String] {
        var out: [String: String] = [:]
        for decl in raw.split(separator: ";") {
            let parts = decl.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let key = parts[0].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let value = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty { out[key] = value }
        }
        return out
    }

    static let defaultStylesheet = """
    /* Title page — written in AIOStreams' CSS language. Everything here is live. */
    [data-ui="trailers"] { order: 9; }
    [data-ui="episode-graph"] { display: none; }
    [data-ui="score-strip"] { background-color: #0E0E12; border-radius: 12px; }
    #review-card { border-radius: 4px; opacity: .92 }
    .synopsis { font-size: 26px }
    """
}

extension Color {
    init(css: String) {
        let s = css.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { self.init(hex: String(s.dropFirst())) }
        else if s.hasPrefix("rgba") || s.hasPrefix("rgb") {
            let nums = s.drop { $0 != "(" }.dropFirst().dropLast()
                .split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            if nums.count >= 3 {
                self.init(.sRGB, red: nums[0] / 255, green: nums[1] / 255,
                          blue: nums[2] / 255, opacity: nums.count > 3 ? nums[3] : 1)
            } else { self = .white }
        } else { self = .white }
    }
}

/// Wraps any title-page block so CSS can hide it, re-tint it, inset it or blur it.
struct CSSBlock<Content: View>: View {
    var id: String
    var classes: [String] = []
    @ObservedObject private var css = CSSEngine.shared
    @ViewBuilder var content: () -> Content

    var body: some View {
        let style = css.style(for: id, classes: classes)
        if !style.hidden {
            content()
                .opacity(style.opacity)
                .foregroundStyle(style.foreground ?? .white)
                .background(style.background ?? .clear)
                .clipShape(RoundedRectangle(cornerRadius: style.radius ?? 0, style: .continuous))
                .padding(style.padding ?? 0)
                .padding(.top, style.marginTop ?? 0)
                .padding(.bottom, style.marginBottom ?? 0)
                .scaleEffect(style.scale ?? 1)
                .blur(radius: style.blur)
        }
    }
}
