import SwiftUI
import Combine
import StoreKit

struct GameView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview

    @State private var mode: GameMode
    @State private var board: Board
    @State private var seconds: Int
    @State private var selected: Int?
    @State private var notesMode = false
    @State private var hintMessage: String?
    @State private var dailyOrder: RegularOrder?
    @State private var orderWon = false
    @State private var stageUp = false
    @State private var openingNext = false
    @State private var appeared = false
    @State private var isReplay = false
    private var hintsUsed: Int { demoSolved ? 1 : board.hintsUsed }
    private var slips: Int { board.slips }
    private var isDaily: Bool {
        if case .daily = mode { return true }
        return false
    }

    private var canEnter: Bool {
        guard !solved, let selected, board.isEditable(selected) else { return false }
        return !notesMode || board.values[selected] == 0
    }
    @State private var solved = false
    @State private var newBest = false
    @State private var showHints = false
    @State private var pendingHint: Hint?
    @State private var showPreview = false
    @State private var showNoAds = false
    @State private var offerNoAds = false
    /// Otto cheers for a moment when a guest is served.
    @State private var cheering = false
    @State private var pulse: BoardPulse?
    /// Stars shown so far on the solved card; they arrive one by one.
    @State private var starsShown = 0
    /// The day's special was finished for the first time just now.
    @State private var dailyReward = false
    /// The solved card offers the evening nudge (first daily special only).
    @State private var offerReminder = false
    @State private var reminderSet = false
    /// A guest who got a usual seat with this lunch.
    @State private var newRegular: Regular?

    @State private var demoSolved: Bool
    @State private var attemptID = UUID()
    @State private var previousStars = 0
    @State private var showWorkshop = false

    private var result: ServiceResult {
        ServiceResult(hints: hintsUsed, slips: slips, previousStars: previousStars)
    }
    private var missedOrder: Bool { dailyOrder != nil && !orderWon }
    private var canRetry: Bool {
        result.retryAllowed(mode: mode, today: PackStore.dayString(), orderMissed: missedOrder)
    }
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(session: GameSession) {
        _mode = State(initialValue: session.mode)
        _board = State(initialValue: Board(puzzle: session.puzzle, saved: session.saved))
        _seconds = State(initialValue: session.saved?.seconds ?? 0)
        _demoSolved = State(initialValue: session.demoSolved)
    }

    /// Only the ad preload policy uses the current ladder position for a daily.
    private var levelNumber: Int {
        if case .level(let number) = mode { return number }
        return progress.state.level
    }

    private var title: String {
        switch mode {
        case .level(let number): return String(localized: "Lunch \(number)")
        case .daily: return String(localized: "Daily special")
        }
    }

    private var earnedStars: Int { ProgressStore.stars(hints: hintsUsed, slips: slips) }

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 0) {
                Awning()
                VStack(spacing: 10) {
                    topBar
                    ottoRow
                    if let dailyOrder {
                        OrderRibbon(order: dailyOrder, board: board) { cell, message in
                            if let cell {
                                selected = cell
                                notesMode = false
                                bounce([cell])
                            }
                            hintMessage = message
                            AccessibilityNotification.Announcement(message).post()
                        }
                    }
                    BoardView(board: board, selected: selected, showMistakes: progress.state.showMistakes,
                              onTap: { cell in
                                  if selected != cell { Feedback.selected() }
                                  selected = cell
                                  hintMessage = nil
                              },
                              onHold: autoNotes,
                              pulse: pulse, orderCells: Set(dailyOrder?.run.cells ?? []))
                    .padding(.horizontal, board.puzzle.cols >= 8 ? 6 : 12)
                    .padding(.top, board.puzzle.cols >= 8 ? 10 : 14)
                    .padding(.bottom, board.puzzle.cols >= 8 ? 8 : 12)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.teal))
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.tealEdge).offset(y: 6))
                    .padding(.bottom, 6)
                    // The next lunch slides in from the right as the last one leaves.
                    .id(board.puzzle.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                    Spacer(minLength: 0)
                    // The choice takes the keypad's place, so the board and the plate stay in view.
                    VStack(spacing: 10) {
                        actions
                        keypad
                    }
                    .opacity(choosingHint ? 0 : 1)
                    .allowsHitTesting(!choosingHint)
                    .accessibilityHidden(choosingHint)
                    .overlay(alignment: .bottom) {
                        if choosingHint, let hint = pendingHint {
                            hintChoice(hint)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.32, dampingFraction: 0.86), value: choosingHint)
                }
                .padding(.horizontal, board.puzzle.cols >= 8 ? 10 : 18)
                .padding(.top, 8)
                .padding(.bottom, 8)
            }
            .accessibilityHidden(solved)
            .allowsHitTesting(!solved)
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
        .onChange(of: selected) { _, cell in
            // Picking another plate means the player is going their own way.
            if showPreview, cell != pendingHint?.cell { showPreview = false }
        }
        .sheet(isPresented: $showHints, onDismiss: {
            Track.hintShopClosed(replenished: progress.state.hints > 0, daily: isDaily)
        }) {
            HintShopView().environmentObject(progress).environmentObject(store)
        }
        .sheet(isPresented: $showWorkshop) {
            CounterWorkshop().environmentObject(progress)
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
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 44, height: 38)
            }
            .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 19, depth: 4))
            .accessibilityLabel(Text("Back"))
            Spacer()
            VStack(spacing: 0) {
                Text(title)
                    .font(Theme.title(19))
                    .foregroundStyle(Theme.cream)
                Text(board.puzzle.tier.label)
                    .font(Theme.body(13, weight: .semibold))
                    .foregroundStyle(Theme.sand)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.brown))
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.brownEdge).offset(y: 4))
            .padding(.bottom, 4)
            Spacer()
            Pill(text: timeText(seconds)) { EmptyView() }
                .accessibilityLabel(Text("Time \(timeText(seconds))"))
        }
    }

    /// Otto and what he has to say: a hint, or what the guests of the selected plate still want.
    private var ottoPortrait: some View {
        OttoView(mood: cheering ? .cheer : (selected == nil && hintMessage == nil ? .smile : .think))
            .frame(width: 62)
    }

    private var ottoRow: some View {
        HStack(alignment: .bottom, spacing: 6) {
            if isDaily {
                ottoPortrait
            } else {
                Button(action: askOtto) {
                    ottoPortrait
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "questionmark.circle.fill")
                                .font(.system(size: 21, weight: .bold))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Theme.tealEdge)
                                .background(Circle().fill(Color.white).padding(-1))
                                .offset(x: 3, y: -2)
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Ask Otto"))
                .accessibilityHint(Text("Find a next step without spending a hint."))
            }
            VStack(alignment: .leading, spacing: 3) {
                if let hintMessage {
                    Text(hintMessage)
                        .font(Theme.body(15, weight: .semibold))
                        .foregroundStyle(Theme.dark)
                        .fixedSize(horizontal: false, vertical: true)
                } else if let selected {
                    ForEach(board.puzzle.runs(through: selected), id: \.self) { run in
                        runLine(run)
                    }
                } else if notesMode {
                    Text("Notes on. Hold a plate to note every digit that still fits.")
                        .font(Theme.body(15, weight: .semibold))
                        .foregroundStyle(Theme.dark)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Tap a plate. Every guest wants an exact total, and never the same dish twice.")
                        .font(Theme.body(15, weight: .semibold))
                        .foregroundStyle(Theme.dark)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 4,
                                               bottomTrailingRadius: 16, topTrailingRadius: 16).fill(Color.white))
            .background(UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 4,
                                               bottomTrailingRadius: 16, topTrailingRadius: 16)
                .fill(Theme.creamEdge).offset(y: 4))
            .padding(.bottom, 12)
        }
        .padding(.bottom, -18)
        .zIndex(1)
    }

    private func runLine(_ run: Run) -> some View {
        let combos = board.combos(for: run)
        let left = board.remaining(run)
        let status: String
        let started = run.cells.contains { board.values[$0] != 0 }
        if board.isSatisfied(run) {
            status = String(localized: "full!")
        } else if !started {
            status = String(localized: "\(run.cells.count) plates")
        } else if left < 0 {
            status = String(localized: "too much")
        } else if combos.isEmpty {
            status = String(localized: "no match")
        } else {
            status = String(localized: "\(left) to go")
        }
        let ways: String
        if combos.isEmpty || board.isSatisfied(run) {
            ways = ""
        } else if combos.count <= 3 {
            ways = combos.map { $0.map(String.init).joined(separator: "+") }.joined(separator: "  ")
        } else {
            ways = String(localized: "\(combos.count) ways")
        }
        return HStack(spacing: 6) {
            Image(systemName: run.across ? "arrow.right" : "arrow.down")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(Theme.coral)
            Text("\(run.sum)")
                .font(Theme.body(16, weight: .heavy))
                .foregroundStyle(Theme.dark)
            Text(status)
                .font(Theme.body(15, weight: .bold))
                .foregroundStyle(left < 0 || combos.isEmpty ? Theme.wrong : Theme.coralEdge)
            Text(ways)
                .font(Theme.body(14, weight: .semibold).monospacedDigit())
                .foregroundStyle(Theme.soft)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        HStack(spacing: 10) {
            actionButton("Undo", "arrow.uturn.backward") {
                hintMessage = nil
                if let cell = board.undo() { selected = cell }
                changed()
            }
            .disabled(!board.canUndo || solved)
            actionButton("Erase", "eraser") {
                guard let selected else { return }
                hintMessage = nil
                board.erase(at: selected)
                changed()
            }
            .disabled(solved || !(selected.map { board.isEditable($0) && (board.notes[$0] != 0 || board.values[$0] != 0) } ?? false))
            actionButton("Hint", "lightbulb", action: previewHint)
                .overlay(alignment: .topTrailing) {
                    Text("\(progress.state.hints)")
                        .font(Theme.body(13, weight: .heavy))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 22, minHeight: 22)
                        .background(Capsule().fill(Theme.coral))
                        .offset(x: 4, y: -6)
                        .accessibilityLabel(Text("\(progress.state.hints) hints left"))
                }
                .disabled(solved)
        }
    }

    private func actionButton(_ title: LocalizedStringKey, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                Text(title)
                    .font(Theme.body(15, weight: .bold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 42)
        }
        .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 21, depth: 4))
    }

    /// Digits the selected plate can still take are bright; the rest are dimmed, never locked.
    private var keypad: some View {
        let fitting: Set<Int>? = selected.map { board.fittingDigits(at: $0) }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(1...9, id: \.self) { digit in
                let bright = fitting?.contains(digit) ?? true
                Button {
                    enter(digit)
                } label: {
                    Text("\(digit)")
                        .font(Theme.title(27))
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                }
                .buttonStyle(ChunkyButtonStyle(fill: bright ? Theme.yellow : Theme.dim,
                                               edge: bright ? Theme.yellowEdge : Theme.dimEdge,
                                               text: bright ? Theme.dark : Theme.soft, radius: 14))
                .disabled(!canEnter)
                .opacity(canEnter || selected == nil ? 1 : 0.52)
                .accessibilityValue(Text(bright ? "" : String(localized: "Doesn't fit")))
            }
            Button {
                notesMode.toggle()
                hintMessage = notesMode ? String(localized: "Notes on. Hold a plate to note every digit that still fits.") : nil
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 20, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(ChunkyButtonStyle(fill: notesMode ? Theme.coral : .white,
                                           edge: notesMode ? Theme.coralEdge : Theme.creamEdge,
                                           text: notesMode ? .white : Theme.dark, radius: 14))
            .accessibilityLabel(Text(notesMode ? String(localized: "Notes on") : String(localized: "Notes off")))
        }
    }

    private var solvedCard: some View {
        ZStack {
            Theme.teal.ignoresSafeArea()
            Confetti().ignoresSafeArea()
            GeometryReader { space in
                ScrollView {
                    resultContents
                        .padding(.horizontal, 22)
                        .padding(.vertical, 16)
                        .frame(maxWidth: .infinity, minHeight: space.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .transition(.opacity)
    }

    private var resultContents: some View {
        VStack(spacing: 0) {
            OttoView(mood: .cheer)
                .frame(width: isDaily ? 92 : 118)
                .zIndex(1)
            VStack(spacing: 12) {
                Text("Everyone's full!")
                    .font(Theme.title(32))
                    .foregroundStyle(Theme.dark)
                    .multilineTextAlignment(.center)
                ServiceRewards(result: result, starsShown: starsShown)
                if dailyReward {
                    Label(String(localized: "+\(ProgressStore.dailyRewardHints) hint for today's special"), systemImage: "lightbulb.fill")
                        .font(Theme.body(15, weight: .bold))
                        .foregroundStyle(Theme.dark)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.yellow))
                }
                HStack(spacing: 8) {
                    stat(timeText(seconds), newBest ? "new best" : "time")
                    stat("\(hintsUsed)", "hints")
                    stat("\(slips)", "slips")
                }
                if case .daily(let day) = mode {
                    dailyResult(day: day)
                }
                if let newRegular {
                    NewRegularBanner(regular: newRegular)
                }
                if !isDaily || stageUp {
                    CounterReward(stars: progress.totalStars, stageUp: stageUp,
                                  added: result.added) { showWorkshop = true }
                }
                if case .level(let number) = mode {
                    Button(String(localized: "Next lunch · \(number + 1)")) { next(after: number) }
                        .buttonStyle(PrimaryButtonStyle())
                        .disabled(openingNext)
                }
                if case .daily(let day) = mode, day == PackStore.dayString() {
                    if missedOrder {
                        Button("Retry order", action: retry)
                            .buttonStyle(PrimaryButtonStyle())
                        Button("Today's leaderboard") { GameCenter.shared.showDailyBoard() }
                            .font(Theme.body(16, weight: .bold))
                            .foregroundStyle(Theme.tealEdge)
                    } else {
                        Button("Today's leaderboard") { GameCenter.shared.showDailyBoard() }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                }
                if canRetry && !missedOrder {
                    Button(action: retry) {
                        Label("Try for three stars", systemImage: "arrow.clockwise")
                            .font(Theme.body(16, weight: .bold))
                            .foregroundStyle(Theme.tealEdge)
                            .frame(minHeight: 40)
                    }
                    .disabled(openingNext)
                }
                if reminderSet {
                    Label(String(localized: "Otto will nudge you tomorrow evening if the special is still waiting."),
                          systemImage: "bell.fill")
                        .font(Theme.body(14, weight: .semibold))
                        .foregroundStyle(Theme.soft)
                        .multilineTextAlignment(.center)
                } else if offerReminder {
                    Button {
                        askForReminder()
                    } label: {
                        Label(String(localized: "Remind me tomorrow"), systemImage: "bell")
                    }
                    .font(Theme.body(16, weight: .bold))
                    .foregroundStyle(Theme.coralEdge)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }
                if offerNoAds, !store.noAds {
                    Button(store.removeAdsTitle) { showNoAds = true }
                        .font(Theme.body(16, weight: .bold))
                        .foregroundStyle(Theme.coralEdge)
                }
                Button(String(localized: "Back to the street")) { dismiss() }
                    .font(Theme.body(16, weight: .bold))
                    .foregroundStyle(Theme.dark)
                    .frame(height: 40)
            }
            .padding(.horizontal, 22)
            .padding(.top, 34)
            .padding(.bottom, 18)
            .frame(maxWidth: 340)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.cream))
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.tealEdge).offset(y: 8))
            .padding(.top, -28)
        }
    }

    private func dailyResult(day: String) -> some View {
        VStack(spacing: 5) {
            if day == PackStore.dayString() {
                let score = GameCenter.dailyScore(seconds: seconds, hints: hintsUsed)
                Text(String(localized: "Ranked time \(timeText(score)) · +\(hintsUsed * GameCenter.hintPenalty)s"))
                    .font(Theme.body(15, weight: .bold).monospacedDigit())
                if let best = progress.state.dailyTimes[day], best < score {
                    Text(String(localized: "Your best today · \(timeText(best))"))
                }
            } else {
                Text("A new daily has started. This time won’t be ranked.")
            }
            if let order = dailyOrder {
                if orderWon {
                    let count = Restaurant.weekCount(day: day, keepsakes: progress.state.keepsakes)
                    Label(String(localized: "\(order.guest.name) · Keepsake earned"), systemImage: "star.circle.fill")
                    if count == Restaurant.weekGoal {
                        Text(String(localized: "Weekly badge · \(Restaurant.weekGuest(day: day).name)"))
                    } else if count < Restaurant.weekGoal {
                        Text(String(localized: "Weekly orders · \(count)/\(Restaurant.weekGoal)"))
                    }
                } else if day == PackStore.dayString() {
                    Text("Try again without hints on the starred plates.")
                }
            }
        }
        .font(Theme.body(14, weight: .bold))
        .foregroundStyle(Theme.tealEdge)
        .multilineTextAlignment(.center)
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func stat(_ value: String, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(Theme.title(21).monospacedDigit())
                .foregroundStyle(Theme.dark)
            Text(label)
                .font(Theme.body(13, weight: .semibold))
                .foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
    }

    // MARK: - Actions

    private func start() {
        Ads.shared.gameOnScreen = true
        guard !appeared else { return }
        appeared = true
        beginAttempt()
        #if DEBUG
        // Replay real opening moves only in ephemeral simulator screenshot sessions.
        if Ads.screenshotMode, UserDefaults.standard.bool(forKey: "demoLesson"),
           case .level(let number) = mode, [1, 5].contains(number), board.isEmpty {
            let moves = UserDefaults.standard.bool(forKey: "demoFollowup") ? 4 : 2
            for _ in 0..<(number == 1 ? moves : 4) {
                guard let step = Coach.lesson(level: number, board: board) else { break }
                board.place(board.puzzle.solution[step.cell], at: step.cell)
            }
            coach()
            if number == 5 { previewHint() }
        }
        if Ads.screenshotMode, UserDefaults.standard.bool(forKey: "demoFinish") {
            seconds = 124
            for cell in board.puzzle.whiteCells where board.values[cell] == 0 {
                board.place(board.puzzle.solution[cell], at: cell)
            }
            if board.isSolved { finish() }
        }
        // CI screenshots: -demoSelect YES serves two guests and selects the next plate.
        if UserDefaults.standard.bool(forKey: "demoSelect"), board.isEmpty {
            let puzzle = board.puzzle
            for run in puzzle.runs.filter({ $0.across }).prefix(2) {
                for cell in run.cells { board.place(puzzle.solution[cell], at: cell) }
            }
            selected = (0..<puzzle.cellCount).first { puzzle.white[$0] && board.values[$0] == 0 }
        }
        if Ads.screenshotMode, UserDefaults.standard.bool(forKey: "demoOrder"), let dailyOrder {
            for cell in dailyOrder.run.cells.dropLast() { board.place(board.puzzle.solution[cell], at: cell) }
            selected = dailyOrder.run.cells.last
            hintMessage = nil
        }
        if demoSolved, !solved {
            seconds = 187
            starsShown = 3
            if case .level = mode { newRegular = Regulars.all[1] }
            if case .daily = mode {
                dailyReward = true
                offerReminder = true
            }
            solved = true
        }
        #endif
    }

    private func beginAttempt() {
        previousStars = progress.stars(for: board.puzzle.id)
        if case .daily(let day) = mode, progress.state.keepsakes[day] == nil,
           let order = RegularOrder.make(day: day, puzzle: board.puzzle, served: progress.state.solvedCount),
           let status = OrderProgress(order: order, board: board) {
            dailyOrder = order
            selected = status.focus
            hintMessage = board.isEmpty ? order.instruction : status.message
        }
        coach()
        Ads.shared.levelOpened(levelNumber, noAds: store.noAds)
        switch mode {
        case .daily(let day): isReplay = progress.isDailyDone(day)
        case .level(let number): isReplay = number < progress.state.level
        }
        Track.opened(mode, tier: board.puzzle.tier.rawValue,
                     resumed: progress.saved(for: board.puzzle.id) != nil, replay: isReplay, progress: progress)
    }

    private func enter(_ digit: Int) {
        guard let cell = selected, !solved, board.isEditable(cell) else { return }
        hintMessage = nil
        if notesMode {
            board.toggleNote(digit, at: cell)
            Feedback.placed()
            changed()
            return
        }
        let clashesBefore = board.conflicts()
        board.place(digit, at: cell)
        let placed = board.values[cell] != 0
        if placed && !board.isWrong(cell) { Track.firstCorrect(seconds: seconds) }
        changed()
        guard placed, !solved else { return }
        if (progress.state.showMistakes && board.isWrong(cell)) ||
            !board.conflicts().subtracting(clashesBefore).isEmpty {
            hintMessage = Coach.conflict(at: cell, on: board)
            Feedback.clash()
            bounce([cell])
        } else if let run = board.completedRun(at: cell) {
            Feedback.guestFull()
            AccessibilityNotification.Announcement(String(localized: "Guest \(run.sum) is full")).post()
            cheer()
            let index = board.puzzle.runs.firstIndex(of: run)
            bounce(Set(run.cells), runs: index.map { [$0] } ?? [])
        } else {
            Feedback.placed()
            bounce([cell])
        }
        guard progress.state.autoAdvance else { return }
        if let next = board.nextAfterEntry(at: cell, showMistakes: progress.state.showMistakes) {
            selected = next
        }
        if progress.state.showMistakes && !board.isWrong(cell) { coach() }
    }

    private func coach() {
        guard case .level(let number) = mode else { return }
        if !board.isEmpty && (!progress.state.showMistakes || !progress.state.autoAdvance) { return }
        if let step = Coach.lesson(level: number, board: board) {
            selected = step.cell
            hintMessage = step.message
        } else if (1...4).contains(number), progress.state.autoAdvance, progress.state.showMistakes,
                  number == 1 || (selected.map({ board.values[$0] != 0 }) ?? true),
                  let step = Coach.guide(on: board) {
            selected = step.cell
            hintMessage = step.message
        } else if board.isEmpty, board.puzzle.tier != .intro,
                  PackStore.shared.isFirstOfTier(number) {
            let puzzle = board.puzzle
            hintMessage = String(localized: "New on the menu: \(puzzle.rows - 1) by \(puzzle.cols - 1) lunches. Same rules, more guests.")
        }
    }

    /// Free questions only use visible arithmetic. Ranked boards keep their separate hint rules.
    private func askOtto() {
        guard !solved, case .level = mode else { return }
        let prompt: String
        if let step = Coach.guide(on: board, preferred: selected) {
            selected = step.cell
            prompt = step.message
            notesMode = false
            bounce([step.cell])
        } else if progress.state.showMistakes,
                  let wrong = board.puzzle.whiteCells.first(where: { board.isWrong($0) }) {
            selected = wrong
            notesMode = false
            prompt = Coach.conflict(at: wrong, on: board) ??
                String(localized: "Check the highlighted digit against both totals.")
            bounce([wrong])
        } else {
            prompt = String(localized: "Compare the two totals. Hold a plate to pencil in its options.")
        }
        hintMessage = prompt
        Feedback.selected()
        AccessibilityNotification.Announcement(prompt).post()
    }

    private func autoNotes(_ cell: Int) {
        guard !solved else { return }
        selected = cell
        hintMessage = nil
        if board.fillNotes(at: cell) {
            Feedback.notes()
            changed()
        }
    }

    private func revealStars() {
        Task { @MainActor in
            let original = attemptID
            for index in 1...earnedStars {
                try? await Task.sleep(nanoseconds: index == 1 ? 450_000_000 : 280_000_000)
                guard solved, attemptID == original else { return }
                starsShown = index
                Feedback.placed()
            }
        }
    }

    /// Waits for the stars to land, then asks only if the player is still on the solved card.
    private func askForReview() {
        guard !Ads.screenshotMode, !Ads.runningTests,
              ReviewPrompt().isDue(solved: progress.state.solvedCount) else { return }
        Task { @MainActor in
            let original = attemptID
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard solved, attemptID == original, !openingNext, Ads.shared.gameOnScreen,
                  scenePhase == .active, !showNoAds, !showWorkshop else { return }
            ReviewPrompt().markShown()
            requestReview()
        }
    }

    private func askForReminder() {
        Task { @MainActor in
            guard await Reminders.requestPermission() else {
                offerReminder = false
                return
            }
            progress.setReminders(true)
            progress.refreshReminders()
            withAnimation { reminderSet = true }
        }
    }

    private func bounce(_ plates: Set<Int>, runs: Set<Int> = []) {
        let next = BoardPulse(plates: plates, runs: runs, start: Date())
        pulse = next
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(BoardPulse.duration * 1_000_000_000) + 50_000_000)
            if pulse == next { pulse = nil }
        }
    }

    private func cheer() {
        cheering = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            cheering = false
        }
    }

    private func changed() {
        if board.isSolved {
            finish()
        } else {
            progress.save(board, seconds: seconds)
        }
    }

    private var choosingHint: Bool { showPreview && pendingHint != nil && !solved }

    /// Otto's bubble already explains the move; here the player decides whether to pay for it.
    private func hintChoice(_ hint: Hint) -> some View {
        VStack(spacing: 12) {
            Button {
                showPreview = false
                useHint(hint)
            } label: {
                Text(isDaily ? "Place digit · −1 hint · +30s" : "Place digit · −1 hint")
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .buttonStyle(PrimaryButtonStyle())
            Button {
                showPreview = false
                Feedback.selected()
            } label: {
                Text("I’ll try it")
                    .font(Theme.body(17, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(ChunkyButtonStyle(fill: .white, radius: 18, depth: 4))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.cream))
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.creamEdge).offset(y: 5))
        .padding(.bottom, 5)
    }

    private func previewText(_ hint: Hint) -> String {
        let text = Coach.preview(hint, on: board)
        guard let order = dailyOrder, order.run.cells.contains(hint.cell),
              board.hinted.isDisjoint(with: order.run.cells) else { return text }
        return text + "\n\n" + String(localized: "Placing this digit with a hint will cost you today’s order on this attempt.")
    }

    private func previewHint() {
        guard !solved, let hint = board.hint(preferring: selected) else { return }
        guard progress.state.hints > 0 else {
            Track.hintsEmpty(level: levelNumber, daily: isDaily)
            showHints = true
            return
        }
        pendingHint = hint
        selected = hint.cell
        hintMessage = previewText(hint)
        showPreview = true
        AccessibilityNotification.Announcement(previewText(hint)).post()
    }

    private func useHint(_ hint: Hint) {
        guard !solved, board.isEditable(hint.cell), progress.useHint() else { return }
        Track.hintUsed(kind: "\(hint.kind)", level: levelNumber, daily: isDaily)
        let reason = Coach.explain(hint, on: board)
        board.apply(hint)
        notesMode = false
        bounce([hint.cell])
        selected = board.nextEmpty(after: hint.cell) ?? board.puzzle.whiteCells.first {
            board.isEditable($0) && (board.values[$0] == 0 || board.isWrong($0))
        }
        hintMessage = reason ?? message(for: hint)
        changed()
    }

    private func message(for hint: Hint) -> String {
        switch hint.kind {
        case .mistake:
            return String(localized: "That plate was wrong. It should be \(hint.digit).")
        case .crossing:
            let parts = board.puzzle.runs(through: hint.cell).map { run in
                run.across
                    ? String(localized: "Across, \(run.cells.count) plates make \(run.sum).")
                    : String(localized: "Down, \(run.cells.count) plates make \(run.sum).")
            }
            return parts.joined(separator: " ") + " " + String(localized: "Only \(hint.digit) fits both.")
        case .logic:
            return String(localized: "The guests around this plate rule out every other digit. It has to be \(hint.digit).")
        }
    }

    private func finish() {
        let puzzle = board.puzzle
        let servedBefore = progress.state.solvedCount
        let previousStage = Restaurant.stage(stars: progress.totalStars)
        switch mode {
        case .level(let number):
            newBest = progress.completeLevel(number, puzzle: puzzle, seconds: seconds, stars: earnedStars)
        case .daily(let day):
            dailyReward = !progress.isDailyDone(day)
            orderWon = dailyOrder?.met(on: board) == true && progress.state.keepsakes[day] == nil
            progress.completeDaily(day, puzzle: puzzle, seconds: seconds,
                                   keepsake: orderWon ? dailyOrder?.guest.id : nil,
                                   hints: hintsUsed, stars: earnedStars)
            offerReminder = !progress.state.reminders && !progress.state.reminderOffered
            progress.markReminderOffered()
            progress.refreshReminders()
        }
        Track.completed(mode, tier: puzzle.tier.rawValue, seconds: seconds, hints: hintsUsed,
                        slips: slips, replay: isReplay, progress: progress)
        stageUp = Restaurant.stage(stars: progress.totalStars) > previousStage
        newRegular = Regulars.newcomers(before: servedBefore, after: progress.state.solvedCount).last
        if let newRegular { Track.regularJoined(newRegular.id, served: progress.state.solvedCount) }
        if case .daily(let day) = mode {
            GameCenter.shared.submitDaily(day: day, seconds: seconds, hints: hintsUsed)
        } else {
            GameCenter.shared.submitTotals()
        }
        if NoAdsOffer.isDue, !store.noAds {
            offerNoAds = true
            NoAdsOffer.markOffered()
        }
        selected = nil
        Feedback.solved()
        AccessibilityNotification.Announcement(String(localized: "Everyone's full!")).post()
        starsShown = 0
        withAnimation(.easeOut(duration: 0.25)) { solved = true }
        revealStars()
        askForReview()
    }

    private func retry() {
        guard solved, canRetry, !openingNext else { return }
        load(mode, puzzle: board.puzzle, saved: nil)
    }

    private func next(after number: Int) {
        guard solved, !openingNext else { return }
        openingNext = true
        Ads.shared.interstitialThen(level: number, noAds: store.noAds) {
            guard let puzzle = progress.levelPuzzle(number + 1) else {
                dismiss()
                return
            }
            load(.level(number + 1), puzzle: puzzle, saved: progress.saved(for: puzzle.id))
        }
    }

    /// A completed attempt has already been recorded. Never reset the player's inventory
    /// or the day's best when retrying a star or a missed order.
    private func load(_ target: GameMode, puzzle: Puzzle, saved: Board.Saved?) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            attemptID = UUID()
            mode = target
            board = Board(puzzle: puzzle, saved: saved)
            seconds = saved?.seconds ?? 0
            selected = nil
            notesMode = false
            hintMessage = nil
            pendingHint = nil
            demoSolved = false
            openingNext = false
            stageUp = false
            pulse = nil
            cheering = false
            newBest = false
            offerNoAds = false
            dailyOrder = nil
            orderWon = false
            dailyReward = false
            offerReminder = false
            reminderSet = false
            newRegular = nil
            starsShown = 0
            solved = false
        }
        beginAttempt()
    }
}

