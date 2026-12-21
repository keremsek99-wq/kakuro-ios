import SwiftUI

/// The same street path in four districts. The counter keeps its fittings across moves.
struct StreetArt: View {
    let block: Int
    let stars: Int
    let road: [CGPoint]
    let visitor: Regular?

    private var district: Int { block % 4 }
    private var stage: Int { Restaurant.stage(stars: stars) }
    private var accent: Color { [Theme.coral, Theme.teal, Theme.brown, Theme.coralEdge][district] }

    static func sky(block: Int) -> Color {
        let colors: [UInt32] = [0xBDE7F5, 0xFFE4AD, 0xC6ECE4, 0xD8D1FA]
        return Color(uiColor: UIColor(hex: colors[block % 4]))
    }

    var body: some View {
        GeometryReader { metrics in
            let w = metrics.size.width
            let h = metrics.size.height
            let width = min(w * 0.37, h * 0.41)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    landscape(in: &context, size: size)
                }
                stall
                    .frame(width: width, height: width * 0.78)
                    .position(x: w * 0.252, y: h * 0.625)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func landscape(in context: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height
        let hills: [(UInt32, UInt32)] = [(0x9BDEE0, 0x88CE96), (0xF2C570, 0xBDCE69),
                                        (0x9FC9BE, 0x6FB095), (0xAEA0D9, 0x8981C1)]
        let colors = hills[district]
        let far = Color(uiColor: UIColor(hex: colors.0))
        let near = Color(uiColor: UIColor(hex: colors.1))
        let sun = CGRect(x: w * 0.06, y: h * 0.05, width: 42, height: 42)
        context.fill(Path(ellipseIn: sun), with: .color(district == 3 ? Theme.cream : Theme.yellow))
        if district == 3 {
            context.fill(Path(ellipseIn: sun.offsetBy(dx: 11, dy: -6)), with: .color(Self.sky(block: block)))
        }
        for base: CGFloat in [0.41, 0.63] {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: base * h))
            path.addCurve(to: CGPoint(x: w, y: (base - 0.02) * h),
                          control1: CGPoint(x: w * 0.35, y: (base - 0.21) * h),
                          control2: CGPoint(x: w * 0.72, y: (base + 0.20) * h))
            path.addLine(to: CGPoint(x: w, y: h))
            path.addLine(to: CGPoint(x: 0, y: h))
            path.closeSubpath()
            context.fill(path, with: .color(base < 0.5 ? far : near))
        }
        let symbols = ["sailboat.fill", "leaf.fill", "tree.fill", "sparkles"]
        let detail = Image(systemName: symbols[district])
        for (x,y,s) in [(0.82,0.36,32.0), (0.91,0.38,20.0), (0.055,0.46,24.0), (0.92,0.83,22.0)] {
            var symbol = context.resolve(detail)
            symbol.shading = .color(district == 2 ? Theme.tealEdge : Theme.cream)
            let side = CGFloat(s)
            context.draw(symbol, in: CGRect(x: CGFloat(x) * w - side / 2, y: CGFloat(y) * h - side / 2,
                                            width: side, height: side))
        }
        var line = Path()
        line.addLines(road)
        context.stroke(line, with: .color(Theme.roadEdge), style: StrokeStyle(lineWidth: 42, lineCap: .round, lineJoin: .round))
        context.stroke(line, with: .color(Theme.sand), style: StrokeStyle(lineWidth: 34, lineCap: .round, lineJoin: .round))
        context.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: [2, 14]))
    }

    private var stall: some View {
        Canvas { context, size in
            let k = size.width / 120
            context.scaleBy(x: k, y: k)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color, _ r: CGFloat = 3) {
                let rect = CGRect(x: x, y: y, width: w, height: h)
                context.fill(Path(roundedRect: rect, cornerRadius: r), with: .color(color))
            }
            func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: Color) {
                let circle = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: circle), with: .color(color))
            }
            context.fill(Path(ellipseIn: CGRect(x: 2, y: 78, width: 116, height: 14)), with: .color(.black.opacity(0.13)))
            if stage >= 3 {
                box(16, 3, 12, 23, Theme.brown, 2)
                box(14, 1, 16, 5, Theme.brownEdge)
            }
            box(11, 21, 98, 64, Theme.brownEdge, 6)
            box(11, 19, 98, 63, Theme.cream, 6)
            box(18, 30, 84, 33, stage >= 6 ? Theme.brown : Theme.dark, 4)
            if stage >= 1 {
                for x: CGFloat in [24, 96] {
                    box(x - 1, 33, 2, 10, Theme.brown)
                    dot(x, 45, 4, Theme.yellow)
                }
            }
            if stage >= 5 {
                for x: CGFloat in [36, 48, 60, 72, 84] { dot(x, 39, 2, Theme.cream) }
            }
            if let visitor {
                let point = CGPoint(x: 60, y: 56)
                Guest.draw(in: &context, center: point, radius: 10, fur: Theme.fur[visitor.fur], mood: .full)
                Guest.drawAccessory(visitor.accessory, in: &context, center: point, radius: 10)
            }
            if stage >= 7 {
                for x: CGFloat in [34, 86] {
                    Guest.draw(in: &context, center: CGPoint(x: x, y: 56), radius: 8, fur: Theme.fur[x == 34 ? 1 : 2], mood: .full)
                }
            }
            box(14, 61, 92, 6, Theme.brown, 2)
            box(7, 16, 106, 10, accent, 5)
            for i in 0..<9 {
                let x = 7 + CGFloat(i) * 11.78
                box(x, 20, 11.78, 15, i.isMultiple(of: 2) ? accent : Theme.cream, 5)
            }
            if stage >= 2 {
                for x: CGFloat in [8, 112] {
                    box(x - 6, 73, 12, 11, Theme.coralEdge)
                    dot(x, 70, 7, Theme.tealEdge)
                    dot(x - 4, 67, 4, Theme.teal)
                    if stage >= 4 { dot(x + 2, 66, 3, Theme.yellow) }
                }
            }
            if stage >= 8 {
                box(37, 0, 46, 19, Theme.brownEdge, 5)
                box(37, -2, 46, 19, Theme.yellow, 5)
                context.draw(Text("OTTO").font(Theme.title(11)).foregroundColor(Theme.dark), at: CGPoint(x: 60, y: 7))
            }
            if stage >= 9 {
                for x: CGFloat in [37, 83] { dot(x, 7, 4, Theme.coral) }
            }
            for i in 0..<min(3, stage) { dot(48 + CGFloat(i) * 12, 74, 3.5, Theme.yellowEdge) }
        }
    }
}
