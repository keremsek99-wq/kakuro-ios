import XCTest
@testable import Kakuro

final class OrderProgressTests: XCTestCase {
    /// First row is 1 + 3, first column is 1 + 2.
    private func example(id: String = "D-test") throws -> (RegularOrder, Board) {
        let puzzle = try XCTUnwrap(Puzzle(id: id, tier: .intro, rows: 3, cols: 3,
                                          mask: ["###", "#..", "#.."], solution: "1324"))
        let run = try XCTUnwrap(puzzle.runs.first { $0.across })
        return (RegularOrder(guest: Regulars.all[0], run: run, puzzleID: puzzle.id), Board(puzzle: puzzle))
    }

    func testReadyIsNotAwardedUntilSolved() throws {
        let (order, initialBoard) = try example()
        var board = initialBoard
        board.toggleNote(3, at: 5)
        let initial = try XCTUnwrap(OrderProgress(order: order, board: board))
        XCTAssertEqual(initial.filled, 0)
        XCTAssertEqual(initial.focus, 4)
        board.place(1, at: 4)
        let partial = try XCTUnwrap(OrderProgress(order: order, board: board))
        XCTAssertEqual(partial.remaining, 3)
        XCTAssertEqual(partial.focus, 5)
        board.place(3, at: 5)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .ready)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.focus, 7)
        board.undo()
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .open)
        board.place(3, at: 5)
        board.apply(Hint(kind: .logic, cell: 7, digit: 2))
        board.place(4, at: 8)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .won)
    }

    func testOnlyVisibleClueViolationsAffectTheRibbon() throws {
        let (order, initialBoard) = try example()
        var board = initialBoard
        board.place(2, at: 4)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .noMatch)
        board.place(2, at: 5)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .repeated(2))
        XCTAssertEqual(OrderProgress(order: order, board: board)?.focus, 5)
        board.place(9, at: 5)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .tooMuch)
        board.place(1, at: 4)
        board.place(2, at: 5)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .noMatch)
        // These reversed digits disagree with the solution but meet the local clue.
        board.place(3, at: 4)
        board.place(1, at: 5)
        XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .ready)
    }

    func testStarredHintSurvivesResumeAndAChangeOfDayDropsStaleOrder() throws {
        let (order, initialBoard) = try example()
        var board = initialBoard
        board.apply(Hint(kind: .logic, cell: 4, digit: 1))
        let resumed = Board(puzzle: board.puzzle, saved: board.saved(seconds: 20))
        let progress = try XCTUnwrap(OrderProgress(order: order, board: resumed))
        XCTAssertEqual(progress.phase, .missed)
        XCTAssertEqual(progress.focus, 5)
        let (_, tomorrow) = try example(id: "D-tomorrow")
        XCTAssertNil(OrderProgress(order: order, board: tomorrow))
    }

    func testBundledDailyOrdersAlwaysFitTheRibbon() throws {
        for day in ["2026-12-22", "2027-01-01", "2027-03-09", "2028-11-30"] {
            let puzzle = try XCTUnwrap(PackStore.shared.daily(day))
            let order = try XCTUnwrap(RegularOrder.make(day: day, puzzle: puzzle, served: 5))
            var board = Board(puzzle: puzzle)
            XCTAssertTrue((2...4).contains(order.run.cells.count))
            for cell in order.run.cells {
                let progress = try XCTUnwrap(OrderProgress(order: order, board: board))
                XCTAssertEqual(progress.phase, .open)
                XCTAssertEqual(progress.focus, cell)
                board.place(puzzle.solution[cell], at: cell)
            }
            XCTAssertEqual(OrderProgress(order: order, board: board)?.phase, .ready)
        }
    }
}
