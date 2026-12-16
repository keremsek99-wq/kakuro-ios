import SwiftUI

/// One game to play: a ladder level or a day's puzzle.
enum GameMode: Equatable {
    case level(Int)
    case daily(String)
}

struct GameSession: Identifiable {
    let id = UUID()
    let mode: GameMode
    let puzzle: Puzzle
    let saved: Board.Saved?
    var demoSolved = false
}

struct HomeView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: Store

    let initialMode: DebugScreen?

    @State private var session: GameSession?
    @State private var showHowTo = false
    @State private var showHints = false
    @State private var showNoAds = false
    @State private var showSettings = false
    @State private var showRegulars = false
    @State private var openedDebug = false

    private var today: String { PackStore.dayString() }

    /// Where the street's stops sit, as fractions of the map. The third one is the current lunch.
    private static let stops: [CGPoint] = [
        CGPoint(x: 0.18, y: 0.92), CGPoint(x: 0.49, y: 0.81), CGPoint(x: 0.76, y: 0.67),
        CGPoint(x: 0.53, y: 0.52), CGPoint(x: 0.25, y: 0.40), CGPoint(x: 0.55, y: 0.28), CGPoint(x: 0.84, y: 0.19)
    ]

    var body: some View {
        VStack(spacing: 0) {
            street
            card
        }
        .background(Theme.sky.ignoresSafeArea())
        .fullScreenCover(item: $session) { session in
            GameView(session: session)
                .environmentObject(progress)
                .environmentObject(store)
        }
        .sheet(isPresented: $showHowTo) { HowToView() }
        .sheet(isPresented: $showHints) {
            HintShopView().environmentObject(progress).environmentObject(store)
        }
        .sheet(isPresented: $showNoAds) { NoAdsView().environmentObject(store) }
        .sheet(isPresented: $showRegulars) {
            RegularsView().environmentObject(progress)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(progress).environmentObject(store)
        }
        .onAppear(perform: openDebugScreen)
    }

    // MARK: - Street

    private var street: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let points = HomeView.stops.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
            let current = progress.state.level
            ZStack(alignment: .topLeading) {
                Canvas { context, canvas in
                    drawScenery(in: &context, size: canvas, road: points)
                }
                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    // Two lunches already served, the current one, then what comes next.
                    let number = current - 2 + index
                    if number >= 1 {
                        stop(number, current: current)
                            .position(x: point.x, y: point.y)
                    }
                }
                OttoView(mood: .smile)
                    .frame(width: 64)
                    .position(x: min(size.width - 36, points[2].x + 62), y: points[2].y - 34)
                header
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                regularsButton
                    .position(x: 66, y: 92)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Otto's Counter")
                    .font(Theme.title(30))
                    .foregroundStyle(Theme.dark)
                Text(summary)
                    .font(Theme.body(15, weight: .semibold))
                    .foregroundStyle(Theme.dark.opacity(0.75))
            }
            Spacer()
            if progress.dailyStreak() > 0 {
                Pill(text: "\(progress.dailyStreak())") {
                    Image(systemName: "flame.fill").foregroundStyle(Theme.coral)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(progress.dailyStreak()) day streak"))
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17))
                    .frame(width: 40, height: 38)
            }
            .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 19, depth: 4))
            .accessibilityLabel(Text("Settings"))
        }
    }

    private var regularsButton: some View {
        let joined = Regulars.joined(served: progress.state.solvedCount)
        return Button {
            showRegulars = true
        } label: {
            HStack(spacing: 4) {
                RegularFace(regular: joined.last ?? Regulars.all[0], joined: !joined.isEmpty)
                    .frame(width: 30, height: 30)
                Text("\(joined.count)/\(Regulars.all.count)")
                    .font(Theme.body(15, weight: .heavy).monospacedDigit())
                    .foregroundStyle(Theme.dark)
            }
            .padding(.leading, 6)
            .padding(.trailing, 12)
            .frame(height: 38)
        }
        .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 19, depth: 4))
        .accessibilityLabel(Text("Regulars, \(joined.count) of \(Regulars.all.count)"))
    }

    private var summary: String {
        let solved = progress.state.solvedCount
        if solved == 0 { return String(localized: "Harbor Street") }
        return String(localized: "Harbor Street · \(solved) lunches served")
    }

    @ViewBuilder
    private func stop(_ number: Int, current: Int) -> some View {
        if number < current {
            Button {
                open(.level(number))
            } label: {
                VStack(spacing: 1) {
                    Text("\(number)")
                        .font(Theme.title(19))
                    HStack(spacing: 1) {
                        ForEach(1...3, id: \.self) { index in
                            Image(systemName: "star.fill")
                                .font(.system(size: 7))
                                .foregroundStyle(index <= progress.stars(for: "L-\(number)") ? Theme.dark : Theme.yellowEdge.opacity(0.5))
                        }
                    }
                }
                .frame(width: 52, height: 52)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Theme.yellow, edge: Theme.yellowEdge, radius: 26))
            .accessibilityLabel(Text("Lunch \(number), served, \(progress.stars(for: "L-\(number)")) stars"))
        } else if number == current {
            Button {
                open(.level(number))
            } label: {
                Text("\(number)")
                    .font(Theme.title(26))
                    .frame(width: 66, height: 66)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Theme.coral, edge: Theme.coralEdge, text: .white, radius: 33, depth: 6))
            .background(Circle().fill(Color.white).frame(width: 78, height: 78).offset(y: -3))
            .accessibilityLabel(Text("Lunch \(number), play"))
        } else {
            Text("\(number)")
                .font(Theme.title(17))
                .foregroundStyle(Theme.soft)
                .frame(width: 46, height: 46)
                .background(Circle().fill(Color.white))
                .background(Circle().fill(Theme.creamEdge).offset(y: 4))
                .accessibilityLabel(Text("Lunch \(number), not open yet"))
        }
    }

    /// Hills, clouds, the road and a few stalls.
    private func drawScenery(in context: inout GraphicsContext, size: CGSize, road: [CGPoint]) {
        let w = size.width
        let h = size.height
        for cloud in [CGRect(x: 0.08 * w, y: 0.20 * h, width: 0.26 * w, height: 0.05 * h),
                      CGRect(x: 0.20 * w, y: 0.18 * h, width: 0.16 * w, height: 0.045 * h),
                      CGRect(x: 0.66 * w, y: 0.36 * h, width: 0.22 * w, height: 0.045 * h)] {
            context.fill(Path(ellipseIn: cloud), with: .color(.white))
        }
        var far = Path()
        far.move(to: CGPoint(x: 0, y: 0.50 * h))
        far.addQuadCurve(to: CGPoint(x: 0.56 * w, y: 0.48 * h), control: CGPoint(x: 0.28 * w, y: 0.36 * h))
        far.addQuadCurve(to: CGPoint(x: w, y: 0.44 * h), control: CGPoint(x: 0.80 * w, y: 0.58 * h))
        far.addLine(to: CGPoint(x: w, y: h))
        far.addLine(to: CGPoint(x: 0, y: h))
        far.closeSubpath()
        context.fill(far, with: .color(Theme.hillFar))
        var near = Path()
        near.move(to: CGPoint(x: 0, y: 0.72 * h))
        near.addQuadCurve(to: CGPoint(x: 0.6 * w, y: 0.72 * h), control: CGPoint(x: 0.3 * w, y: 0.62 * h))
        near.addQuadCurve(to: CGPoint(x: w, y: 0.70 * h), control: CGPoint(x: 0.82 * w, y: 0.80 * h))
        near.addLine(to: CGPoint(x: w, y: h))
        near.addLine(to: CGPoint(x: 0, y: h))
        near.closeSubpath()
        context.fill(near, with: .color(Theme.hillNear))

        var line = Path()
        line.addLines(road)
        let joined = StrokeStyle(lineWidth: 44, lineCap: .round, lineJoin: .round)
        context.stroke(line, with: .color(Theme.roadEdge), style: joined)
        context.stroke(line, with: .color(Theme.sand), style: StrokeStyle(lineWidth: 34, lineCap: .round, lineJoin: .round))
        context.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: [2, 14]))

        drawStall(in: &context, at: CGPoint(x: 0.05 * w, y: 0.74 * h), width: 0.17 * w, color: Theme.coral)
        drawStall(in: &context, at: CGPoint(x: 0.66 * w, y: 0.44 * h), width: 0.17 * w, color: Theme.teal)
        drawStall(in: &context, at: CGPoint(x: 0.04 * w, y: 0.40 * h), width: 0.15 * w, color: Theme.brown)
    }

    private func drawStall(in context: inout GraphicsContext, at origin: CGPoint, width: CGFloat, color: Color) {
        let stripe = width / 5
        let body = CGRect(x: origin.x + stripe * 0.4, y: origin.y + stripe * 1.2, width: width - stripe * 0.8, height: stripe * 2.4)
        context.fill(Path(roundedRect: body.offsetBy(dx: 0, dy: 4), cornerRadius: 6), with: .color(Theme.creamEdge))
        context.fill(Path(roundedRect: body, cornerRadius: 6), with: .color(Theme.cream))
        context.fill(Path(roundedRect: CGRect(x: origin.x, y: origin.y, width: width, height: stripe * 0.7), cornerRadius: 5), with: .color(color))
        for index in 0..<5 {
            let rect = CGRect(x: origin.x + CGFloat(index) * stripe, y: origin.y + stripe * 0.5, width: stripe, height: stripe * 1.1)
            let scallop = Path(roundedRect: rect, cornerRadius: stripe * 0.45)
            context.fill(scallop, with: .color(index % 2 == 0 ? color : Theme.cream))
        }
    }

    // MARK: - Card

    private var card: some View {
        let number = progress.state.level
        let puzzle = PackStore.shared.level(number)
        let inProgress = progress.saved(for: "L-\(number)") != nil
        return VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lunch \(number)")
                    .font(Theme.title(23))
                    .foregroundStyle(Theme.dark)
                Spacer()
                if let puzzle {
                    Text("\(puzzle.tier.label) · \(puzzle.rows - 1) × \(puzzle.cols - 1)")
                        .font(Theme.body(15, weight: .semibold))
                        .foregroundStyle(Theme.soft)
                }
            }
            Button(inProgress ? String(localized: "Back to the counter") : String(localized: "Open the counter")) {
                open(.level(number))
            }
            .buttonStyle(PrimaryButtonStyle())
            HStack(spacing: 10) {
                smallButton(progress.isDailyDone(today) ? "Daily done" : "Daily special",
                            progress.isDailyDone(today) ? "checkmark.seal.fill" : "star.fill") {
                    open(.daily(today))
                }
                smallButton("\(progress.state.hints) hints", "lightbulb.fill") {
                    showHints = true
                }
            }
            HStack(spacing: 22) {
                Button("How to play") { showHowTo = true }
                if !store.noAds {
                    Button("Remove ads") { showNoAds = true }
                }
            }
            .font(Theme.body(15, weight: .bold))
            .foregroundStyle(Theme.dark)
            .frame(height: 30)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(Theme.cream)
                .ignoresSafeArea(edges: .bottom)
        )
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(Theme.roadEdge)
                .offset(y: -5)
        )
    }

    private func smallButton(_ title: LocalizedStringKey, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.yellowEdge)
                Text(title)
                    .font(Theme.body(16, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 46)
        }
        .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 16, depth: 4))
    }

    private func open(_ mode: GameMode, demoSolved: Bool = false) {
        let puzzle: Puzzle?
        switch mode {
        case .level(let number): puzzle = PackStore.shared.level(number)
        case .daily(let day): puzzle = PackStore.shared.daily(day)
        }
        guard let puzzle else { return }
        session = GameSession(mode: mode, puzzle: puzzle, saved: progress.saved(for: puzzle.id),
                              demoSolved: demoSolved)
    }

    private func openDebugScreen() {
        guard let initialMode, !openedDebug else { return }
        openedDebug = true
        let level = initialMode.level ?? progress.state.level
        switch initialMode.name {
        case "level": open(.level(level))
        case "daily": open(.daily(today))
        case "solved": open(.level(level), demoSolved: true)
        case "daily-solved": open(.daily(today), demoSolved: true)
        case "hints": showHints = true
        case "noads": showNoAds = true
        case "howto": showHowTo = true
        case "settings": showSettings = true
        case "regulars": showRegulars = true
        default: break
        }
    }
}

struct HowToView: View {
    @Environment(\.dismiss) private var dismiss

    private let rules: [(String, String)] = [
        ("1.circle.fill", "Put a digit from 1 to 9 on every plate."),
        ("2.circle.fill", "Each guest wants the plates in front of them to add up to their number: across for the guest on the left, down for the guest above."),
        ("3.circle.fill", "No guest takes the same dish twice. 4 from two plates is 1 + 3, never 2 + 2."),
        ("4.circle.fill", "Tap a plate and Otto tells you what its two guests still need. Bright keys still fit."),
        ("hand.tap.fill", "Hold a plate to note every digit that still fits."),
        ("lightbulb.fill", "Stuck? A hint fills one plate and tells you why it has to be that digit.")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(rules, id: \.1) { rule in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: rule.0)
                                .font(.system(size: 22))
                                .foregroundStyle(Theme.accent)
                                .frame(width: 28)
                            Text(LocalizedStringKey(rule.1))
                                .font(Theme.body(17))
                                .foregroundStyle(Theme.ink)
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("How to play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
