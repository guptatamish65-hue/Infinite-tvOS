import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  The Infinite mark.
//
//  One lemniscate on a 64 × 32 grid, drawn as a single stroked path. Six
//  treatments share the grid so the lockup never moves between them. The stroke
//  widens as the mark shrinks — 3 → 3.4 → 4 → 5 units — so its optical weight is
//  constant at 16 px and at 2320 px.
// ─────────────────────────────────────────────────────────────────────────────

struct LemniscateShape: Shape {
    func path(in rect: CGRect) -> Path {
        // authored box: 64 × 32
        let sx = rect.width / 64
        let sy = rect.height / 32
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: p(32, 16))
        path.addCurve(to: p(17, 6), control1: p(27, 8), control2: p(22, 6))
        path.addArc(center: p(17, 16), radius: 10 * sx, startAngle: .degrees(-90),
                    endAngle: .degrees(90), clockwise: true)
        path.addCurve(to: p(32, 16), control1: p(22, 26), control2: p(27, 24))
        path.addCurve(to: p(47, 6), control1: p(37, 8), control2: p(42, 6))
        path.addArc(center: p(47, 16), radius: 10 * sx, startAngle: .degrees(-90),
                    endAngle: .degrees(90), clockwise: false)
        path.addCurve(to: p(32, 16), control1: p(42, 26), control2: p(37, 24))
        path.closeSubpath()
        return path
    }
}

struct InfiniteMark: View {
    enum Treatment {
        case lemniscate, loop, interlock, thread, open, aperture
    }

    var treatment: Treatment = .lemniscate
    var tint: Color? = nil
    /// explicit stroke in points; nil = the optical ramp below
    var lineWidth: CGFloat? = nil

    private func ramp(_ h: CGFloat) -> CGFloat {
        // 3 units of a 32-unit box = 0.094 · height, clamped to the optical ramp
        let raw = h * 0.094
        if h <= 20 { return max(raw, 2.6) }
        if h <= 64 { return max(raw, 3.4) }
        return raw
    }

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            let w = lineWidth ?? ramp(h)
            let colour = tint ?? Brand.ink
            ZStack {
                switch treatment {
                case .lemniscate:
                    LemniscateShape()
                        .stroke(colour, style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
                case .loop:
                    LemniscateShape()
                        .stroke(LinearGradient(colors: [Brand.loopFrom, Brand.loopTo],
                                               startPoint: .leading, endPoint: .trailing),
                                style: StrokeStyle(lineWidth: w, lineCap: .round))
                    Circle().fill(colour).frame(width: w * 1.5, height: w * 1.5)
                case .interlock:
                    HStack(spacing: -geo.size.height * 0.06) {
                        Circle().strokeBorder(colour, lineWidth: w * 0.9)
                        Circle().strokeBorder(colour.opacity(0.9), lineWidth: w * 0.9)
                    }
                    .padding(.horizontal, geo.size.width * 0.13)
                case .thread:
                    LemniscateShape()
                        .stroke(colour.opacity(0.38), style: StrokeStyle(lineWidth: w * 2.4, lineCap: .round))
                    LemniscateShape()
                        .stroke(colour, style: StrokeStyle(lineWidth: w * 0.55, lineCap: .round))
                case .open:
                    LemniscateShape()
                        .trim(from: 0.035, to: 0.465)
                        .stroke(colour, style: StrokeStyle(lineWidth: w, lineCap: .round))
                    LemniscateShape()
                        .trim(from: 0.535, to: 0.965)
                        .stroke(colour, style: StrokeStyle(lineWidth: w, lineCap: .round))
                case .aperture:
                    LemniscateShape()
                        .stroke(colour, style: StrokeStyle(lineWidth: w, lineCap: .butt,
                                                           dash: [w * 6, w * 2.6]))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// Mark + wordmark, the lockup from the brand sheet.
struct InfiniteLockup: View {
    enum Size { case large, medium, small, nav
        var height: CGFloat {
            switch self {
            case .large: return 96
            case .medium: return 56
            case .small: return 34
            case .nav: return 26
            }
        }
        var tracking: CGFloat {
            switch self {
            case .large: return 0.34 * 96 * 0.55
            case .medium: return 8
            default: return 4.6
            }
        }
    }

    var size: Size = .medium
    var treatment: InfiniteMark.Treatment = .lemniscate
    var colour: Color = Brand.ink

    var body: some View {
        HStack(spacing: size == .large ? 30 : 14) {
            InfiniteMark(treatment: treatment, tint: colour)
                .frame(width: size.height * 2, height: size.height)
            if size != .small {
                Text("INFINITE")
                    .font(.system(size: size.height * (size == .large ? 0.52 : 0.46),
                                  weight: .semibold))
                    .tracking(size.tracking)
                    .foregroundStyle(colour)
            }
        }
        .fixedSize()
    }
}
