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
    @State private var showWorkshop = false
    @State private var showArchive = false
    @State private var archiveSelection: Int?
    @State private var openedDebug = false

    private var today: String { PackStore.dayString() }
    private var block: Int { Restaurant.block(progress.state.level) }

    /// Where the street's stops sit, as fractions of the map. The third one is the current lunch.
    private static let stops: [CGPoint] = [
        CGPoint(x: 0.18, y: 0.89), CGPoint(x: 0.49, y: 0.81), CGPoint(x: 0.75, y: 0.64),
        CGPoint(x: 0.52, y: 0.45), CGPoint(x: 0.25, y: 0.31), CGPoint(x: 0.55, y: 0.19), CGPoint(x: 0.84, y: 0.09)
    ]

    var body: some View {
        VStack(spacing: 0) {
            header.padding(.horizontal, 18).padding(.top, 6)
            HStack(spacing: 10) {
                regularsButton
                archiveButton
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 9)
            street
            TimelineView(.everyMinute) { _ in card }
        }
        .background(StreetArt.sky(block: block).ignoresSafeArea())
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
        .sheet(isPresented: $showWorkshop) {
            CounterWorkshop().environmentObject(progress)
        }
        .sheet(isPresented: $showArchive, onDismiss: playArchiveSelection) {
            LunchArchive { number in
                archiveSelection = number
                showArchive = false
            }
            .environmentObject(progress)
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
                StreetArt(block: block, road: points)
                CounterPin(block: block, stars: progress.totalStars,
                           visitor: Regulars.joined(served: progress.state.solvedCount).last,
                           mapSize: size) { showWorkshop = true }
                    .position(x: size.width * 0.22, y: size.height * 0.60)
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
                    .allowsHitTesting(false)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Otto's Counter")
                    .font(Theme.title(30))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                    .foregroundStyle(Theme.dark)
                Text(summary)
                    .font(Theme.body(15, weight: .semibold))
                    .foregroundStyle(Theme.dark.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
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

    private var archiveButton: some View {
        Button {
            showArchive = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundStyle(Theme.tealEdge)
                Text("Archive")
                Image(systemName: "star.fill")
                    .foregroundStyle(Theme.yellowEdge)
                Text("\(progress.totalStars)")
                    .monospacedDigit()
            }
            .font(Theme.body(15, weight: .heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 12)
            .frame(height: 38)
        }
        .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 19, depth: 4))
        .accessibilityLabel(Text("Archive"))
        .accessibilityValue(Text("\(progress.totalStars) stars"))
    }

    private var summary: String {
        let number = progress.state.level
        return "\(Restaurant.street(number))  ·  \(block * Restaurant.blockSize + 1)–\((block + 1) * Restaurant.blockSize)"
    }

    private func playArchiveSelection() {
        defer { archiveSelection = nil }
        if let number = archiveSelection, (1...max(1, progress.state.level)).contains(number) {
            open(.level(number))
        }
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

    // MARK: - Card

    private var card: some View {
        let number = progress.state.level
        let puzzle = progress.levelPuzzle(number)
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
                dailyButton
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

    @ViewBuilder
    private var dailyButton: some View {
        let day = today
        let done = progress.isDailyDone(day)
        if let puzzle = PackStore.shared.daily(day), progress.state.keepsakes[day] == nil,
           let order = RegularOrder.make(day: day, puzzle: puzzle, served: progress.state.solvedCount) {
            Button {
                open(.daily(today))
            } label: {
                HStack(spacing: 4) {
                    RegularFace(regular: order.guest).frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(done ? String(localized: "Retry order") : String(localized: "Daily special"))
                            .font(Theme.body(15, weight: .bold))
                        Text(verbatim: "\(order.guest.name)  \(order.run.across ? "→" : "↓") \(order.run.sum)")
                            .font(Theme.body(13, weight: .bold))
                            .foregroundStyle(Theme.tealEdge)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 46)
            }
            .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 16, depth: 4))
            .accessibilityLabel(Text(done ? String(localized: "Retry order") : String(localized: "Daily special")))
            .accessibilityValue(Text(order.label))
        } else {
            smallButton(done ? "Daily done" : "Daily special", done ? "checkmark.seal.fill" : "star.fill") {
                open(.daily(today))
            }
        }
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
        case .level(let number): puzzle = progress.levelPuzzle(number)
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
        case "archive": showArchive = true
        case "workshop": showWorkshop = true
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
