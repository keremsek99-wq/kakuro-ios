import XCTest
@testable import Kakuro

final class BoardTests: XCTestCase {
    /// 3x3 grid, cells numbered in reading order:
    ///   #  #  #
    ///   #  1  3     across 4
    ///   #  2  4     across 6
    ///      3  7     down
    private func small() -> Puzzle {
        Puzzle(id: "t", tier: .intro, rows: 3, cols: 3, mask: ["###", "#..", "#.."], solution: "1324")!
    }

    func testParsesRunsAndClues() {
        let puzzle = small()
        XCTAssertEqual(puzzle.runs.count, 4)
        XCTAssertEqual(puzzle.acrossClue[3], 4)
        XCTAssertEqual(puzzle.acrossClue[6], 6)
        XCTAssertEqual(puzzle.downClue[1], 3)
        XCTAssertEqual(puzzle.downClue[2], 7)
        XCTAssertEqual(puzzle.solution, [0, 0, 0, 0, 1, 3, 0, 2, 4])
        XCTAssertEqual(puzzle.runs(through: 4).map(\.sum), [4, 3])
        XCTAssertTrue(puzzle.runs(through: 0).isEmpty)
    }

    func testRejectsBadGrids() {
        // A run of one cell.
        XCTAssertNil(Puzzle(id: "t", tier: .intro, rows: 3, cols: 3, mask: ["###", "#.#", "#.."], solution: "124"))
        // A repeated digit in a run.
        XCTAssertNil(Puzzle(id: "t", tier: .intro, rows: 3, cols: 3, mask: ["###", "#..", "#.."], solution: "1124"))
        // A white cell in the clue row.
        XCTAssertNil(Puzzle(id: "t", tier: .intro, rows: 3, cols: 3, mask: ["#.#", "#..", "#.."], solution: "51324"))
        // Solution length does not match the grid.
        XCTAssertNil(Puzzle(id: "t", tier: .intro, rows: 3, cols: 3, mask: ["###", "#..", "#.."], solution: "132"))
    }

    func testCombos() {
        XCTAssertEqual(Digits.combos(length: 2, sum: 4).map(Digits.list), [[1, 3]])
        XCTAssertEqual(Digits.combos(length: 2, sum: 17).map(Digits.list), [[8, 9]])
        XCTAssertEqual(Digits.combos(length: 9, sum: 45).count, 1)
        XCTAssertTrue(Digits.combos(length: 2, sum: 2).isEmpty)
        XCTAssertEqual(Digits.combos(length: 3, sum: 10).count, 4)
    }

    func testPlaceToggleAndSolve() {
        var board = Board(puzzle: small())
        XCTAssertTrue(board.isEmpty)
        board.place(1, at: 4)
        XCTAssertEqual(board.values[4], 1)
        board.place(1, at: 4)
        XCTAssertEqual(board.values[4], 0, "the same digit again clears the cell")
        board.place(1, at: 4)
        board.place(3, at: 5)
        board.place(2, at: 7)
        XCTAssertFalse(board.isSolved)
        board.place(4, at: 8)
        XCTAssertTrue(board.isSolved)
    }

    func testBlocksAreNotEditable() {
        var board = Board(puzzle: small())
        board.place(5, at: 0)
        board.toggleNote(5, at: 3)
        XCTAssertTrue(board.isEmpty)
    }

    func testNotesAndAutoClear() {
        var board = Board(puzzle: small())
        board.toggleNote(1, at: 5)
        board.toggleNote(3, at: 5)
        XCTAssertEqual(Digits.list(board.notes[5]), [1, 3])
        // Placing 1 next to it removes the 1 from that note.
        board.place(1, at: 4)
        XCTAssertEqual(Digits.list(board.notes[5]), [3])
        // Undo brings the note back.
        XCTAssertEqual(board.undo(), 4)
        XCTAssertEqual(Digits.list(board.notes[5]), [1, 3])
        XCTAssertEqual(board.values[4], 0)
    }

    func testConflicts() {
        var board = Board(puzzle: small())
        board.place(2, at: 4)
        board.place(2, at: 5)
        XCTAssertEqual(board.conflicts(), [4, 5], "a repeat in a run")
        board.place(3, at: 5)
        // 2 + 3 = 5, but the clue is 4.
        XCTAssertEqual(board.conflicts(), [4, 5], "a full run with the wrong sum")
        board.place(1, at: 4)
        XCTAssertTrue(board.conflicts().isEmpty)
    }

    func testCombosNarrowWithPlacedDigits() {
        let puzzle = small()
        var board = Board(puzzle: puzzle)
        let across = puzzle.runs(through: 7)[0]
        XCTAssertEqual(board.combos(for: across), [[1, 5], [2, 4]])
        board.place(2, at: 7)
        XCTAssertEqual(board.combos(for: across), [[2, 4]])
    }

