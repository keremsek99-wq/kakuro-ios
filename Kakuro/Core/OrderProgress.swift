import Foundation

/// Recomputed from the written digits, including after undo or loading a saved game.
/// Meeting the local sum is provisional. Only a solved daily can award the keepsake.
struct OrderProgress {
    enum Phase: Equatable {
        case open, repeated(Int), tooMuch, noMatch, ready, won, missed
    }

    let phase: Phase
    let focus: Int?
    let remaining: Int
    let filled: Int
    private let order: RegularOrder

    init?(order: RegularOrder, board: Board) {
        let run = order.run
        guard board.puzzle.id == order.puzzleID, board.puzzle.runs.contains(run) else { return nil }
        self.order = order
        remaining = board.remaining(run)
        let written = run.cells.filter { board.values[$0] != 0 }
        filled = written.count
        let empty = run.cells.first { board.values[$0] == 0 }
        let next = empty ?? board.puzzle.whiteCells.first { board.values[$0] == 0 }
        var seen = Set<Int>()

        if !board.hinted.isDisjoint(with: run.cells) {
            phase = .missed
            focus = next ?? run.cells.first { board.isEditable($0) }
        } else if let second = written.first(where: { !seen.insert(board.values[$0]).inserted }) {
            phase = .repeated(board.values[second])
            focus = second
        } else if remaining < 0 {
            phase = .tooMuch
            focus = written.last
        } else if board.isSatisfied(run) {
            phase = order.met(on: board) ? .won : .ready
            focus = next
        } else if board.combos(for: run).isEmpty {
            // A positive remainder need not be achievable with distinct unused digits.
            phase = .noMatch
            focus = written.last
        } else {
            phase = .open
            focus = empty
        }
    }

    var status: String {
        switch phase {
        case .open: return String(localized: "\(remaining) to go")
        case .repeated: return String(localized: "Repeated digit")
        case .tooMuch: return String(localized: "too much")
        case .noMatch: return String(localized: "no match")
        case .ready: return String(localized: "Finish board")
        case .won: return String(localized: "Order complete")
        case .missed: return String(localized: "Hint used")
        }
    }

    var message: String {
        switch phase {
        case .open: return order.instruction
        case .repeated(let digit):
            return String(localized: "You can’t use \(digit) twice in \(order.run.sum).")
        case .tooMuch, .noMatch:
            return String(localized: "Check the starred plates. These digits can’t make \(order.run.sum).")
        case .ready:
            return String(localized: "Total reached! Finish the puzzle to earn your keepsake.")
        case .won: return status
        case .missed:
            return String(localized: "A starred plate used a hint. Finish the puzzle to retry the order.")
        }
    }

    var spokenClue: String {
        let run = order.run
        let clue = run.across
            ? String(localized: "Across, \(run.sum) in \(run.cells.count)")
            : String(localized: "Down, \(run.sum) in \(run.cells.count)")
        return "\(order.guest.name), \(clue)"
    }
}
