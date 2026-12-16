import XCTest
@testable import Kakuro

@MainActor
final class ProgressTests: XCTestCase {
    private func fresh() -> (ProgressStore, UserDefaults) {
        let name = "kakuro-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (ProgressStore(defaults: defaults), defaults)
    }

    private func small() -> Puzzle {
        Puzzle(id: "L-1", tier: .intro, rows: 3, cols: 3, mask: ["###", "#..", "#.."], solution: "1324")!
    }

    func testStartsAtLevelOneWithHints() {
        let (store, _) = fresh()
        XCTAssertEqual(store.state.level, 1)
        XCTAssertEqual(store.state.hints, ProgressStore.startingHints)
    }

    func testCompleteLevelAdvancesAndPersists() {
        let (store, defaults) = fresh()
        XCTAssertFalse(store.completeLevel(1, puzzle: small(), seconds: 80), "a first time is not a new best")
        XCTAssertEqual(store.state.level, 2)
        XCTAssertTrue(store.completeLevel(2, puzzle: small(), seconds: 60))
        XCTAssertFalse(store.completeLevel(3, puzzle: small(), seconds: 70))
        // Replaying an old level does not move the ladder back.
        store.completeLevel(1, puzzle: small(), seconds: 90)
        XCTAssertEqual(store.state.level, 4)
        let reloaded = ProgressStore(defaults: defaults)
        XCTAssertEqual(reloaded.state.level, 4)
        XCTAssertEqual(reloaded.state.bestSeconds["intro"], 60)
        XCTAssertEqual(reloaded.state.solvedCount, 4)
    }

    func testSavedBoards() {
        let (store, defaults) = fresh()
        var board = Board(puzzle: small())
        store.save(board, seconds: 5)
        XCTAssertNil(store.saved(for: "L-1"), "an untouched board is not saved")
        board.place(1, at: 4)
        store.save(board, seconds: 12)
        XCTAssertEqual(ProgressStore(defaults: defaults).saved(for: "L-1")?.seconds, 12)
        store.completeLevel(1, puzzle: small(), seconds: 30)
        XCTAssertNil(store.saved(for: "L-1"))
    }

    func testHints() {
        let (store, _) = fresh()
        for _ in 0..<ProgressStore.startingHints { XCTAssertTrue(store.useHint()) }
        XCTAssertFalse(store.useHint())
        XCTAssertTrue(store.addPurchasedHints(20, transaction: "a"))
        XCTAssertFalse(store.addPurchasedHints(20, transaction: "a"), "the same purchase twice")
        XCTAssertEqual(store.state.hints, 20)
    }

    func testRewardedHintsHaveADailyCap() {
        let (store, _) = fresh()
        for _ in 0..<ProgressStore.rewardedPerDay {
            XCTAssertTrue(store.canWatchForHints(today: "2027-01-01"))
            store.addRewardedHints(today: "2027-01-01")
        }
        XCTAssertFalse(store.canWatchForHints(today: "2027-01-01"))
        XCTAssertTrue(store.canWatchForHints(today: "2027-01-02"))
    }

