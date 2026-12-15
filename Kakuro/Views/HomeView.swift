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
    @State private var openedDebug = false

    private var today: String { PackStore.dayString() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                levelCard
                dailyCard
                quickRow
                Button {
                    showHowTo = true
                } label: {
                    Label("How to play", systemImage: "questionmark.circle")
                        .font(Theme.body(16, weight: .medium))
                        .foregroundStyle(Theme.ink)
                }
                .buttonStyle(CardButtonStyle())
            }
            .padding(20)
        }
        .background(Theme.background.ignoresSafeArea())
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
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(progress).environmentObject(store)
        }
        .onAppear(perform: openDebugScreen)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Kakuro")
                    .font(Theme.title(40))
                    .foregroundStyle(Theme.ink)
                Text(summary)
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.inkSoft)
                    .padding(10)
            }
            .accessibilityLabel(Text("Settings"))
        }
    }

    private var summary: String {
        let solved = progress.state.solvedCount
        if solved == 0 { return String(localized: "Fill the grid so every run adds up.") }
        return String(localized: "\(solved) solved")
    }

    private var levelCard: some View {
        let number = progress.state.level
        let tier = PackStore.shared.tier(ofLevel: number)
        let inProgress = progress.saved(for: "L-\(number)") != nil
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Level \(number)")
                    .font(Theme.title(28))
                    .foregroundStyle(Theme.ink)
                if let tier {
                    Text(tier.label)
                        .font(Theme.body(15))
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            Button(inProgress ? String(localized: "Continue") : String(localized: "Play")) {
                open(.level(number))
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var dailyCard: some View {
        let done = progress.isDailyDone(today)
        let streak = progress.dailyStreak()
        return Button {
            open(.daily(today))
        } label: {
            HStack(spacing: 14) {
                Image(systemName: done ? "checkmark.seal.fill" : "calendar")
                    .font(.system(size: 26))
                    .foregroundStyle(done ? Theme.good : Theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily puzzle")
                        .font(Theme.body(18, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(done ? String(localized: "Done for today") : String(localized: "A new grid every day"))
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer()
                if streak > 0 {
                    Label("\(streak)", systemImage: "flame.fill")
                        .font(Theme.body(16, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .accessibilityLabel(Text("\(streak) day streak"))
                }
            }
        }
        .buttonStyle(CardButtonStyle())
    }

    private var quickRow: some View {
        HStack(spacing: 12) {
            Button {
                showHints = true
            } label: {
                Label("\(progress.state.hints) hints", systemImage: "lightbulb.fill")
                    .font(Theme.body(16, weight: .medium))
                    .foregroundStyle(Theme.ink)
            }
            .buttonStyle(CardButtonStyle())
            if !store.noAds {
                Button {
                    showNoAds = true
                } label: {
                    Label("Remove ads", systemImage: "nosign")
                        .font(Theme.body(16, weight: .medium))
                        .foregroundStyle(Theme.ink)
                }
                .buttonStyle(CardButtonStyle())
            }
        }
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
        case "hints": showHints = true
        case "noads": showNoAds = true
        case "howto": showHowTo = true
        case "settings": showSettings = true
        default: break
        }
    }
}

struct HowToView: View {
    @Environment(\.dismiss) private var dismiss

    private let rules: [(String, String)] = [
        ("1.circle.fill", "Fill every white cell with a digit from 1 to 9."),
        ("2.circle.fill", "The number in a dark cell is the sum of the white cells to its right or below it."),
        ("3.circle.fill", "A digit appears only once in each run. 4 in two cells is 1 + 3, never 2 + 2."),
        ("4.circle.fill", "Tap a cell to see which digit sets still fit its two runs."),
        ("lightbulb.fill", "Stuck? A hint fills one cell and tells you why it has to be that digit.")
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
