import SwiftUI

extension Color {
    init(hex: UInt32) { self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    static let sun = Color(hex: 0xFFE08F), peach = Color(hex: 0xFFC3A0), rose = Color(hex: 0xFF9FBD)
    static let ink = Color(hex: 0x45132F), soft = Color(hex: 0x7A3A58), card = Color(hex: 0xFFF9F0)
    static let hot = Color(hex: 0xC21D5E), hotShade = Color(hex: 0x8C0F40), line = Color(hex: 0xEEC4B4), blush = Color(hex: 0xFFE3D3)
    static let good = Color(hex: 0x1D6B4F), bad = Color(hex: 0xA3241C)
}

extension Font {
    static func title(_ size: CGFloat) -> Font { .custom("Shrikhand-Regular", size: size, relativeTo: .largeTitle) }
}

struct Backdrop: View {
    var body: some View {
        LinearGradient(stops: [.init(color: .sun, location: 0), .init(color: .peach, location: 0.48), .init(color: .rose, location: 1)],
                       startPoint: UnitPoint(x: 0.35, y: 0), endPoint: UnitPoint(x: 0.65, y: 1)).ignoresSafeArea()
    }
}

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(.headline) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(18)
        .background(Color.card, in: .rect(cornerRadius: 22))
    }
}

/// A chunky button that presses down.
struct Chunky: ButtonStyle {
    var face = Color.hot, edge = Color.hotShade
    var leading = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.title3.bold()).foregroundStyle(.white)
            .frame(maxWidth: .infinity, alignment: leading ? .leading : .center).padding(.vertical, 15).padding(.horizontal, 20)
            .background(face, in: .rect(cornerRadius: 17)).offset(y: c.isPressed ? 4 : 0)
            .background(edge.opacity(enabled ? 1 : 0), in: .rect(cornerRadius: 17).offset(y: 5))
            .padding(.bottom, 5).opacity(enabled ? 1 : 0.5)
    }
}
struct Plain: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.headline).foregroundStyle(Color.ink).frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, 14)
            .background(c.isPressed ? .white : Color.card, in: .rect(cornerRadius: 15))
    }
}
struct Chip: ButtonStyle {
    var on = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.callout.weight(.semibold)).foregroundStyle(on ? .white : Color.ink).padding(.horizontal, 15).frame(minHeight: 44)
            .background(on ? Color.ink : .white, in: .capsule).overlay(Capsule().stroke(on ? Color.ink : .line, lineWidth: 2)).opacity(c.isPressed ? 0.7 : 1)
    }
}

/// Lays chips out in rows, wrapping as needed.
struct Flow: Layout {
    var gap: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let r = place(subviews, width: proposal.width ?? 320)
        return CGSize(width: proposal.width ?? 320, height: r.height)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, place(subviews, width: b.width).points) { v.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) }
    }
    private func place(_ views: Subviews, width: CGFloat) -> (points: [CGPoint], height: CGFloat) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, out: [CGPoint] = []
        for v in views {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += row + gap; row = 0 }
            out.append(CGPoint(x: x, y: y)); x += s.width + gap; row = max(row, s.height)
        }
        return (out, y + row)
    }
}

/// The spinning record. Whatever is passed in sits still on its label.
struct Record<Label: View>: View {
    var spinning = true
    @ViewBuilder var label: Label
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(Color(hex: 0xD9617F).opacity(0.45)).offset(y: d * 0.017)
                TimelineView(.animation(paused: !spinning || still)) { t in
                    disc(d).rotationEffect(.degrees(t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.4) / 3.4 * 360))
                }
                label
            }
            .frame(width: d, height: d).position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
    private func disc(_ d: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.ink)
            ForEach(0..<6) { i in Circle().stroke(Color(hex: 0x6B2A4D), lineWidth: 1).padding(d * (0.04 + 0.042 * Double(i))) }
            ForEach([215.0, 35.0], id: \.self) { a in
                Path { p in
                    let c = CGPoint(x: d / 2, y: d / 2)
                    p.move(to: c); p.addArc(center: c, radius: d * 0.47, startAngle: .degrees(a), endAngle: .degrees(a + 24), clockwise: false); p.closeSubpath()
                }.fill(.white.opacity(0.1))
            }
            Circle().fill(LinearGradient(colors: [.sun, Color(hex: 0xFF8DB2)], startPoint: .topLeading, endPoint: .bottomTrailing)).padding(d * 0.3)
            Circle().fill(Color.hot).frame(width: d * 0.026).offset(y: -d * 0.165)
        }
    }
}
