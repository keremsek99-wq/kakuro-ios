import Foundation

/// The bundled puzzles: a ladder of levels and one puzzle per calendar day.
final class PackStore {
    static let shared = PackStore()

    private let levels: [PuzzleRecord]
    /// Only the positions whose puzzle changed in the second ladder.
    private let legacyLevels: [Int: PuzzleRecord]
    private let days: [PuzzleRecord]
    private let dayIndex: [String: Int]

    init(bundle: Bundle = .main) {
        levels = PackStore.load(LevelPackFile.self, "levels", bundle)?.levels ?? []
        let previous = PackStore.load(LevelPackFile.self, "levels-v1", bundle)?.levels ?? []
        var originals: [Int: PuzzleRecord] = [:]
        for record in previous {
            if let n = record.n { originals[n] = record }
        }
        legacyLevels = originals
        days = PackStore.load(DailyPackFile.self, "daily", bundle)?.days ?? []
        var index: [String: Int] = [:]
        for (i, day) in days.enumerated() {
            if let date = day.date { index[date] = i }
        }
        dayIndex = index
    }

    var levelCount: Int { levels.count }
    var dayCount: Int { days.count }

    /// Reuse layouts after 600, but keep a distinct save and star key for every
    /// stop. A v1 attempt must finish on its original grid, even at the same size.
    func level(_ number: Int, legacy: Bool = false) -> Puzzle? {
        guard !levels.isEmpty, number >= 1 else { return nil }
        let index = (number - 1) % levels.count
        let record = legacy ? (legacyLevels[index + 1] ?? levels[index]) : levels[index]
        guard let tier = Tier(rawValue: record.tier) else { return nil }
        return Puzzle(id: "L-\(number)", tier: tier, rows: record.r, cols: record.c,
                      mask: record.mask, solution: record.sol)
    }

    func tier(ofLevel number: Int) -> Tier? {
        guard !levels.isEmpty, number >= 1 else { return nil }
        return Tier(rawValue: levels[(number - 1) % levels.count].tier)
    }

    /// The first ladder level of its tier, so the counter can say the grid just got bigger.
    func isFirstOfTier(_ number: Int) -> Bool {
        guard number >= 1, number <= levels.count, let tier = tier(ofLevel: number) else { return false }
        return !(1..<number).contains { self.tier(ofLevel: $0) == tier }
    }

    /// The puzzle for a calendar day ("2027-01-15"). Days outside the bundled range
    /// borrow one from inside it, the same one for everybody.
    func daily(_ day: String) -> Puzzle? {
        guard !days.isEmpty else { return nil }
        let record: PuzzleRecord
        if let i = dayIndex[day] {
            record = days[i]
        } else {
            let ordinal = abs(PackStore.ordinal(of: day))
            record = days[ordinal % days.count]
        }
        guard let puzzle = record.puzzle() else { return nil }
        // Keep the id tied to the day played, not the day borrowed from.
        return Puzzle(id: "D-\(day)", tier: puzzle.tier, rows: puzzle.rows, cols: puzzle.cols,
                      mask: record.mask, solution: record.sol)
    }

    /// All players on a daily leaderboard see the same puzzle, including at midnight.
    static var challengeCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    static func dayString(_ date: Date = Date(), calendar: Calendar = PackStore.challengeCalendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// Days since a fixed date, for "2027-01-15"-style strings. 0 when unreadable.
    static func ordinal(of day: String) -> Int {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return 0 }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let from = DateComponents(year: 2020, month: 1, day: 1)
        let to = DateComponents(year: parts[0], month: parts[1], day: parts[2])
        guard let a = calendar.date(from: from), let b = calendar.date(from: to) else { return 0 }
        return calendar.dateComponents([.day], from: a, to: b).day ?? 0
    }

    private static func load<T: Decodable>(_ type: T.Type, _ name: String, _ bundle: Bundle) -> T? {
        guard let url = bundle.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
