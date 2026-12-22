import XCTest
@testable import Kakuro

@MainActor
final class AttemptTests: XCTestCase {
    private func fresh() -> UserDefaults {
        UserDefaults(suiteName: "attempt-\(UUID().uuidString)")!
    }

    func testResumePreservesPenaltyAfterCorrectingMistake() throws {
        let storage = fresh()
        let puzzle = try XCTUnwrap(PackStore.shared.level(1))
        var board = Board(puzzle: puzzle)
        board.place(5, at: 9)
        XCTAssertNil(board.nextAfterEntry(at: 9, showMistakes: true))
        board.place(6, at: 9)
        let hint = try XCTUnwrap(board.hint())
        board.apply(hint)
        ProgressStore(defaults: storage).save(board, seconds: 187)
        let saved = try XCTUnwrap(ProgressStore(defaults: storage).saved(for: puzzle.id))
        let resumed = Board(puzzle: puzzle, saved: saved)
        XCTAssertEqual(resumed.hintsUsed, 1)
        XCTAssertEqual(resumed.slips, 1)
        XCTAssertEqual(ProgressStore.stars(hints: resumed.hintsUsed, slips: resumed.slips), 1)
        XCTAssertEqual(GameCenter.dailyScore(seconds: saved.seconds, hints: resumed.hintsUsed), 217)
    }

    func testUndoToEmptyDoesNotClearMistakes() throws {
        let storage = fresh()
        let puzzle = try XCTUnwrap(PackStore.shared.level(1))
        var board = Board(puzzle: puzzle)
        board.place(5, at: 9)
        _ = board.undo()
        XCTAssertTrue(board.isEmpty)
        ProgressStore(defaults: storage).save(board, seconds: 42)
        let saved = try XCTUnwrap(ProgressStore(defaults: storage).saved(for: puzzle.id))
        XCTAssertEqual(Board(puzzle: puzzle, saved: saved).slips, 1)
    }

    func testV1AttemptKeepsItsOriginalPuzzleAndLockedPlates() throws {
        let storage = fresh()
        let original = try XCTUnwrap(PackStore.shared.level(37, legacy: true))
        var board = Board(puzzle: original)
        let hint = try XCTUnwrap(board.hint())
        board.apply(hint)
        var saved = board.saved(seconds: 82)
        saved.slips = nil
        var old = ProgressStore.State()
        old.level = 37
        old.saved[original.id] = saved
        try installLegacy(old, in: storage)
        let store = ProgressStore(defaults: storage)
        XCTAssertEqual(store.state.legacyThrough, 37)
        let current = try XCTUnwrap(store.levelPuzzle(37))
        XCTAssertEqual(current.solution, original.solution)
        XCTAssertNotEqual(current.solution, PackStore.shared.level(37)?.solution)
        XCTAssertEqual(Board(puzzle: current, saved: store.saved(for: current.id)).hintsUsed, 1)
        store.completeLevel(37, puzzle: current, seconds: 100)
        let next = ProgressStore(defaults: storage)
        XCTAssertEqual(next.levelPuzzle(38)?.solution, PackStore.shared.level(38)?.solution)
        XCTAssertEqual(next.levelPuzzle(37)?.solution, original.solution)
    }

    func testSecondLapHasSeparateSaveAndStars() throws {
        let storage = fresh()
        var old = ProgressStore.State()
        old.level = 601
        old.saved["L-1"] = Board(puzzle: try XCTUnwrap(PackStore.shared.level(1))).saved(seconds: 20)
        old.stars["L-1"] = 2
        try installLegacy(old, in: storage)
        let store = ProgressStore(defaults: storage)
        XCTAssertEqual(store.levelPuzzle(601)?.id, "L-601")
        XCTAssertEqual(store.saved(for: "L-601")?.seconds, 20)
        XCTAssertNil(store.saved(for: "L-1"))
        store.recordStars(3, for: "L-601")
        XCTAssertEqual(store.totalStars, 5)
    }

    private func installLegacy(_ old: ProgressStore.State, in storage: UserDefaults) throws {
        let data = try JSONEncoder().encode(old)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "legacyThrough")
        object.removeValue(forKey: "keepsakes")
        storage.set(try JSONSerialization.data(withJSONObject: object), forKey: "progress.v1")
    }

    func testRetryCanEarnOrderOnceWithoutAnotherDailyHint() throws {
        let storage = fresh()
        let store = ProgressStore(defaults: storage)
        let day = "2026-12-22"
        let puzzle = try XCTUnwrap(PackStore.shared.daily(day))
        store.completeDaily(day, puzzle: puzzle, seconds: 150)
        store.completeDaily(day, puzzle: puzzle, seconds: 140, keepsake: 4)
        store.completeDaily(day, puzzle: puzzle, seconds: 130, keepsake: 5)
        for _ in 1...8 { store.addRewardedHints(today: day) }
        let restored = ProgressStore(defaults: storage)
        XCTAssertEqual(restored.state.hints, 5 + 1 + 5 * 3)
        XCTAssertEqual(restored.state.keepsakes, [day: 4])
        XCTAssertEqual(restored.state.dailyDone, [day])
    }

    func testChallengeAndReturnWindowsUseUTC() throws {
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-22T02:59:59+03:00"))
        XCTAssertEqual(PackStore.dayString(now), "2026-12-21")
        XCTAssertEqual(PackStore.dayString(now.addingTimeInterval(1)), "2026-12-22")
        var visits = PlayMilestones()
        XCTAssertEqual(visits.visit(day: "2026-12-22"), 0)
        XCTAssertNil(visits.visit(day: "2026-12-22"))
        XCTAssertEqual(visits.visit(day: "2026-12-23"), 1)
        XCTAssertNil(visits.visit(day: "2026-12-24"))
        XCTAssertEqual(visits.visit(day: "2026-12-29"), 7)
        XCTAssertNil(visits.visit(day: "2026-12-29"))
    }
}
