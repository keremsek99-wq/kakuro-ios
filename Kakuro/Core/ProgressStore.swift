import Foundation

/// A separate standard group keeps existing installs out of the 13–120 comparison.
enum LadderCohort: String {
    case standard, control, rotation

    @MainActor static func assign() -> Self {
        #if LADDER_EXPERIMENT
        if !Ads.runningTests && !Ads.screenshotMode {
            return Bool.random() ? .control : .rotation
        }
        #endif
        return .standard
    }
}

/// Everything the player has earned or left half done, kept in UserDefaults.
@MainActor
final class ProgressStore: ObservableObject {
    struct State: Codable, Equatable {
        /// The next ladder level to play, from 1.
        var level = 1
        var hints = ProgressStore.startingHints
        var dailyDone: [String] = []
        /// Best adjusted time for each daily board. Unlike tier records this includes hints.
        var dailyTimes: [String: Int] = [:]
        var solvedCount = 0
        /// Best time in seconds per tier name.
        var bestSeconds: [String: Int] = [:]
        var showMistakes = true
        /// After a digit, jump to the next empty plate of the same guest.
        var autoAdvance = true
        var sound = true
        /// Half-done boards by puzzle id.
        var saved: [String: Board.Saved] = [:]
        /// A player's previously opened levels keep their original layout on upgrade.
        var legacyThrough = 0
        /// One souvenir per challenge date, keyed by the day of the board, not the finish time.
        var keepsakes: [String: Int] = [:]
        /// Purchases already turned into hints, so none is counted twice.
        var delivered: [String] = []
        var rewardedDay = ""
        var rewardedToday = 0
        /// Best stars (1...3) per puzzle id.
        var stars: [String: Int] = [:]
        /// An evening nudge for the daily special. Off until the player asks.
        var reminders = false
        /// The solved card offered the nudge once already.
        var reminderOffered = false

        init() {}

        /// Every field is optional on disk, so a save from an older version still loads.
        init(from decoder: Decoder) throws {
            let box = try decoder.container(keyedBy: CodingKeys.self)
            level = try box.decodeIfPresent(Int.self, forKey: .level) ?? 1
            hints = try box.decodeIfPresent(Int.self, forKey: .hints) ?? ProgressStore.startingHints
            dailyDone = try box.decodeIfPresent([String].self, forKey: .dailyDone) ?? []
            dailyTimes = try box.decodeIfPresent([String: Int].self, forKey: .dailyTimes) ?? [:]
            solvedCount = try box.decodeIfPresent(Int.self, forKey: .solvedCount) ?? 0
            bestSeconds = try box.decodeIfPresent([String: Int].self, forKey: .bestSeconds) ?? [:]
            showMistakes = try box.decodeIfPresent(Bool.self, forKey: .showMistakes) ?? true
            autoAdvance = try box.decodeIfPresent(Bool.self, forKey: .autoAdvance) ?? true
            sound = try box.decodeIfPresent(Bool.self, forKey: .sound) ?? true
            saved = try box.decodeIfPresent([String: Board.Saved].self, forKey: .saved) ?? [:]
            keepsakes = try box.decodeIfPresent([String: Int].self, forKey: .keepsakes) ?? [:]
            if let previous = try box.decodeIfPresent(Int.self, forKey: .legacyThrough) {
                legacyThrough = previous
            } else {
                // Before v2 an in-progress second lap used the first lap's ID.
                if level > 600 {
                    let wrapped = "L-\((level - 1) % 600 + 1)"
                    let current = "L-\(level)"
                    if saved[current] == nil, let attempt = saved.removeValue(forKey: wrapped) {
                        saved[current] = attempt
                    }
                }
                legacyThrough = max(0, saved["L-\(level)"] == nil ? level - 1 : level)
            }
            delivered = try box.decodeIfPresent([String].self, forKey: .delivered) ?? []
            rewardedDay = try box.decodeIfPresent(String.self, forKey: .rewardedDay) ?? ""
            rewardedToday = try box.decodeIfPresent(Int.self, forKey: .rewardedToday) ?? 0
            stars = try box.decodeIfPresent([String: Int].self, forKey: .stars) ?? [:]
            reminders = try box.decodeIfPresent(Bool.self, forKey: .reminders) ?? false
            reminderOffered = try box.decodeIfPresent(Bool.self, forKey: .reminderOffered) ?? false
        }
    }

