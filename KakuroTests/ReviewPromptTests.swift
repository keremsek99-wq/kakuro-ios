import XCTest
@testable import Kakuro

@MainActor
final class ReviewPromptTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 24 * 60 * 60

    private func storage() -> UserDefaults {
        let name = "otto-review-\(UUID().uuidString)"
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
        return UserDefaults(suiteName: name)!
    }

    func testNeedsFourSolvesAndAFullDay() {
        let prompt = ReviewPrompt(defaults: storage(), version: "1.0")
        XCTAssertFalse(prompt.isDue(solved: 9, now: start), "no launch recorded yet")
        prompt.recordLaunch(now: start)
        XCTAssertFalse(prompt.isDue(solved: 3, now: start + day))
        XCTAssertFalse(prompt.isDue(solved: 4, now: start + day - 1))
        XCTAssertTrue(prompt.isDue(solved: 4, now: start + day))
    }

    func testLaterLaunchesKeepTheFirstDate() {
        let prompt = ReviewPrompt(defaults: storage(), version: "1.0")
        prompt.recordLaunch(now: start)
        prompt.recordLaunch(now: start + day)
        XCTAssertTrue(prompt.isDue(solved: 4, now: start + day))
    }

    func testAsksOncePerVersionAndCounts() {
        let defaults = storage()
        let old = ReviewPrompt(defaults: defaults, version: "1.0")
        old.recordLaunch(now: start)
        old.markShown()
        XCTAssertFalse(old.isDue(solved: 50, now: start + 30 * day))
        let new = ReviewPrompt(defaults: defaults, version: "1.1")
        XCTAssertTrue(new.isDue(solved: 50, now: start + 30 * day))
        new.markShown()
        XCTAssertEqual(new.shownCount, 2)
    }
}
