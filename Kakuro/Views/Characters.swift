import SwiftUI

/// Otto, the otter who runs the counter.
struct OttoView: View {
    enum Mood {
        case smile, think, cheer
    }

    var mood: Mood = .smile

    private static let fur = Color(uiColor: UIColor(hex: 0x8A5A3C))
    private static let furDark = Color(uiColor: UIColor(hex: 0x6E4428))
    private static let belly = Color(uiColor: UIColor(hex: 0xF1D7B0))
    private static let line = Color(uiColor: UIColor(hex: 0x2B1A10))
    private static let blush = Color(uiColor: UIColor(hex: 0xF29C8B))

    var body: some View {
        Canvas { context, size in
            // Drawn on a 120 x 140 grid.
            let scale = min(size.width / 120, size.height / 140)
            context.translateBy(x: (size.width - 120 * scale) / 2, y: (size.height - 140 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            let round = StrokeStyle(lineWidth: 12, lineCap: .round)

            var tail = Path()
            tail.move(to: CGPoint(x: 88, y: 120))
            tail.addQuadCurve(to: CGPoint(x: 110, y: 86), control: CGPoint(x: 116, y: 116))
            context.stroke(tail, with: .color(OttoView.furDark), style: round)

            var arms = Path()
            switch mood {
            case .smile:
                arms.move(to: CGPoint(x: 34, y: 96)); arms.addLine(to: CGPoint(x: 24, y: 116))
                arms.move(to: CGPoint(x: 86, y: 96)); arms.addLine(to: CGPoint(x: 96, y: 116))
            case .think:
                arms.move(to: CGPoint(x: 34, y: 96)); arms.addLine(to: CGPoint(x: 26, y: 118))
                arms.move(to: CGPoint(x: 86, y: 96)); arms.addLine(to: CGPoint(x: 76, y: 70))
            case .cheer:
                arms.move(to: CGPoint(x: 34, y: 92)); arms.addLine(to: CGPoint(x: 14, y: 62))
                arms.move(to: CGPoint(x: 86, y: 92)); arms.addLine(to: CGPoint(x: 106, y: 62))
            }
            context.stroke(arms, with: .color(OttoView.fur), style: round)

            context.fill(Path(ellipseIn: CGRect(x: 28, y: 70, width: 64, height: 68)), with: .color(OttoView.fur))
            context.fill(Path(ellipseIn: CGRect(x: 40, y: 84, width: 40, height: 48)), with: .color(OttoView.belly))
            // Apron with a pocket.
            context.fill(Path(roundedRect: CGRect(x: 40, y: 94, width: 40, height: 38), cornerRadius: 12), with: .color(Theme.coral))
            context.fill(Path(CGRect(x: 40, y: 94, width: 40, height: 14)), with: .color(Theme.coral))
            context.fill(Path(roundedRect: CGRect(x: 52, y: 106, width: 16, height: 12), cornerRadius: 3), with: .color(Theme.yellow))

            for x: CGFloat in [31, 89] {
                context.fill(Path(ellipseIn: CGRect(x: x - 9, y: 17, width: 18, height: 18)), with: .color(OttoView.fur))
                context.fill(Path(ellipseIn: CGRect(x: x - 4, y: 22, width: 8, height: 8)), with: .color(OttoView.furDark))
            }
            context.fill(Path(ellipseIn: CGRect(x: 25, y: 20, width: 70, height: 60)), with: .color(OttoView.fur))
            context.fill(Path(ellipseIn: CGRect(x: 36, y: 42, width: 48, height: 34)), with: .color(OttoView.belly))
            for x: CGFloat in [39, 81] {
                context.fill(Path(ellipseIn: CGRect(x: x - 5, y: 55, width: 10, height: 10)), with: .color(OttoView.blush))
            }

            switch mood {
            case .cheer:
                var eyes = Path()
                eyes.move(to: CGPoint(x: 42, y: 47))
                eyes.addQuadCurve(to: CGPoint(x: 52, y: 47), control: CGPoint(x: 47, y: 40))
                eyes.move(to: CGPoint(x: 68, y: 47))
                eyes.addQuadCurve(to: CGPoint(x: 78, y: 47), control: CGPoint(x: 73, y: 40))
                context.stroke(eyes, with: .color(OttoView.line), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            case .smile, .think:
                let y: CGFloat = mood == .think ? 45 : 46
                for x: CGFloat in [47, 73] {
                    context.fill(Path(ellipseIn: CGRect(x: x - 4.5, y: y - 4.5, width: 9, height: 9)), with: .color(OttoView.line))
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y - 3, width: 3, height: 3)), with: .color(.white))
                }
                if mood == .think {
                    var brows = Path()
                    brows.move(to: CGPoint(x: 40, y: 36)); brows.addLine(to: CGPoint(x: 52, y: 39))
                    brows.move(to: CGPoint(x: 80, y: 34)); brows.addLine(to: CGPoint(x: 68, y: 38))
                    context.stroke(brows, with: .color(OttoView.line), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }
            }

            context.fill(Path(ellipseIn: CGRect(x: 54, y: 49.5, width: 12, height: 9)), with: .color(OttoView.line))

            var mouth = Path()
            switch mood {
            case .smile:
                mouth.move(to: CGPoint(x: 53, y: 62))
                mouth.addQuadCurve(to: CGPoint(x: 67, y: 62), control: CGPoint(x: 60, y: 68))
                context.stroke(mouth, with: .color(OttoView.line), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            case .think:
                mouth.move(to: CGPoint(x: 55, y: 64)); mouth.addLine(to: CGPoint(x: 65, y: 64))
                context.stroke(mouth, with: .color(OttoView.line), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            case .cheer:
                mouth.move(to: CGPoint(x: 52, y: 62))
                mouth.addQuadCurve(to: CGPoint(x: 68, y: 62), control: CGPoint(x: 60, y: 73))
                mouth.closeSubpath()
                context.fill(mouth, with: .color(Color(uiColor: UIColor(hex: 0x7A2E1E))))
            }

            var whiskers = Path()
            whiskers.move(to: CGPoint(x: 30, y: 54)); whiskers.addLine(to: CGPoint(x: 18, y: 54))
            whiskers.move(to: CGPoint(x: 30, y: 60)); whiskers.addLine(to: CGPoint(x: 19, y: 64))
            whiskers.move(to: CGPoint(x: 90, y: 54)); whiskers.addLine(to: CGPoint(x: 102, y: 54))
            whiskers.move(to: CGPoint(x: 90, y: 60)); whiskers.addLine(to: CGPoint(x: 101, y: 64))
            context.stroke(whiskers, with: .color(OttoView.furDark), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
        .aspectRatio(120.0 / 140.0, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(Text("Otto the otter"))
    }
}

/// A guest waiting at the counter. Drawn inside the board's canvas.
enum Guest {
    enum Mood {
        /// Still waiting for plates.
        case hungry
        /// The plates add up to exactly what they wanted.
        case full
        /// Every plate is served and the total is wrong.
        case upset
    }

    static func draw(in context: inout GraphicsContext, center: CGPoint, radius r: CGFloat, fur: Color, mood: Mood) {
        let line = Color(uiColor: UIColor(hex: 0x2B1A10))
        for side: CGFloat in [-1, 1] {
            let ear = CGRect(x: center.x + side * 0.62 * r - 0.36 * r, y: center.y - 0.68 * r - 0.36 * r,
                             width: 0.72 * r, height: 0.72 * r)
            context.fill(Path(ellipseIn: ear), with: .color(fur))
        }
        context.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)), with: .color(fur))
        let stroke = StrokeStyle(lineWidth: max(1, r * 0.16), lineCap: .round)
        switch mood {
        case .full:
            var path = Path()
            for side: CGFloat in [-1, 1] {
                let x = center.x + side * 0.36 * r
                path.move(to: CGPoint(x: x - 0.16 * r, y: center.y - 0.12 * r))
                path.addQuadCurve(to: CGPoint(x: x + 0.16 * r, y: center.y - 0.12 * r),
                                  control: CGPoint(x: x, y: center.y - 0.36 * r))
            }
            path.move(to: CGPoint(x: center.x - 0.3 * r, y: center.y + 0.24 * r))
            path.addQuadCurve(to: CGPoint(x: center.x + 0.3 * r, y: center.y + 0.24 * r),
                              control: CGPoint(x: center.x, y: center.y + 0.6 * r))
            context.stroke(path, with: .color(line), style: stroke)
        case .hungry, .upset:
            for side: CGFloat in [-1, 1] {
                let eye = CGRect(x: center.x + side * 0.36 * r - 0.14 * r, y: center.y - 0.3 * r,
                                 width: 0.28 * r, height: 0.28 * r)
                context.fill(Path(ellipseIn: eye), with: .color(line))
            }
            if mood == .hungry {
                let mouth = CGRect(x: center.x - 0.18 * r, y: center.y + 0.2 * r, width: 0.36 * r, height: 0.28 * r)
                context.fill(Path(ellipseIn: mouth), with: .color(line))
            } else {
                var frown = Path()
                frown.move(to: CGPoint(x: center.x - 0.3 * r, y: center.y + 0.46 * r))
                frown.addQuadCurve(to: CGPoint(x: center.x + 0.3 * r, y: center.y + 0.46 * r),
                                   control: CGPoint(x: center.x, y: center.y + 0.14 * r))
                context.stroke(frown, with: .color(line), style: stroke)
            }
        }
    }
}

/// A regular's face with their accessory. Not joined yet: a plain shape with a question mark.
struct RegularFace: View {
    let regular: Regular
    var joined = true

    var body: some View {
        Canvas { context, size in
            let r = min(size.width, size.height) * 0.33
            let center = CGPoint(x: size.width / 2, y: size.height * 0.56)
            guard joined else {
                Guest.draw(in: &context, center: center, radius: r, fur: Theme.dim, mood: .full)
                let mark = Text("?").font(.system(size: r * 1.1, weight: .heavy, design: .rounded)).foregroundColor(Theme.soft)
                context.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)),
                             with: .color(Theme.dim))
                context.draw(mark, at: center)
                return
            }
            Guest.draw(in: &context, center: center, radius: r, fur: Theme.fur[regular.fur % Theme.fur.count], mood: .full)
            Guest.drawAccessory(regular.accessory, in: &context, center: center, radius: r)
        }
        .accessibilityHidden(true)
    }
}

