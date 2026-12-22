import XCTest
@testable import Kakuro

@MainActor
final class LadderTrialTests: XCTestCase {
    private func storage() -> UserDefaults {
        let name = "ladder-trial-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    func testOnlyControlUsesPreviousEasyLayouts() throws {
        let standard = ProgressStore(defaults: storage())
        let rotation = ProgressStore(defaults: storage(), cohortForNewInstall: .rotation)
        let control = ProgressStore(defaults: storage(), cohortForNewInstall: .control)
        XCTAssertEqual(standard.cohort, .standard)
        XCTAssertEqual(rotation.cohort, .rotation)
        for n in [3, 12, 13, 22, 40, 120, 121, 613] {
            let current = try XCTUnwrap(PackStore.shared.level(n))
            XCTAssertEqual(standard.levelPuzzle(n)?.solution, current.solution)
            XCTAssertEqual(rotation.levelPuzzle(n)?.solution, current.solution)
            let expected = try XCTUnwrap(PackStore.shared.level(n, legacy: (13...120).contains(n)))
            XCTAssertEqual(control.levelPuzzle(n)?.solution, expected.solution)
        }
    }

    func testChoiceSurvivesFirstLaunchAndResume() throws {
        let defaults = storage()
        _ = ProgressStore(defaults: defaults, cohortForNewInstall: .control)
        let reopened = ProgressStore(defaults: defaults, cohortForNewInstall: .rotation)
        XCTAssertEqual(reopened.cohort, .control)
        let puzzle = try XCTUnwrap(reopened.levelPuzzle(22))
        var board = Board(puzzle: puzzle)
        let hint = try XCTUnwrap(board.hint())
        board.apply(hint)
        reopened.save(board, seconds: 40)
        let resumed = ProgressStore(defaults: defaults)
        XCTAssertEqual(resumed.levelPuzzle(22)?.solution, puzzle.solution)
        XCTAssertEqual(resumed.saved(for: puzzle.id), board.saved(seconds: 40))
    }

    func testReturningInstallDoesNotJoinExperiment() throws {
        let defaults = storage()
        defaults.set(Data(#"{"level":22}"#.utf8), forKey: "progress.v1")
        let returning = ProgressStore(defaults: defaults, cohortForNewInstall: .control)
        XCTAssertEqual(returning.cohort, .standard)
        XCTAssertEqual(returning.levelPuzzle(21)?.solution, PackStore.shared.level(21, legacy: true)?.solution)
        XCTAssertEqual(returning.levelPuzzle(22)?.solution, PackStore.shared.level(22)?.solution)
    }
}
