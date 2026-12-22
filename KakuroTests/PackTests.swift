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
        XCTAssertEqual(packs.level(601)?.solution, packs.level(1)?.solution)
        XCTAssertEqual(packs.level(601)?.id, "L-601")
        XCTAssertEqual(packs.level(637, legacy: true)?.id, "L-637")
    }

    func testLegacyLevelsRestoreOriginalLayoutAndSolution() throws {
        let packs = PackStore.shared
        let old = try XCTUnwrap(packs.level(37, legacy: true))
        let current = try XCTUnwrap(packs.level(37))
        XCTAssertEqual(old.id, current.id)
        XCTAssertNotEqual(old.white, current.white)
        XCTAssertEqual(old.whiteCells.map { String(old.solution[$0]) }.joined(), "179426351968431652879")
        XCTAssertEqual(packs.level(3, legacy: true)?.solution, packs.level(5)?.solution)
        XCTAssertEqual(packs.level(121, legacy: true)?.tier, .hard)
        XCTAssertEqual(packs.level(1, legacy: true)?.solution, packs.level(1)?.solution)
    }

    func testFirstOfTier() {
        let packs = PackStore.shared
        XCTAssertTrue(packs.isFirstOfTier(1))
        XCTAssertFalse(packs.isFirstOfTier(2))
        XCTAssertTrue(packs.isFirstOfTier(13), "easy starts after the warm-up")
        let firsts = (1...packs.levelCount).filter { packs.isFirstOfTier($0) }
        XCTAssertEqual(firsts, [1, 13, 121, 125])
        XCTAssertEqual(packs.level(121)?.tier, .medium)
        XCTAssertEqual(packs.level(125)?.tier, .hard)
    }

    func testEasyBoardsHaveAnOpeningMoveAndRotateLayouts() throws {
        var layouts: [[Bool]] = []
        for number in 13...120 {
            let puzzle = try XCTUnwrap(PackStore.shared.level(number))
            XCTAssertEqual(puzzle.tier, .easy)
            let board = Board(puzzle: puzzle)
            XCTAssertTrue(puzzle.whiteCells.contains { board.fittingDigits(at: $0).count == 1 },
                          "no opening single at \(number)")
            XCTAssertFalse(layouts.suffix(4).contains(puzzle.white), "layout repeats at \(number)")
            layouts.append(puzzle.white)
        }
        XCTAssertEqual(Set(layouts).count, 12)
    }

    /// When learning the game or first seeing a larger medium or hard board,
    /// the keypad alone should always offer a single-candidate move somewhere.
    func testTeachingBoardsCanBeSolvedWithSingleCandidates() throws {
        for number in [1, 2, 3, 4, 121, 125] {
            let puzzle = try XCTUnwrap(PackStore.shared.level(number))
            var board = Board(puzzle: puzzle)
            for _ in 0..<puzzle.whiteCount {
                let next = puzzle.whiteCells.first {
                    board.values[$0] == 0 && board.fittingDigits(at: $0).count == 1
                }
                let cell = try XCTUnwrap(next, "no single left on \(number)")
                let digit = try XCTUnwrap(board.fittingDigits(at: cell).first)
                board.place(digit, at: cell)
            }
            XCTAssertTrue(board.isSolved, "single choices failed at \(number)")
        }
    }

    /// Every bundled level parses and can be finished by the hint logic alone:
    /// propagation leaves exactly the solution, with no guessing.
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
