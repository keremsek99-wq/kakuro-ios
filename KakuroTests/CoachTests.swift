import XCTest
@testable import Kakuro

final class CoachTests: XCTestCase {
    func testFirstLunchTeachesTheLowerPlateThenReturnsAbove() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(1)))
        for (cell, digit) in [(9, 6), (8, 2), (18, 3), (13, 1)] {
            let step = try XCTUnwrap(Coach.lesson(level: 1, board: board))
            XCTAssertEqual(step.cell, cell)
            XCTAssertEqual(board.fittingDigits(at: cell), [digit])
            XCTAssertTrue(board.hinted.isEmpty)
            if cell == 18 {
                XCTAssertEqual(board.fittingDigits(at: 13), [1, 3])
                XCTAssertTrue(step.message.contains("25"))
                let hint = try XCTUnwrap(board.hint(preferring: 13))
                XCTAssertEqual(hint.kind, .logic)
                XCTAssertNotNil(Coach.explain(hint, on: board))
            }
            board.place(digit, at: cell)
        }
        XCTAssertNil(Coach.lesson(level: 1, board: board))
    }

    func testNoCoachingOnWrongEntryOrUnrelatedBoard() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(1)))
        board.place(3, at: 9)
        XCTAssertNil(Coach.lesson(level: 1, board: board))
        XCTAssertNotNil(Coach.explain(try XCTUnwrap(board.hint()), on: board))
        board.place(6, at: 9)
        XCTAssertNil(Coach.lesson(level: 2, board: board))
        XCTAssertNil(Coach.lesson(level: 3, board: Board(puzzle: board.puzzle)))
    }

    func testNoRepeatAndMinimumLessons() throws {
        for (level, cell) in [(2, 23), (3, 8)] {
            let board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(level)))
            let step = try XCTUnwrap(Coach.lesson(level: level, board: board))
            XCTAssertEqual(step.cell, cell)
            let hint = try XCTUnwrap(board.hint(preferring: cell))
            XCTAssertEqual(hint.kind, .crossing)
            XCTAssertNotNil(Coach.explain(hint, on: board))
        }
    }

    func testDoubleTwoIsImpossibleEvenBeforeTheRunIsFull() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(2)))
        board.place(2, at: 23)
        let feedback = try XCTUnwrap(Coach.conflict(at: 23, on: board))
        XCTAssertTrue(feedback.contains("1 + 3"))
        board.place(1, at: 23)
        XCTAssertNil(Coach.conflict(at: 23, on: board))
    }

    func testFifthLunchExplainsWhySevenHasNowhereToGo() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(5)))
        for (cell, value) in [(16, 3), (11, 1), (19, 9), (14, 7)] {
            XCTAssertEqual(Coach.lesson(level: 5, board: board)?.cell, cell)
            XCTAssertEqual(board.fittingDigits(at: cell), [value])
            board.place(value, at: cell)
        }
        let restored = Board(puzzle: board.puzzle, saved: board.saved(seconds: 30))
        let step = try XCTUnwrap(Coach.lesson(level: 5, board: restored))
        XCTAssertEqual(step.cell, 22)
        XCTAssertEqual(restored.fittingDigits(at: 22), [3, 4])
        let hint = try XCTUnwrap(restored.hint(preferring: step.cell))
        XCTAssertEqual(hint, Hint(kind: .logic, cell: 22, digit: 4))
        let preview = Coach.preview(hint, on: restored)
        XCTAssertTrue(preview.contains("7"))
        XCTAssertFalse(preview.contains("4"))
        XCTAssertEqual(restored.hintsUsed, 0)
        XCTAssertTrue(restored.isEditable(22))
        let message = try XCTUnwrap(Coach.explain(hint, on: restored))
        XCTAssertTrue(message.contains("27"))
        XCTAssertTrue(message.contains("7"))
    }
}
