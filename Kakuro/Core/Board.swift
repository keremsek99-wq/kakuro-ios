import Foundation

/// What a hint tells the player.
struct Hint: Equatable {
    enum Kind: Equatable {
        /// The cell holds a wrong digit.
        case mistake
        /// The two clues through the cell leave one digit.
        case crossing
        /// One digit is left after ruling out what the neighbouring runs need.
        case logic
    }

    let kind: Kind
    let cell: Int
    let digit: Int
}

/// The player's work on one puzzle: digits, pencil notes and undo.
struct Board {
    /// What is saved between sessions.
    struct Saved: Codable, Equatable {
        var values: [Int]
        var notes: [UInt16]
        var hinted: [Int]
        var seconds: Int
        // Optional because v1 stored only the locked cells, with no mistake history.
        var slips: Int? = nil
    }

    private struct Step {
        let cell: Int
        let value: Int
        let note: UInt16
        /// Notes this step cleared in other cells of the same runs.
        let cleared: [Int: UInt16]
    }

    let puzzle: Puzzle
    /// rows x cols, 0 for empty cells and blocks.
    private(set) var values: [Int]
    private(set) var notes: [UInt16]
    private(set) var hinted: Set<Int>
    private(set) var slips = 0
    /// Hints fill a distinct locked plate. This also recovers the v1 count.
    var hintsUsed: Int { hinted.count }
    private var steps: [Step] = []

    init(puzzle: Puzzle, saved: Saved? = nil) {
        self.puzzle = puzzle
        let count = puzzle.cellCount
        if let saved, saved.values.count == count, saved.notes.count == count {
            values = saved.values
            notes = saved.notes
            hinted = Set(saved.hinted.filter { puzzle.white.indices.contains($0) && puzzle.white[$0] })
            let visibleErrors = puzzle.whiteCells.filter {
                saved.values[$0] != 0 && saved.values[$0] != puzzle.solution[$0]
            }.count
            slips = max(visibleErrors, saved.slips ?? 0)
        } else {
            values = [Int](repeating: 0, count: count)
            notes = [UInt16](repeating: 0, count: count)
            hinted = []
        }
    }

    func saved(seconds: Int) -> Saved {
        Saved(values: values, notes: notes, hinted: hinted.sorted(), seconds: seconds, slips: slips)
    }

    var isSolved: Bool { values == puzzle.solution }
    var canUndo: Bool { steps.contains { !hinted.contains($0.cell) } }
    var filledCount: Int { values.filter { $0 != 0 }.count }
    var isEmpty: Bool { filledCount == 0 && notes.allSatisfy { $0 == 0 } }

    func isEditable(_ cell: Int) -> Bool {
        cell >= 0 && cell < puzzle.cellCount && puzzle.white[cell] && !hinted.contains(cell)
    }

    func isWrong(_ cell: Int) -> Bool {
        values[cell] != 0 && values[cell] != puzzle.solution[cell]
    }

    // MARK: - Editing

    /// Writes a digit. The same digit again clears the cell.
    mutating func place(_ digit: Int, at cell: Int) {
        guard isEditable(cell), digit >= 1, digit <= 9 else { return }
        let new = values[cell] == digit ? 0 : digit
        var cleared: [Int: UInt16] = [:]
        if new != 0 {
            let bit = Digits.bit(new)
            for run in puzzle.runs(through: cell) {
                for other in run.cells where other != cell && notes[other] & bit != 0 {
                    cleared[other] = notes[other]
                    notes[other] &= ~bit
                }
            }
        }
        steps.append(Step(cell: cell, value: values[cell], note: notes[cell], cleared: cleared))
        values[cell] = new
        if isWrong(cell) { slips += 1 }
        notes[cell] = 0
    }

    mutating func toggleNote(_ digit: Int, at cell: Int) {
        guard isEditable(cell), digit >= 1, digit <= 9, values[cell] == 0 else { return }
        steps.append(Step(cell: cell, value: 0, note: notes[cell], cleared: [:]))
        notes[cell] ^= Digits.bit(digit)
    }

    /// Notes every digit both clues still allow, minus digits already placed in its runs.
    /// Returns false when nothing changed.
    @discardableResult
    mutating func fillNotes(at cell: Int) -> Bool {
        guard isEditable(cell), values[cell] == 0 else { return false }
        let mask = crossingMask(cell)
        guard mask != notes[cell] else { return false }
        steps.append(Step(cell: cell, value: 0, note: notes[cell], cleared: [:]))
        notes[cell] = mask
        return true
    }

