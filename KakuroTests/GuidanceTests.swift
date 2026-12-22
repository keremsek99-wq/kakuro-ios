import XCTest
@testable import Kakuro

final class GuidanceTests: XCTestCase {
    func testAllFourOpeningBoardsCanBeFinishedByAnsweringQuestions() throws {
        for number in 1...4 {
            var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(number)))
            for _ in 0..<board.puzzle.whiteCount {
                let step = try XCTUnwrap(Coach.guide(on: board), "No prompt in lunch \(number)")
                XCTAssertFalse(step.message.isEmpty)
                XCTAssertTrue(board.isEditable(step.cell))
                XCTAssertEqual(board.values[step.cell], 0)
                let options = board.fittingDigits(at: step.cell)
                XCTAssertEqual(options.count, 1)
                board.place(try XCTUnwrap(options.first), at: step.cell)
            }
            XCTAssertTrue(board.isSolved)
            XCTAssertEqual(board.hintsUsed, 0)
            XCTAssertEqual(board.slips, 0)
            XCTAssertNil(Coach.guide(on: board))
        }
    }

    func testClosingSumUsesVisibleTermsAndSkipsALockedPlate() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(1)))
        board.apply(try XCTUnwrap(board.hint(preferring: 9)))
        let step = try XCTUnwrap(Coach.guide(on: board, preferred: 9))
        XCTAssertEqual(step.cell, 8)
        XCTAssertTrue(step.message.contains("? + 6"))
        XCTAssertTrue(step.message.contains("8"))
        XCTAssertEqual(board.hintsUsed, 1)
    }

    func testPreferenceOnlyAppliesToExplainableMovesAndPreservesNotes() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(2)))
        board.toggleNote(5, at: 6)
        let initial = board.saved(seconds: 42)
        XCTAssertEqual(Coach.guide(on: board, preferred: 6)?.cell, 6)
        XCTAssertEqual(Coach.guide(on: board, preferred: 23)?.cell, 23)
        XCTAssertEqual(Coach.guide(on: board, preferred: 7)?.cell, 23)
        XCTAssertEqual(Coach.guide(on: board, preferred: -1)?.cell, 23)
        XCTAssertEqual(board.saved(seconds: 42), initial)
    }

    func testInconsistentPartialSumStopsGuidanceUntilUndo() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(1)))
        // 1 fits 8 across and 6 down locally. It would force a 7 under 23,
        // which leaves 16 for two other digits with neither a 7 nor a repeat.
        XCTAssertTrue(board.fittingDigits(at: 8).contains(1))
        board.place(1, at: 8)
        XCTAssertTrue(board.conflicts().isEmpty)
        XCTAssertNil(Coach.guide(on: board))
        XCTAssertEqual(board.undo(), 8)
        XCTAssertEqual(Coach.guide(on: board)?.cell, 9)
        board.place(6, at: 9)
        board.place(6, at: 8)
        XCTAssertNil(Coach.guide(on: board))
    }

    func testMissingPartnerQuestionDoesNotGiveAwayTheDigit() throws {
        var board = Board(puzzle: try XCTUnwrap(PackStore.shared.level(5)))
        for (cell, value) in [(16, 3), (11, 1), (19, 9), (14, 7)] {
            board.place(value, at: cell)
        }
        let step = try XCTUnwrap(Coach.guide(on: board, preferred: 22))
        XCTAssertEqual(step.cell, 22)
        XCTAssertTrue(step.message.contains("27"))
        XCTAssertTrue(step.message.contains("7"))
        XCTAssertFalse(step.message.contains("4"))
        XCTAssertEqual(board.values[22], 0)
        XCTAssertEqual(board.hintsUsed, 0)
    }
}
