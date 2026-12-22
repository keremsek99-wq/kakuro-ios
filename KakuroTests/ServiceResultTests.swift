import XCTest
@testable import Kakuro

@MainActor
final class ServiceResultTests: XCTestCase {
    private func storage() -> UserDefaults {
        let name = "otto-result-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    func testStarReasonsStayInTheirColumns() {
        for hints in 0...2 {
            for slips in 0...2 {
                let result = ServiceResult(hints: hints, slips: slips, previousStars: 0)
                XCTAssertTrue(result.achieved(.served))
                XCTAssertEqual(result.achieved(.noHints), hints == 0)
                XCTAssertEqual(result.achieved(.clean), slips == 0)
                for count in 0...result.earned {
                    let visible = ServiceResult.Goal.allCases.filter { result.visible($0, starsShown: count) }
                    XCTAssertEqual(visible.count, count)
                }
            }
        }
        XCTAssertTrue(ServiceResult(hints: 1, slips: 0, previousStars: 0).visible(.clean, starsShown: 2))
    }

    func testRetryRespectsBestAndChallengeBoundary() {
        let day = "2026-12-22"
        let missed = ServiceResult(hints: 1, slips: 1, previousStars: 3)
        XCTAssertEqual(missed.added, 0)
        XCTAssertFalse(missed.retryAllowed(mode: .level(37), today: day, orderMissed: false))
        XCTAssertTrue(missed.retryAllowed(mode: .daily(day), today: day, orderMissed: true))
        XCTAssertFalse(missed.retryAllowed(mode: .daily(day), today: "2026-12-23", orderMissed: true))
        let improved = ServiceResult(hints: 0, slips: 0, previousStars: 1)
        XCTAssertEqual(improved.added, 2)
        XCTAssertFalse(improved.canImprove)
        XCTAssertTrue(ServiceResult(hints: 1, slips: 0, previousStars: 1).canImprove)
    }

    func testDailyRetryKeepsBestAdjustedTimeAndPaysOneReward() throws {
        let defaults = storage()
        let day = "2026-12-22"
        let puzzle = try XCTUnwrap(PackStore.shared.daily(day))
        let store = ProgressStore(defaults: defaults)
        let starting = store.state.hints
        store.completeDaily(day, puzzle: puzzle, seconds: 160, hints: 1, stars: 2)
        XCTAssertEqual(store.state.dailyTimes[day], 190)
        store.completeDaily(day, puzzle: puzzle, seconds: 175, keepsake: 1, hints: 0, stars: 3)
        store.completeDaily(day, puzzle: puzzle, seconds: 140, keepsake: 2, hints: 2, stars: 1)
        let loaded = ProgressStore(defaults: defaults)
        XCTAssertEqual(loaded.state.dailyTimes[day], 175)
        XCTAssertEqual(loaded.state.keepsakes[day], 1)
        XCTAssertEqual(loaded.state.hints, starting + 1)
        XCTAssertEqual(loaded.stars(for: puzzle.id), 3)
        XCTAssertEqual(loaded.totalStars, 3)
        XCTAssertEqual(loaded.state.dailyDone, [day])
    }

    func testUpgradeAndBestStarsPersistTogetherAndReplayDoesNotDoubleCount() throws {
        let defaults = storage()
        let store = ProgressStore(defaults: defaults)
        let puzzle = try XCTUnwrap(store.levelPuzzle(1))
        store.completeLevel(1, puzzle: puzzle, seconds: 60, stars: 2)
        XCTAssertEqual(Restaurant.stage(stars: store.totalStars), 0)
        store.completeLevel(1, puzzle: puzzle, seconds: 51, stars: 3)
        store.completeLevel(1, puzzle: puzzle, seconds: 60, stars: 1)
        let loaded = ProgressStore(defaults: defaults)
        XCTAssertEqual(loaded.totalStars, 3)
        XCTAssertEqual(loaded.state.level, 2)
        XCTAssertEqual(Restaurant.stage(stars: loaded.totalStars), 1)
    }
}