extension Guest {
    static func drawAccessory(_ accessory: Regular.Accessory, in context: inout GraphicsContext,
                              center c: CGPoint, radius r: CGFloat) {
        let line = Color(uiColor: UIColor(hex: 0x2B1A10))
        func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: c.x + x - radius, y: c.y + y - radius, width: 2 * radius, height: 2 * radius))
        }
        /// The top half of a dome sitting on the head, for hats.
        func dome(radius: CGFloat, base: CGFloat) -> Path {
            var path = Path()
            path.addArc(center: CGPoint(x: c.x, y: c.y + base), radius: radius,
                        startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
            path.closeSubpath()
            return path
        }
        switch accessory {
        case .none:
            break
        case .glasses:
            let stroke = StrokeStyle(lineWidth: max(1, r * 0.1))
            for side: CGFloat in [-1, 1] {
                context.stroke(circle(side * 0.38 * r, -0.16 * r, 0.25 * r), with: .color(line), style: stroke)
            }
            var bridge = Path()
            bridge.move(to: CGPoint(x: c.x - 0.13 * r, y: c.y - 0.18 * r))
            bridge.addLine(to: CGPoint(x: c.x + 0.13 * r, y: c.y - 0.18 * r))
            context.stroke(bridge, with: .color(line), style: stroke)
        case .bow:
            for side: CGFloat in [-1, 1] {
                context.fill(circle(0.62 * r + side * 0.2 * r, -0.95 * r, 0.2 * r), with: .color(Theme.coral))
            }
            context.fill(circle(0.62 * r, -0.95 * r, 0.1 * r), with: .color(Theme.coralEdge))
        case .beanie:
            context.fill(dome(radius: 1.0 * r, base: -0.36 * r), with: .color(Theme.teal))
            context.fill(Path(roundedRect: CGRect(x: c.x - 1.04 * r, y: c.y - 0.52 * r, width: 2.08 * r, height: 0.24 * r),
                              cornerRadius: 0.1 * r), with: .color(Theme.tealEdge))
            context.fill(circle(0, -1.38 * r, 0.2 * r), with: .color(Theme.cream))
        case .flower:
            for index in 0..<5 {
                let angle = Double(index) * 2 * .pi / 5
                context.fill(circle(-0.62 * r + 0.18 * r * CGFloat(cos(angle)), -0.95 * r + 0.18 * r * CGFloat(sin(angle)), 0.13 * r),
                             with: .color(.white))
            }
            context.fill(circle(-0.62 * r, -0.95 * r, 0.1 * r), with: .color(Theme.yellow))
        case .scarf:
            context.fill(Path(roundedRect: CGRect(x: c.x - 0.8 * r, y: c.y + 0.72 * r, width: 1.6 * r, height: 0.34 * r),
                              cornerRadius: 0.17 * r), with: .color(Theme.coral))
            context.fill(Path(roundedRect: CGRect(x: c.x + 0.3 * r, y: c.y + 0.86 * r, width: 0.3 * r, height: 0.5 * r),
                              cornerRadius: 0.1 * r), with: .color(Theme.coralEdge))
        case .cap:
            context.fill(Path(ellipseIn: CGRect(x: c.x + 0.1 * r, y: c.y - 0.5 * r, width: 1.05 * r, height: 0.26 * r)),
                         with: .color(Theme.coralEdge))
            context.fill(dome(radius: 0.92 * r, base: -0.38 * r), with: .color(Theme.coral))
            context.fill(circle(0, -1.3 * r, 0.09 * r), with: .color(Theme.coralEdge))
        case .headphones:
            var band = Path()
            band.addArc(center: c, radius: 1.12 * r, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
            context.stroke(band, with: .color(Theme.dark), style: StrokeStyle(lineWidth: r * 0.16, lineCap: .round))
            for side: CGFloat in [-1, 1] {
                context.fill(Path(roundedRect: CGRect(x: c.x + side * 1.0 * r - 0.17 * r, y: c.y - 0.42 * r,
                                                      width: 0.34 * r, height: 0.6 * r), cornerRadius: 0.15 * r),
                             with: .color(Theme.teal))
            }
        case .crown:
            var crown = Path()
            let base = c.y - 0.86 * r
            crown.move(to: CGPoint(x: c.x - 0.55 * r, y: base))
            crown.addLine(to: CGPoint(x: c.x - 0.6 * r, y: base - 0.5 * r))
            crown.addLine(to: CGPoint(x: c.x - 0.28 * r, y: base - 0.24 * r))
            crown.addLine(to: CGPoint(x: c.x, y: base - 0.6 * r))
            crown.addLine(to: CGPoint(x: c.x + 0.28 * r, y: base - 0.24 * r))
            crown.addLine(to: CGPoint(x: c.x + 0.6 * r, y: base - 0.5 * r))
            crown.addLine(to: CGPoint(x: c.x + 0.55 * r, y: base))
            crown.closeSubpath()
            context.fill(crown, with: .color(Theme.yellow))
            context.stroke(crown, with: .color(Theme.yellowEdge), style: StrokeStyle(lineWidth: max(1, r * 0.06), lineJoin: .round))
        }
    }
}