    /// The plate to move to after filling `cell`: the next empty one along its across run,
    /// then along its down run (wrapping inside the run). Nil when both runs are full.
    func nextEmpty(after cell: Int) -> Int? {
        for run in puzzle.runs(through: cell) {
            guard let at = run.cells.firstIndex(of: cell) else { continue }
            let order = Array(run.cells[(at + 1)...]) + Array(run.cells[..<at])
            if let next = order.first(where: { values[$0] == 0 && !hinted.contains($0) }) {
                return next
            }
        }
        return nil
    }

    /// A visible error keeps focus. In paper mode do not leak the solution by stopping.
    func nextAfterEntry(at cell: Int, showMistakes: Bool) -> Int? {
        guard values[cell] != 0, !(showMistakes && isWrong(cell)), !conflicts().contains(cell)
        else { return nil }
        return nextEmpty(after: cell)
    }

    /// True when a digit just written at `cell` completed one of its runs correctly.
    func completedRun(at cell: Int) -> Run? {
        puzzle.runs(through: cell).first { isSatisfied($0) }
    }

    mutating func erase(at cell: Int) {
        guard isEditable(cell), values[cell] != 0 || notes[cell] != 0 else { return }
        steps.append(Step(cell: cell, value: values[cell], note: notes[cell], cleared: [:]))
        values[cell] = 0
        notes[cell] = 0
    }

    /// Returns the cell that changed, so the caller can select it.
    @discardableResult
    mutating func undo() -> Int? {
        while let step = steps.popLast() {
            // A hinted cell stays as it is; skip steps that would touch it.
            guard !hinted.contains(step.cell) else { continue }
            values[step.cell] = step.value
            notes[step.cell] = step.note
            // A subsequent hint survives undo. Do not restore its superseded notes.
            for (cell, note) in step.cleared where isEditable(cell) {
                notes[cell] = note
                for run in puzzle.runs(through: cell) {
                    for fixed in run.cells where hinted.contains(fixed) {
                        notes[cell] &= ~Digits.bit(values[fixed])
                    }
                }
            }
            return step.cell
        }
        return nil
    }

    mutating func apply(_ hint: Hint) {
        guard puzzle.white[hint.cell] else { return }
        let bit = Digits.bit(hint.digit)
        for run in puzzle.runs(through: hint.cell) {
            for other in run.cells where other != hint.cell { notes[other] &= ~bit }
        }
        values[hint.cell] = hint.digit
        notes[hint.cell] = 0
        hinted.insert(hint.cell)
    }

    // MARK: - Feedback

    /// Cells that break a rule the player can see without the solution: a digit
    /// repeated in its run, or a full run that adds up to the wrong sum.
    func conflicts() -> Set<Int> {
        var out = Set<Int>()
        for run in puzzle.runs {
            var seen: [Int: Int] = [:]
            var total = 0
            var filled = 0
            for cell in run.cells {
                let value = values[cell]
                guard value != 0 else { continue }
                filled += 1
                total += value
                if let first = seen[value] {
                    out.insert(first)
                    out.insert(cell)
                } else {
                    seen[value] = cell
                }
            }
            if filled == run.cells.count, total != run.sum {
                out.formUnion(run.cells)
            }
        }
        return out
    }

    /// Every cell filled, no repeats, and the total is exactly the clue.
    func isSatisfied(_ run: Run) -> Bool {
        let digits = run.cells.map { values[$0] }
        return !digits.contains(0) && Set(digits).count == digits.count && digits.reduce(0, +) == run.sum
    }

    /// Every cell filled, yet the run breaks a rule.
    func isBroken(_ run: Run) -> Bool {
        !run.cells.contains { values[$0] == 0 } && !isSatisfied(run)
    }

    /// How much the run still needs. Negative when it is over.
    func remaining(_ run: Run) -> Int {
        run.sum - run.cells.reduce(0) { $0 + values[$1] }
    }

    /// Digits the two clues through a cell still allow, ignoring what the cell holds now.
    func fittingDigits(at cell: Int) -> Set<Int> {
        guard cell >= 0, cell < puzzle.cellCount, puzzle.white[cell] else { return [] }
        return Set(Digits.list(crossingMask(cell)))
    }

    /// Digit sets that can still fill the run, given the digits already in it.
    func combos(for run: Run) -> [[Int]] {
        var placed: UInt16 = 0
        for cell in run.cells where values[cell] != 0 {
            let bit = Digits.bit(values[cell])
            guard placed & bit == 0 else { return [] }
            placed |= bit
        }
        return Digits.combos(length: run.cells.count, sum: run.sum)
            .filter { $0 & placed == placed }
            .map { Digits.list($0) }
            .sorted { $0.lexicographicallyPrecedes($1) }
    }

