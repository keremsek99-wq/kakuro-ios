import XCTest
@testable import Kakuro

@MainActor
final class ScoreSyncTests: XCTestCase {
    private let today = "2027-02-09"
    private let tomorrow = "2027-02-10"

    private func storage() -> UserDefaults {
        let name = "score-sync-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    func testSuccessOnlyAcknowledgesItsOwnBoardAndPlayer() throws {
        let defaults = storage()
        let totals = [GameCenter.starsBoard: 9, GameCenter.lunchesBoard: 3]
        defaults.set(totals, forKey: "gcSentTotals") // Pre-upgrade data was never verified.
        let queue = ScoreSync(defaults: defaults)
        let jobs = queue.begin(playerID: "A", today: today, totals: totals)
        XCTAssertEqual(jobs.count, 2)
        let stars = try XCTUnwrap(jobs.first { $0.board == GameCenter.starsBoard })
        let lunches = try XCTUnwrap(jobs.first { $0.board == GameCenter.lunchesBoard })
        XCTAssertTrue(queue.begin(playerID: "A", today: today, totals: totals).isEmpty)
        XCTAssertEqual(queue.begin(playerID: "B", today: today, totals: totals).count, 2)
        XCTAssertFalse(queue.complete(lunches, succeeded: false))
        XCTAssertFalse(queue.complete(stars, succeeded: true))

        let relaunched = ScoreSync(defaults: defaults)
        XCTAssertEqual(relaunched.begin(playerID: "A", today: today, totals: totals), [lunches])
        XCTAssertEqual(relaunched.begin(playerID: "B", today: today, totals: totals).count, 2)
        relaunched.complete(lunches, succeeded: true)
        XCTAssertTrue(relaunched.begin(playerID: "A", today: tomorrow, totals: totals).isEmpty)
    }

    func testNewTotalDuringFlightSurvivesOldAcknowledgement() throws {
        let queue = ScoreSync(defaults: storage())
        let board = GameCenter.starsBoard
        let job = try XCTUnwrap(queue.begin(playerID: "A", today: today, totals: [board: 7]).first)
        XCTAssertTrue(queue.begin(playerID: "A", today: today, totals: [board: 10]).isEmpty)
        XCTAssertTrue(queue.complete(job, succeeded: true))
        let next = try XCTUnwrap(queue.begin(playerID: "A", today: today, totals: [:]).first)
        XCTAssertEqual(next.value, 10)
        queue.complete(next, succeeded: true)
        XCTAssertTrue(queue.begin(playerID: "A", today: today, totals: [board: 10]).isEmpty)
    }

    func testBestPendingDailySurvivesFailureAndRelaunch() throws {
        let defaults = storage()
        let queue = ScoreSync(defaults: defaults)
        let first = try XCTUnwrap(queue.begin(playerID: "A", today: today, totals: [:], daily: (today, 90)).first)
        XCTAssertTrue(queue.begin(playerID: "A", today: today, totals: [:], daily: (today, 70)).isEmpty)
        XCTAssertTrue(queue.complete(first, succeeded: false))

        let relaunched = ScoreSync(defaults: defaults)
        XCTAssertTrue(relaunched.begin(playerID: "B", today: today, totals: [:]).isEmpty)
        let best = try XCTUnwrap(relaunched.begin(playerID: "A", today: today, totals: [:], daily: (today, 80)).first)
        XCTAssertEqual(best.value, 70)
        XCTAssertEqual(best.board, GameCenter.dailyBoard)
        XCTAssertFalse(relaunched.complete(best, succeeded: false))
        XCTAssertEqual(relaunched.begin(playerID: "A", today: today, totals: [:]), [best])
        relaunched.complete(best, succeeded: true)
        XCTAssertTrue(relaunched.begin(playerID: "A", today: today, totals: [:], daily: (today, 71)).isEmpty)
    }

    func testLateDailyCallbackCannotAffectNewDay() throws {
        let queue = ScoreSync(defaults: storage())
        let old = try XCTUnwrap(queue.begin(playerID: "A", today: today, totals: [:], daily: (today, 30)).first)
        XCTAssertTrue(queue.begin(playerID: "A", today: tomorrow, totals: [:], daily: (today, 20)).isEmpty)
        let new = try XCTUnwrap(queue.begin(playerID: "A", today: tomorrow, totals: [:], daily: (tomorrow, 80)).first)
        XCTAssertFalse(queue.complete(old, succeeded: true))
        queue.complete(new, succeeded: true)
        XCTAssertTrue(queue.begin(playerID: "A", today: tomorrow, totals: [:], daily: (tomorrow, 90)).isEmpty)
        XCTAssertEqual(queue.begin(playerID: "A", today: tomorrow, totals: [:], daily: (tomorrow, 60)).first?.value, 60)
    }
}