    nonisolated static let startingHints = 5
    nonisolated static let rewardedHints = 3
    /// The first finish of each day's special.
    nonisolated static let dailyRewardHints = 1
    /// Rewarded ads for hints per day.
    nonisolated static let rewardedPerDay = 5
    private static let key = "progress.v1"
    private static let cohortKey = "ladder.cohort.v1"
    let cohort: LadderCohort

    @Published private(set) var state: State
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard, cohortForNewInstall: LadderCohort? = nil) {
        self.defaults = defaults
        let data = defaults.data(forKey: ProgressStore.key)
        if let raw = defaults.string(forKey: ProgressStore.cohortKey) {
            cohort = LadderCohort(rawValue: raw) ?? .standard
        } else {
            // Pin the draw before the first move, even if the user leaves without saving.
            let choice: LadderCohort = data == nil ? (cohortForNewInstall ?? LadderCohort.assign()) : .standard
            defaults.set(choice.rawValue, forKey: ProgressStore.cohortKey)
            cohort = choice
        }
        if let data, let decoded = try? JSONDecoder().decode(State.self, from: data) {
            state = decoded
        } else {
            state = State()
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(state) {
            defaults.set(data, forKey: ProgressStore.key)
        }
    }

    // MARK: - Boards

    func levelPuzzle(_ number: Int) -> Puzzle? {
        let control = cohort == .control && (13...120).contains(number)
        return PackStore.shared.level(number, legacy: control || number <= state.legacyThrough)
    }

    func saved(for id: String) -> Board.Saved? { state.saved[id] }

    func save(_ board: Board, seconds: Int) {
        if board.isEmpty && board.slips == 0 {
            state.saved[board.puzzle.id] = nil
        } else {
            state.saved[board.puzzle.id] = board.saved(seconds: seconds)
        }
        persist()
    }

    /// Records a finished ladder level. Returns true when the time is a new best for its tier.
    @discardableResult
    func completeLevel(_ number: Int, puzzle: Puzzle, seconds: Int, stars: Int? = nil) -> Bool {
        if let stars { updateStars(stars, for: puzzle.id) }
        state.saved[puzzle.id] = nil
        if number >= state.level { state.level = number + 1 }
        let best = recordSolve(tier: puzzle.tier, seconds: seconds)
        persist()
        return best
    }

    @discardableResult
    func completeDaily(_ day: String, puzzle: Puzzle, seconds: Int, keepsake: Int? = nil,
                       hints: Int = 0, stars: Int? = nil) -> Bool {
        if let stars { updateStars(stars, for: puzzle.id) }
        let adjusted = GameCenter.dailyScore(seconds: seconds, hints: hints)
        if adjusted < (state.dailyTimes[day] ?? Int.max) { state.dailyTimes[day] = adjusted }
        if let keepsake, state.keepsakes[day] == nil {
            state.keepsakes[day] = keepsake
        }
        state.saved[puzzle.id] = nil
        if !state.dailyDone.contains(day) {
            state.dailyDone.append(day)
            state.hints += ProgressStore.dailyRewardHints
        }
        let best = recordSolve(tier: puzzle.tier, seconds: seconds)
        persist()
        return best
    }

    private func recordSolve(tier: Tier, seconds: Int) -> Bool {
        state.solvedCount += 1
        let old = state.bestSeconds[tier.rawValue]
        guard seconds > 0, old == nil || seconds < (old ?? 0) else { return false }
        state.bestSeconds[tier.rawValue] = seconds
        return old != nil
    }

    func isDailyDone(_ day: String) -> Bool { state.dailyDone.contains(day) }

    // MARK: - Stars

    /// One star for finishing, one for using no hint, one for no wrong digit.
    nonisolated static func stars(hints: Int, slips: Int) -> Int {
        1 + (hints == 0 ? 1 : 0) + (slips == 0 ? 1 : 0)
    }

    func stars(for id: String) -> Int { state.stars[id] ?? 0 }

    var totalStars: Int { state.stars.values.reduce(0, +) }

    /// Keeps the best result for a puzzle.
    func recordStars(_ stars: Int, for id: String) {
        if updateStars(stars, for: id) { persist() }
    }

    @discardableResult
    private func updateStars(_ stars: Int, for id: String) -> Bool {
        guard stars > (state.stars[id] ?? 0) else { return false }
        state.stars[id] = min(3, stars)
        return true
    }

    /// Days in a row ending today (or yesterday, when today's is still open).
    func dailyStreak(today: Date = Date(), calendar: Calendar = PackStore.challengeCalendar) -> Int {
        var count = 0
        var date = today
        if !isDailyDone(PackStore.dayString(date, calendar: calendar)) {
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { return 0 }
            date = previous
        }
        while isDailyDone(PackStore.dayString(date, calendar: calendar)) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return count
    }

    // MARK: - Hints

    func useHint() -> Bool {
        guard state.hints > 0 else { return false }
        state.hints -= 1
        persist()
        return true
    }

    func canWatchForHints(today: String = PackStore.dayString()) -> Bool {
        state.rewardedDay != today || state.rewardedToday < ProgressStore.rewardedPerDay
    }

    func addRewardedHints(today: String = PackStore.dayString()) {
        guard canWatchForHints(today: today) else { return }
        if state.rewardedDay != today {
            state.rewardedDay = today
            state.rewardedToday = 0
        }
        state.rewardedToday += 1
        state.hints += ProgressStore.rewardedHints
        persist()
    }

    /// Returns false when this purchase was already delivered.
    func addPurchasedHints(_ count: Int, transaction: String) -> Bool {
        guard !state.delivered.contains(transaction) else { return false }
        state.delivered.append(transaction)
        state.hints += count
        persist()
        return true
    }

    // MARK: - Settings

    func setShowMistakes(_ on: Bool) {
        state.showMistakes = on
        persist()
    }

    func setSound(_ on: Bool) {
        state.sound = on
        persist()
    }

    func setAutoAdvance(_ on: Bool) {
        state.autoAdvance = on
        persist()
    }

    func setReminders(_ on: Bool) {
        state.reminders = on
        state.reminderOffered = true
        persist()
    }

    /// The solved card asks once; after that the switch lives in Settings.
    func markReminderOffered() {
        guard !state.reminderOffered else { return }
        state.reminderOffered = true
        persist()
    }

    /// Lines up the next nudges with today's state.
    func refreshReminders() {
        Reminders.reschedule(on: state.reminders, todayDone: isDailyDone(PackStore.dayString()),
                             streak: dailyStreak())
    }

    #if DEBUG
    /// CI screenshots: a player some way into the game.
    func seedSample() {
        state = State()
        state.level = 37
        state.hints = 8
        state.solvedCount = 41
        state.bestSeconds = ["easy": 96, "medium": 312]
        for number in 1..<37 { state.stars["L-\(number)"] = number % 5 == 0 ? 2 : 3 }
        var date = Date()
        for _ in 0..<4 {
            date = Calendar.current.date(byAdding: .day, value: -1, to: date) ?? date
            let day = PackStore.dayString(date)
            state.dailyDone.append(day)
            if let puzzle = PackStore.shared.daily(day),
               let order = RegularOrder.make(day: day, puzzle: puzzle, served: state.solvedCount) {
                state.keepsakes[day] = order.guest.id
            }
        }
    }
    #endif
}