    // MARK: - Hints

    /// The next step a careful solver would take. Looks at `preferred` first.
    func hint(preferring preferred: Int? = nil) -> Hint? {
        if let preferred, puzzle.white[preferred], isWrong(preferred) {
            return Hint(kind: .mistake, cell: preferred, digit: puzzle.solution[preferred])
        }
        if let wrong = (0..<puzzle.cellCount).first(where: { isWrong($0) }) {
            return Hint(kind: .mistake, cell: wrong, digit: puzzle.solution[wrong])
        }
        let empty = (0..<puzzle.cellCount).filter { puzzle.white[$0] && values[$0] == 0 }
        guard !empty.isEmpty else { return nil }

        let candidates = Board.candidates(puzzle: puzzle, values: values)
        let known = candidates.count == puzzle.cellCount

        func explained(_ cell: Int) -> Hint? {
            // Easiest to explain first: the two clues alone leave one digit.
            let mask = crossingMask(cell)
            if Digits.isSingle(mask) {
                return Hint(kind: .crossing, cell: cell, digit: Digits.single(mask))
            }
            if known, Digits.isSingle(candidates[cell]) {
                return Hint(kind: .logic, cell: cell, digit: Digits.single(candidates[cell]))
            }
            return nil
        }

        if let preferred, empty.contains(preferred), let hint = explained(preferred) {
            return hint
        }
        for cell in empty where Digits.isSingle(crossingMask(cell)) {
            return Hint(kind: .crossing, cell: cell, digit: Digits.single(crossingMask(cell)))
        }
        for cell in empty {
            if let hint = explained(cell) { return hint }
        }
        // Bundled puzzles never get here; a safe answer all the same.
        let cell = empty[0]
        return Hint(kind: .logic, cell: cell, digit: puzzle.solution[cell])
    }

    /// Digits both clues allow in a cell, minus digits already used in its runs.
    private func crossingMask(_ cell: Int) -> UInt16 {
        var mask = Digits.all
        for run in puzzle.runs(through: cell) {
            var placed: UInt16 = 0
            for other in run.cells where other != cell && values[other] != 0 {
                let bit = Digits.bit(values[other])
                guard placed & bit == 0 else { return 0 }
                placed |= bit
            }
            var allowed: UInt16 = 0
            for combo in Digits.combos(length: run.cells.count, sum: run.sum) where combo & placed == placed {
                allowed |= combo
            }
            mask &= allowed & ~placed
        }
        return mask
    }

    /// Candidate digits per cell after constraint propagation, with no guessing.
    /// The same rules as pipeline/kakurogen.py, which proves every bundled puzzle
    /// can be finished this way. An empty array means the entered digits contradict.
    static func candidates(puzzle: Puzzle, values: [Int]) -> [UInt16] {
        var cand = [UInt16](repeating: 0, count: puzzle.cellCount)
        for cell in 0..<puzzle.cellCount where puzzle.white[cell] {
            cand[cell] = values[cell] == 0 ? Digits.all : Digits.bit(values[cell])
        }
        var queue = Array(puzzle.runs.indices)
        var queued = [Bool](repeating: true, count: puzzle.runs.count)
        while let index = queue.popLast() {
            queued[index] = false
            let run = puzzle.runs[index]
            var fixed: UInt16 = 0
            var union: UInt16 = 0
            for cell in run.cells {
                let mask = cand[cell]
                if mask == 0 { return [] }
                union |= mask
                if Digits.isSingle(mask) {
                    if fixed & mask != 0 { return [] }
                    fixed |= mask
                }
            }
            var allowed: UInt16 = 0
            for combo in Digits.combos(length: run.cells.count, sum: run.sum) {
                guard combo & fixed == fixed, combo & union == combo else { continue }
                if run.cells.allSatisfy({ cand[$0] & combo != 0 }) {
                    allowed |= combo
                }
            }
            if allowed == 0 { return [] }
            for cell in run.cells {
                let mask = cand[cell]
                var new = mask & allowed
                if !Digits.isSingle(new) { new &= ~fixed }
                if new == 0 { return [] }
                guard new != mask else { continue }
                cand[cell] = new
                for other in [puzzle.acrossRun[cell], puzzle.downRun[cell]] where other >= 0 && !queued[other] {
                    queued[other] = true
                    queue.append(other)
                }
            }
        }
        return cand
    }
}
