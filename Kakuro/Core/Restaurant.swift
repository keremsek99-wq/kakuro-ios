import Foundation

/// An order belongs to the actual special. Pick it by date, never by mutable progress.
/// A guest can visit before taking a permanent seat in the collection.
struct RegularOrder: Equatable {
    let guest: Regular
    let run: Run
    let puzzleID: String

    static func make(day: String, puzzle: Puzzle, served: Int) -> RegularOrder? {
        guard served >= Regulars.all[0].joinsAt, !puzzle.runs.isEmpty else { return nil }
        let seed = abs(PackStore.ordinal(of: day))
        let guest = Regulars.all[seed % Regulars.all.count]
        // Prefer a short run with an unambiguous arrow and total.
        let short = puzzle.runs.filter { $0.cells.count <= 4 }
        let unique = short.filter { candidate in
            puzzle.runs.filter { $0.across == candidate.across && $0.sum == candidate.sum }.count == 1
        }
        let choices = !unique.isEmpty ? unique : (short.isEmpty ? puzzle.runs : short)
        let run = choices[(seed + guest.id * 7) % choices.count]
        return RegularOrder(guest: guest, run: run, puzzleID: puzzle.id)
    }

    var label: String {
        let direction = run.across ? "→" : "↓"
        let plates = String(localized: "\(run.cells.count) plates")
        return "\(guest.name)  \(direction) \(run.sum)  ·  \(plates)"
    }

    var instruction: String {
        String(localized: "Finish without hints on these plates.")
    }

    func met(on board: Board) -> Bool {
        board.puzzle.id == puzzleID && board.isSolved && board.hinted.isDisjoint(with: run.cells)
    }
}

/// The street changes every 25 lunches. Improvements stay with Otto wherever he goes.
enum Restaurant {
    static let blockSize = 25
    static let weekGoal = 3
    static let milestones = [3, 10, 25, 60, 120, 250, 500, 900, 1_500]

    static func block(_ level: Int) -> Int { (max(1, level) - 1) / blockSize }

    static func street(_ level: Int) -> String {
        switch block(level) % 4 {
        case 0: return String(localized: "Harbor Street")
        case 1: return String(localized: "Lemon Grove")
        case 2: return String(localized: "Pine Hill")
        default: return String(localized: "Moon Market")
        }
    }

    static func stage(stars: Int) -> Int { milestones.prefix { $0 <= stars }.count }

    /// 1 Jan 2020 was a Wednesday. Use the puzzle's day key for Monday–Sunday weeks,
    /// independent of the device locale and of daylight saving time.
    private static func week(_ day: String) -> Int {
        let elapsed = PackStore.ordinal(of: day) + 2
        return elapsed >= 0 ? elapsed / 7 : (elapsed - 6) / 7
    }

    static func weekCount(day: String, keepsakes: [String: Int]) -> Int {
        let target = week(day)
        return keepsakes.keys.filter { week($0) == target }.count
    }

    private static func guest(_ week: Int) -> Regular {
        Regulars.all[abs(week) % Regulars.all.count]
    }

    static func weekGuest(day: String) -> Regular { guest(week(day)) }

    /// One permanent badge per qualifying week. No separate counter to get out of sync.
    static func badges(keepsakes: [String: Int]) -> [Regular] {
        Dictionary(grouping: keepsakes.keys, by: week)
            .filter { $0.value.count >= weekGoal }.keys.sorted(by: >).map(guest)
    }
}
