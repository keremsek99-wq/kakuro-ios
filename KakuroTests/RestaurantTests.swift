import XCTest
@testable import Kakuro

final class RestaurantTests: XCTestCase {
    func testAVisitDoesNotChangeWhenAnotherSeatUnlocks() throws {
        let day = "2027-03-09"
        let puzzle = try XCTUnwrap(PackStore.shared.daily(day))
        XCTAssertNil(RegularOrder.make(day: day, puzzle: puzzle, served: 4))
        let order = try XCTUnwrap(RegularOrder.make(day: day, puzzle: puzzle, served: 5))
        XCTAssertEqual(order, RegularOrder.make(day: day, puzzle: puzzle, served: 250))
        XCTAssertTrue(puzzle.runs.contains(order.run))
        XCTAssertFalse(order.met(on: Board(puzzle: puzzle)))
        for cell in [order.run.cells[0], try XCTUnwrap(puzzle.whiteCells.first { !order.run.cells.contains($0) })] {
            var board = Board(puzzle: puzzle)
            board.apply(Hint(kind: .logic, cell: cell, digit: puzzle.solution[cell]))
            for other in puzzle.whiteCells where other != cell { board.place(puzzle.solution[other], at: other) }
            XCTAssertTrue(board.isSolved)
            XCTAssertEqual(order.met(on: board), cell != order.run.cells[0])
        }
    }

    func testWeekRolloverKeepsAward() {
        var earned = ["2026-12-28": 2, "2026-12-30": 4, "2027-01-03": 8, "2027-01-04": 9]
        let guest = Restaurant.weekGuest(day: "2027-01-03")
        XCTAssertEqual(Restaurant.weekGuest(day: "2026-12-28"), guest)
        XCTAssertNotEqual(Restaurant.weekGuest(day: "2027-01-04"), guest)
        XCTAssertEqual(Restaurant.weekCount(day: "2027-01-02", keepsakes: earned), 3)
        XCTAssertEqual(Restaurant.weekCount(day: "2027-01-04", keepsakes: earned), 1)
        XCTAssertEqual(Restaurant.badges(keepsakes: earned), [guest])
        earned["2026-12-31"] = 1
        XCTAssertEqual(Restaurant.badges(keepsakes: earned), [guest])
    }

    func testCounterAndStreetBoundaries() {
        XCTAssertEqual(Restaurant.stage(stars: 2), 0)
        XCTAssertEqual(Restaurant.stage(stars: 3), 1)
        XCTAssertEqual(Restaurant.stage(stars: 1_800), Restaurant.milestones.count)
        XCTAssertEqual(Restaurant.block(25), 0)
        XCTAssertEqual(Restaurant.block(26), 1)
        XCTAssertEqual(Restaurant.block(600), 23)
        XCTAssertEqual(Restaurant.block(601), 24)
    }
}
