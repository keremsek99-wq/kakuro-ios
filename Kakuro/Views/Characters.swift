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
