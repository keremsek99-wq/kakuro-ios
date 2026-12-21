import Foundation

/// Free lessons stay on the live board. They never place a digit or consume a hint.
enum Coach {
    struct Step {
        let cell: Int
        let message: String
    }

    static func lesson(level: Int, board: Board) -> Step? {
        let puzzle = board.puzzle
        guard [1, 2, 3, 5].contains(level), puzzle.tier == .intro,
              puzzle.rows == 5, puzzle.cols == 5, board.filledCount <= 4,
              !puzzle.whiteCells.contains(where: { board.isWrong($0) }) else { return nil }

        // Match the actual clues as well as the chapter. An old save can still
        // have an earlier edition of this lunch, or the player may start elsewhere.
        func suggest(_ cell: Int, sums: [Int], keys: Set<Int>, _ text: String) -> Step? {
            guard board.values[cell] == 0, board.isEditable(cell),
                  puzzle.runs(through: cell).map(\.sum) == sums,
                  board.fittingDigits(at: cell) == keys else { return nil }
            return Step(cell: cell, message: text)
        }

        let v = board.values
        switch (level, board.filledCount) {
        case (1, 0):
            return suggest(9, sums: [8, 23], keys: [6],
                           String(localized: "Make 8 across and 23 down. No repeats. Tap the only yellow digit."))
        case (1, 1) where v[9] == 6:
            return suggest(8, sums: [8, 6], keys: [2],
                           String(localized: "The row needs 8. You served 6. How much is left?"))
        case (1, 2) where v[9] == 6 && v[8] == 2:
            return suggest(18, sums: [26, 6], keys: [3],
                           String(localized: "Look below. Even 1+7+8+9 only makes 25. Which digit can reach 26?"))
        case (1, 3) where v[9] == 6 && v[8] == 2 && v[18] == 3:
            return suggest(13, sums: [15, 6], keys: [1],
                           String(localized: "Back up one plate. What completes 2 + ? + 3 = 6?"))
        case (2, 0):
            return suggest(23, sums: [4, 7], keys: [1],
                           String(localized: "4 takes 1+3. No 2+2 allowed. Which digit fits the column too?"))
        case (3, 0):
            return suggest(8, sums: [17, 14], keys: [8],
                           String(localized: "17 takes 8+9. Down, 9+1+2+3 already exceeds 14. Which fits?"))
        case (5, 0):
            return suggest(16, sums: [26, 4], keys: [3],
                           String(localized: "Start at the edges. Which of 1 and 3 fits the row of 26?"))
        case (5, 1...3):
            // Guide the player to the other forced edges before asking about the middle.
            guard [11, 14, 16, 19].filter({ v[$0] != 0 }).count == board.filledCount,
                  let cell = [16, 11, 19, 14].first(where: {
                      v[$0] == 0 && board.fittingDigits(at: $0).count == 1
                  }) else { return nil }
            return Step(cell: cell, message: String(localized: "Check the edges for a single yellow digit."))
        case (5, 4) where v[11] == 1 && v[14] == 7 && v[16] == 3 && v[19] == 9:
            return suggest(22, sums: [5, 27], keys: [3, 4],
                           String(localized: "3 would need 7+8+9 above it to make 27. None can take 7. What remains?"))
        default:
            return nil
        }
    }

    /// Explain contradictions that follow from the written digits alone.
    static func conflict(at cell: Int, on board: Board) -> String? {
        guard board.isEditable(cell), board.values[cell] != 0 else { return nil }
        let digit = board.values[cell]
        for run in board.puzzle.runs(through: cell) {
            let total = run.sum
            if run.cells.count == 2, total == digit * 2 {
                let pairs = Digits.combos(length: 2, sum: total)
                if pairs.count == 1, let mask = pairs.first {
                    let pair = Digits.list(mask).map(String.init).joined(separator: " + ")
                    return String(localized: "You can’t repeat \(digit). Try \(pair).")
                }
            }
            if run.cells.contains(where: { $0 != cell && board.values[$0] == digit }) ||
                (run.cells.count == 2 && total == digit * 2) {
                return String(localized: "You can’t use \(digit) twice in \(total).")
            }
        }
        return nil
    }

    /// A preview may rule a candidate out but never locks a plate or spends a hint.
    static func preview(_ hint: Hint, on board: Board) -> String {
        if hint.kind == .mistake {
            return conflict(at: hint.cell, on: board) ?? String(localized: "Check the highlighted digit against both totals.")
        }
        return explain(hint, on: board, preview: true) ??
            String(localized: "Check which digits the other plates still need.")
    }

    /// Call before applying the hint. Only give a specific reason when the visible
    /// rules prove it. Longer deduction chains use the game's general explanation.
    static func explain(_ hint: Hint, on board: Board, preview: Bool = false) -> String? {
        let cell = hint.cell
        let runs = board.puzzle.runs(through: cell)
        guard runs.count == 2, board.isEditable(cell),
              !board.puzzle.whiteCells.contains(where: { $0 != cell && board.isWrong($0) }) else { return nil }
        let digit = hint.digit
        let choices = board.fittingDigits(at: cell)
        guard choices.contains(digit) else { return nil }
        if choices.count == 1 {
            // Ignore a wrong digit in this plate, just as the bright keys do.
            func options(_ run: Run) -> String {
                let taken = Set(run.cells.filter { $0 != cell }.map { board.values[$0] }).subtracting([0])
                let sets = Digits.combos(length: run.cells.count, sum: run.sum)
                    .map { Set(Digits.list($0)) }.filter { taken.isSubset(of: $0) }
                let allowed = sets.reduce(Set<Int>()) { $0.union($1) }.subtracting(taken)
                return allowed.sorted().map(String.init).joined(separator: ",")
            }
            let row = options(runs[0])
            let column = options(runs[1])
            if preview { return String(localized: "Across (\(row)), down (\(column)). Which digit fits both?") }
            return String(localized: "Across (\(row)), down (\(column)). Only \(digit) fits both.")
        }

        guard hint.kind == .logic, board.values[cell] == 0, choices.count == 2,
              let other = choices.first(where: { $0 != digit }) else { return nil }
        for run in runs {
            let neighbours = run.cells.filter { $0 != cell && board.values[$0] == 0 }
            let keys = neighbours.map { board.fittingDigits(at: $0) }
            let total = run.sum
            if keys.contains(Set([other])) {
                if preview { return String(localized: "Another plate in \(total) needs \(other). What remains?") }
                return String(localized: "Another plate in \(total) needs \(other). That leaves \(digit) here.")
            }
            let alternatives = board.combos(for: run).filter { $0.contains(other) }
            guard let first = alternatives.first else { continue }
            let fixed = Set(run.cells.map { board.values[$0] })
            for needed in first where needed != other && !fixed.contains(needed) {
                guard alternatives.allSatisfy({ $0.contains(needed) }),
                      !keys.contains(where: { $0.contains(needed) }) else { continue }
                if preview { return String(localized: "For \(total), \(other) needs \(needed). No other plate can take it.") }
                return String(localized: "For \(total), \(other) needs \(needed). No other plate can take it. That leaves \(digit).")
            }
        }
        return nil
    }
}