    func testDailyStreak() {
        let (store, _) = fresh()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2027, month: 1, day: 10, hour: 12))!
        XCTAssertEqual(store.dailyStreak(today: today, calendar: calendar), 0)
        store.completeDaily("2027-01-08", puzzle: small(), seconds: 50)
        store.completeDaily("2027-01-09", puzzle: small(), seconds: 50)
        XCTAssertEqual(store.dailyStreak(today: today, calendar: calendar), 2, "today is still open")
        store.completeDaily("2027-01-10", puzzle: small(), seconds: 50)
        XCTAssertEqual(store.dailyStreak(today: today, calendar: calendar), 3)
        XCTAssertTrue(store.isDailyDone("2027-01-10"))
    }

    func testDailyGivesAHintOnce() {
        let (store, _) = fresh()
        let start = store.state.hints
        store.completeDaily("2027-01-10", puzzle: small(), seconds: 50)
        XCTAssertEqual(store.state.hints, start + ProgressStore.dailyRewardHints)
        store.completeDaily("2027-01-10", puzzle: small(), seconds: 40)
        XCTAssertEqual(store.state.hints, start + ProgressStore.dailyRewardHints, "replaying the same day gives nothing")
    }

    func testStars() {
        XCTAssertEqual(ProgressStore.stars(hints: 0, slips: 0), 3)
        XCTAssertEqual(ProgressStore.stars(hints: 2, slips: 0), 2)
        XCTAssertEqual(ProgressStore.stars(hints: 1, slips: 4), 1)
        let (store, defaults) = fresh()
        XCTAssertEqual(store.stars(for: "L-1"), 0)
        XCTAssertFalse(store.state.reminders)
        store.recordStars(2, for: "L-1")
        store.recordStars(1, for: "L-1")
        XCTAssertEqual(store.stars(for: "L-1"), 2, "the best result is kept")
        XCTAssertEqual(ProgressStore(defaults: defaults).stars(for: "L-1"), 2)
    }

    func testOlderSavesStillLoad() throws {
        let name = "kakuro-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        // A save written before stars existed.
        defaults.set(Data(#"{"level":7,"hints":3}"#.utf8), forKey: "progress.v1")
        let store = ProgressStore(defaults: defaults)
        XCTAssertEqual(store.state.level, 7)
        XCTAssertEqual(store.state.hints, 3)
        XCTAssertTrue(store.state.showMistakes)
        XCTAssertEqual(store.stars(for: "L-1"), 0)
    }

    func testDailyScore() {
        XCTAssertEqual(GameCenter.dailyScore(seconds: 100, hints: 0), 100)
        XCTAssertEqual(GameCenter.dailyScore(seconds: 100, hints: 2), 160)
        XCTAssertEqual(GameCenter.dailyScore(seconds: 0, hints: 0), 1)
    }

    func testTotalStars() {
        let (store, _) = fresh()
        store.recordStars(3, for: "L-1")
        store.recordStars(2, for: "L-2")
        XCTAssertEqual(store.totalStars, 5)
    }

    func testAdPolicy() {
        XCTAssertFalse(AdPolicy.interstitialAllowed(level: 5, noAds: false, secondsSinceLast: 999, levelsSinceLast: 9))
        XCTAssertTrue(AdPolicy.interstitialAllowed(level: 6, noAds: false, secondsSinceLast: 150, levelsSinceLast: 1))
        XCTAssertFalse(AdPolicy.interstitialAllowed(level: 6, noAds: false, secondsSinceLast: 149, levelsSinceLast: 1))
        XCTAssertFalse(AdPolicy.interstitialAllowed(level: 60, noAds: true, secondsSinceLast: 999, levelsSinceLast: 9))
        XCTAssertFalse(AdPolicy.mayStartAds(tracking: .notDetermined))
        XCTAssertTrue(AdPolicy.allowsPersonalizedAds(tracking: .authorized))
        XCTAssertFalse(AdPolicy.allowsPersonalizedAds(tracking: .denied))
    }
    func testReminderDates() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let morning = calendar.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: 9))!
        let late = calendar.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: 21))!

        let open = Reminders.fireDates(todayDone: false, now: morning, calendar: calendar)
        XCTAssertEqual(open.count, Reminders.daysAhead)
        XCTAssertEqual(calendar.component(.day, from: open[0]), 5, "today's special still waits")
        XCTAssertEqual(calendar.component(.hour, from: open[0]), Reminders.hour)

        let done = Reminders.fireDates(todayDone: true, now: morning, calendar: calendar)
        XCTAssertEqual(calendar.component(.day, from: done[0]), 6, "a finished day gets no nudge")
        XCTAssertEqual(done.count, Reminders.daysAhead)

        let after = Reminders.fireDates(todayDone: false, now: late, calendar: calendar)
        XCTAssertEqual(calendar.component(.day, from: after[0]), 6, "never in the past")
    }

    func testReminderSwitch() {
        let (store, defaults) = fresh()
        XCTAssertFalse(store.state.reminders)
        XCTAssertFalse(store.state.reminderOffered)
        store.markReminderOffered()
        XCTAssertTrue(store.state.reminderOffered)
        store.setReminders(true)
        XCTAssertTrue(ProgressStore(defaults: defaults).state.reminders)
    }
}