/// A few paper scraps behind the solved card. Fixed places, so screenshots are stable.
struct Confetti: View {
    private let pieces: [(CGFloat, CGFloat, CGFloat, CGFloat, Int, Double)] = [
        (0.10, 0.14, 14, 14, 0, 0), (0.82, 0.18, 18, 8, 1, 25), (0.23, 0.30, 16, 8, 2, -30),
        (0.77, 0.34, 12, 12, 0, 0), (0.15, 0.47, 18, 8, 1, 40), (0.86, 0.51, 14, 14, 0, 0),
        (0.51, 0.13, 16, 8, 2, 15), (0.38, 0.21, 10, 10, 1, 0), (0.64, 0.25, 10, 10, 2, 0),
        (0.08, 0.78, 16, 8, 1, 20), (0.90, 0.82, 12, 12, 2, 0)
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(pieces.enumerated()), id: \.offset) { _, piece in
                RoundedRectangle(cornerRadius: min(piece.2, piece.3) / 2.5)
                    .fill([Theme.coral, Theme.yellow, Color.white][piece.4])
                    .frame(width: piece.2, height: piece.3)
                    .rotationEffect(.degrees(piece.5))
                    .position(x: proxy.size.width * piece.0, y: proxy.size.height * piece.1)
            }
        }
        .accessibilityHidden(true)
    }
}
