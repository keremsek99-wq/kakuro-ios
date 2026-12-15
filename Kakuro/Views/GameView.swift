import SwiftUI
import Combine

struct GameView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    @State private var mode: GameMode
    @State private var board: Board
    @State private var seconds: Int
    @State private var selected: Int?
    @State private var notesMode = false
    @State private var hintMessage: String?
    @State private var hintsUsed = 0
    @State private var solved = false
    @State private var newBest = false
    @State private var showHints = false
    @State private var showNoAds = false
    @State private var offerNoAds = false

    private let demoSolved: Bool
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(session: GameSession) {
        _mode = State(initialValue: session.mode)
        _board = State(initialValue: Board(puzzle: session.puzzle, saved: session.saved))
        _seconds = State(initialValue: session.saved?.seconds ?? 0)
        demoSolved = session.demoSolved
    }

    /// The ladder position used for ad rules and analytics. Dailies count as the current level.
    private var levelNumber: Int {
        if case .level(let number) = mode { return number }
        return progress.state.level
    }

    private var title: String {
        switch mode {
        case .level(let number): return String(localized: "Level \(number)")
        case .daily: return String(localized: "Daily puzzle")
        }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 12) {
                topBar
                BoardView(board: board, selected: selected, showMistakes: progress.state.showMistakes) { cell in
                    selected = cell
                    hintMessage = nil
                }
                .padding(.horizontal, 12)
                helper
                Spacer(minLength: 0)
                actions
                keypad
            }
            .padding(.bottom, 8)
            if solved { solvedCard }
        }
        .onAppear(perform: start)
        .onDisappear { Ads.shared.gameOnScreen = false }
        .onReceive(ticker) { _ in
            guard scenePhase == .active, !solved, !showHints, !showNoAds else { return }
            seconds += 1
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active, !solved { progress.save(board, seconds: seconds) }
        }
        .sheet(isPresented: $showHints) {
            HintShopView().environmentObject(progress).environmentObject(store)
        }
        .sheet(isPresented: $showNoAds) { NoAdsView().environmentObject(store) }
    }

    // MARK: - Pieces

    private var topBar: some View {
        HStack {
            Button {
                if !solved { progress.save(board, seconds: seconds) }
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(10)
            }
            .accessibilityLabel(Text("Back"))
            Spacer()
            VStack(spacing: 0) {
                Text(title)
                    .font(Theme.body(17, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(board.puzzle.tier.label)
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer()
            Text(timeText(seconds))
                .font(Theme.body(16, weight: .medium).monospacedDigit())
                .foregroundStyle(Theme.inkSoft)
                .padding(.trailing, 14)
                .accessibilityLabel(Text("Time \(timeText(seconds))"))
        }
        .padding(.horizontal, 6)
    }

    /// The hint text, or the digit sets that still fit the selected cell's runs.
    private var helper: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let hintMessage {
                Label(hintMessage, systemImage: "lightbulb.fill")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let selected {
                ForEach(board.puzzle.runs(through: selected), id: \.self) { run in
                    comboRow(run)
                }
            } else {
                Text("Tap a cell to begin.")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .padding(.horizontal, 16)
    }

    private func comboRow(_ run: Run) -> some View {
        let combos = board.combos(for: run)
        let text: String
        if combos.isEmpty {
            text = String(localized: "nothing fits")
        } else if combos.count <= 4 {
            text = combos.map { $0.map(String.init).joined(separator: "+") }.joined(separator: "   ")
        } else {
            text = String(localized: "\(combos.count) ways")
        }
        return HStack(spacing: 8) {
            Image(systemName: run.across ? "arrow.right" : "arrow.down")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.accent)
            Text("\(run.sum)")
                .font(Theme.body(15, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Text(text)
                .font(Theme.body(15).monospacedDigit())
                .foregroundStyle(combos.isEmpty ? Theme.wrong : Theme.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            actionButton("Undo", "arrow.uturn.backward", active: false) {
                if let cell = board.undo() { selected = cell }
                changed()
            }
            .disabled(!board.canUndo || solved)
            actionButton("Erase", "eraser", active: false) {
                guard let selected else { return }
                board.erase(at: selected)
                changed()
            }
            .disabled(selected == nil || solved)
            actionButton("Notes", "pencil", active: notesMode) {
                notesMode.toggle()
            }
            actionButton("Hint · \(progress.state.hints)", "lightbulb", active: false, action: useHint)
                .disabled(solved)
        }
        .padding(.horizontal, 12)
    }

    private func actionButton(_ title: LocalizedStringKey, _ icon: String, active: Bool,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                Text(title)
                    .font(Theme.body(12, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(active ? Color.white : Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(active ? Theme.accent : Theme.paper,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var keypad: some View {
        HStack(spacing: 6) {
            ForEach(1...9, id: \.self) { digit in
                Button {
                    enter(digit)
                } label: {
                    Text("\(digit)")
                        .font(Theme.body(24, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(selected == nil || solved)
            }
        }
        .padding(.horizontal, 12)
    }

    private var solvedCard: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Theme.good)
                Text("Solved")
                    .font(Theme.title(30))
                    .foregroundStyle(Theme.ink)
                Text(newBest ? String(localized: "\(timeText(seconds)) · new best") : timeText(seconds))
                    .font(Theme.body(18, weight: .medium).monospacedDigit())
                    .foregroundStyle(Theme.inkSoft)
                if case .level(let number) = mode {
                    Button(String(localized: "Level \(number + 1)")) { next(after: number) }
                        .buttonStyle(PrimaryButtonStyle())
                }
                if offerNoAds, !store.noAds {
                    Button(store.removeAdsTitle) { showNoAds = true }
                        .font(Theme.body(16, weight: .medium))
                        .foregroundStyle(Theme.accent)
                }
                Button(String(localized: "Home")) { dismiss() }
                    .font(Theme.body(16, weight: .medium))
                    .foregroundStyle(Theme.inkSoft)
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(24)
        }
        .transition(.opacity)
    }

    // MARK: - Actions

    private func start() {
        Ads.shared.gameOnScreen = true
        Ads.shared.levelOpened(levelNumber, noAds: store.noAds)
        if board.isEmpty && seconds == 0 {
            Track.levelStarted(levelNumber, tier: board.puzzle.tier.rawValue)
        }
        #if DEBUG
        if demoSolved, !solved {
            seconds = 187
            solved = true
        }
        #endif
    }

    private func enter(_ digit: Int) {
        guard let selected, !solved else { return }
        hintMessage = nil
        if notesMode {
            board.toggleNote(digit, at: selected)
        } else {
            board.place(digit, at: selected)
        }
        changed()
    }

    private func changed() {
        if board.isSolved {
            finish()
        } else {
            progress.save(board, seconds: seconds)
        }
    }

    private func useHint() {
        guard !solved, let hint = board.hint(preferring: selected) else { return }
        guard progress.useHint() else {
            Track.hintsEmpty(level: levelNumber)
            showHints = true
            return
        }
        hintsUsed += 1
        Track.hintUsed(kind: "\(hint.kind)", level: levelNumber)
        board.apply(hint)
        selected = hint.cell
        hintMessage = message(for: hint)
        changed()
    }

    private func message(for hint: Hint) -> String {
        switch hint.kind {
        case .mistake:
            return String(localized: "That digit didn't fit here. The right one is \(hint.digit).")
        case .crossing:
            let parts = board.puzzle.runs(through: hint.cell).map { run in
                run.across
                    ? String(localized: "Across, \(run.cells.count) cells make \(run.sum).")
                    : String(localized: "Down, \(run.cells.count) cells make \(run.sum).")
            }
            return parts.joined(separator: " ") + " " + String(localized: "Only \(hint.digit) fits both.")
        case .logic:
            return String(localized: "The runs around this cell rule out every other digit. It has to be \(hint.digit).")
        }
    }

    private func finish() {
        let puzzle = board.puzzle
        switch mode {
        case .level(let number):
            newBest = progress.completeLevel(number, puzzle: puzzle, seconds: seconds)
            Track.levelCompleted(number, tier: puzzle.tier.rawValue, seconds: seconds, hints: hintsUsed)
        case .daily(let day):
            newBest = progress.completeDaily(day, puzzle: puzzle, seconds: seconds)
            Track.dailyCompleted(tier: puzzle.tier.rawValue, seconds: seconds, hints: hintsUsed,
                                 streak: progress.dailyStreak())
        }
        if NoAdsOffer.isDue, !store.noAds {
            offerNoAds = true
            NoAdsOffer.markOffered()
        }
        selected = nil
        withAnimation(.easeOut(duration: 0.25)) { solved = true }
    }

    private func next(after number: Int) {
        Ads.shared.interstitialThen(level: number, noAds: store.noAds) {
            guard let puzzle = PackStore.shared.level(number + 1) else {
                dismiss()
                return
            }
            mode = .level(number + 1)
            board = Board(puzzle: puzzle, saved: progress.saved(for: puzzle.id))
            seconds = progress.saved(for: puzzle.id)?.seconds ?? 0
            selected = nil
            notesMode = false
            hintMessage = nil
            hintsUsed = 0
            newBest = false
            offerNoAds = false
            solved = false
            Ads.shared.levelOpened(number + 1, noAds: store.noAds)
            Track.levelStarted(number + 1, tier: puzzle.tier.rawValue)
        }
    }
}