    func testHintExplainsCrossing() {
        let board = Board(puzzle: small())
        // Across 4 in two cells is 1+3, down 3 in two cells is 1+2: only 1 fits both.
        XCTAssertEqual(board.hint(), Hint(kind: .crossing, cell: 4, digit: 1))
        XCTAssertEqual(board.hint(preferring: 8)?.cell, 8)
        XCTAssertEqual(board.hint(preferring: 8)?.digit, 4)
    }

    func testHintPointsAtMistakeFirst() {
        var board = Board(puzzle: small())
        board.place(3, at: 4)
        XCTAssertEqual(board.hint(), Hint(kind: .mistake, cell: 4, digit: 1))
    }

    func testHintsSolveThePuzzleAndLockCells() {
        var board = Board(puzzle: small())
        var steps = 0
        while let hint = board.hint(), steps < 10 {
            board.apply(hint)
            steps += 1
        }
        XCTAssertTrue(board.isSolved)
        XCTAssertEqual(steps, 4)
        board.place(9, at: 4)
        XCTAssertEqual(board.values[4], 1, "a hinted cell cannot be changed")
        XCTAssertNil(board.hint())
    }

    func testRunState() {
        let puzzle = small()
        var board = Board(puzzle: puzzle)
        let across = puzzle.runs(through: 4)[0]
        XCTAssertEqual(board.remaining(across), 4)
        XCTAssertFalse(board.isSatisfied(across))
        XCTAssertFalse(board.isBroken(across))
        board.place(1, at: 4)
        XCTAssertEqual(board.remaining(across), 3)
        board.place(2, at: 5)
        XCTAssertTrue(board.isBroken(across), "full, but 1 + 2 is not 4")
        board.place(3, at: 5)
        XCTAssertTrue(board.isSatisfied(across))
        XCTAssertFalse(board.isBroken(across))
    }

    func testFittingDigits() {
        var board = Board(puzzle: small())
        // Across 4 allows 1 and 3, down 3 allows 1 and 2.
        XCTAssertEqual(board.fittingDigits(at: 4), [1])
        // Across 6 allows 1, 2, 4, 5; down 7 allows 1...6.
        XCTAssertEqual(board.fittingDigits(at: 8), [1, 2, 4, 5])
        // What the plate holds now does not narrow its own keys.
        board.place(5, at: 8)
        XCTAssertEqual(board.fittingDigits(at: 8), [1, 2, 4, 5])
        XCTAssertTrue(board.fittingDigits(at: 0).isEmpty)
    }

    func testFillNotes() {
        var board = Board(puzzle: small())
        XCTAssertTrue(board.fillNotes(at: 8))
        XCTAssertEqual(Digits.list(board.notes[8]), [1, 2, 4, 5])
        XCTAssertFalse(board.fillNotes(at: 8), "nothing new to note")
        board.undo()
        XCTAssertEqual(board.notes[8], 0)
        board.place(1, at: 4)
        XCTAssertFalse(board.fillNotes(at: 4), "a filled plate takes no notes")
        XCTAssertFalse(board.fillNotes(at: 0), "blocks take no notes")
    }

    func testNextEmpty() {
        var board = Board(puzzle: small())
        XCTAssertEqual(board.nextEmpty(after: 4), 5, "along the across run first")
        board.place(1, at: 4)
        board.place(3, at: 5)
        XCTAssertEqual(board.nextEmpty(after: 5), 8, "then down when across is full")
        board.place(2, at: 7)
        board.place(4, at: 8)
        XCTAssertNil(board.nextEmpty(after: 8))
    }

    func testCompletedRun() {
        var board = Board(puzzle: small())
        board.place(1, at: 4)
        XCTAssertNil(board.completedRun(at: 4))
        board.place(3, at: 5)
        XCTAssertEqual(board.completedRun(at: 5)?.sum, 4)
    }

    func testSavedRoundTrip() {
        let puzzle = small()
        var board = Board(puzzle: puzzle)
        board.place(1, at: 4)
        board.toggleNote(4, at: 8)
        let saved = board.saved(seconds: 42)
        let restored = Board(puzzle: puzzle, saved: saved)
        XCTAssertEqual(restored.values, board.values)
        XCTAssertEqual(restored.notes, board.notes)
        XCTAssertEqual(saved.seconds, 42)
        // A save from a different grid size is ignored.
        let other = Board.Saved(values: [1], notes: [0], hinted: [], seconds: 1)
        XCTAssertTrue(Board(puzzle: puzzle, saved: other).isEmpty)
    }
}
