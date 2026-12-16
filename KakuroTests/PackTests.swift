import XCTest
@testable import Kakuro

final class PackTests: XCTestCase {
    func testPacksLoad() {
        let packs = PackStore.shared
        XCTAssertEqual(packs.levelCount, 600)
        XCTAssertEqual(packs.dayCount, 730)
        XCTAssertEqual(packs.level(1)?.id, "L-1")
        XCTAssertEqual(packs.level(1)?.tier, .intro)
        XCTAssertNil(packs.level(0))
        // Past the end the ladder starts over.
        XCTAssertNotNil(packs.level(601))
    }

    /// Every bundled level parses and can be finished by the hint logic alone:
    /// propagation leaves exactly the solution, with no guessing.
    func testFirstOfTier() {
        let packs = PackStore.shared
        XCTAssertTrue(packs.isFirstOfTier(1))
        XCTAssertFalse(packs.isFirstOfTier(2))
        XCTAssertTrue(packs.isFirstOfTier(13), "easy starts after the warm-up")
        let firsts = (1...packs.levelCount).filter { packs.isFirstOfTier($0) }
        XCTAssertEqual(firsts.count, Tier.allCases.count, "each tier opens once")
    }

    func testEveryLevelIsSolvableByLogic() {
        let packs = PackStore.shared
        for number in 1...packs.levelCount {
            guard let puzzle = packs.level(number) else {
                XCTFail("level \(number) does not parse")
                continue
            }
            let empty = [Int](repeating: 0, count: puzzle.cellCount)
            let candidates = Board.candidates(puzzle: puzzle, values: empty)
            XCTAssertEqual(candidates.count, puzzle.cellCount, "level \(number) contradicts")
            guard candidates.count == puzzle.cellCount else { continue }
            let solved = (0..<puzzle.cellCount).allSatisfy { cell in
                !puzzle.white[cell] || (Digits.isSingle(candidates[cell])
                                        && Digits.single(candidates[cell]) == puzzle.solution[cell])
            }
            XCTAssertTrue(solved, "level \(number) needs a guess")
        }
    }

    func testDailies() {
        let packs = PackStore.shared
        let first = packs.daily("2027-01-01")
        XCTAssertEqual(first?.id, "D-2027-01-01")
        // A day outside the bundled range still gets a puzzle, with its own id.
        let early = packs.daily("2026-12-20")
        XCTAssertEqual(early?.id, "D-2026-12-20")
        XCTAssertNotNil(packs.daily("2031-05-05"))
        XCTAssertEqual(PackStore.ordinal(of: "2020-01-02"), 1)
        XCTAssertEqual(PackStore.ordinal(of: "nonsense"), 0)
    }

    func testDayString() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = calendar.date(from: DateComponents(year: 2027, month: 3, day: 9, hour: 12))!
        XCTAssertEqual(PackStore.dayString(date, calendar: calendar), "2027-03-09")
    }
}
