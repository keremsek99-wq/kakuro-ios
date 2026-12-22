import XCTest
@testable import Kakuro

final class CounterStyleTests: XCTestCase {
    func testAwningUnlocksExactlyAtItsMilestone() {
        for style in CounterStyle.allCases where style != .district {
            let stars = style.requiredStars
            XCTAssertTrue(Restaurant.milestones.contains(stars))
            XCTAssertEqual(CounterStyle.resolved(raw: style.rawValue, stars: stars - 1), .district)
            XCTAssertEqual(CounterStyle.resolved(raw: style.rawValue, stars: stars), style)
            XCTAssertEqual(CounterStyle.resolved(raw: style.rawValue, stars: stars + 1000), style)
        }
        XCTAssertEqual(CounterStyle.resolved(raw: "removed", stars: 1_500), .district)
        XCTAssertEqual(CounterStyle.resolved(raw: "district", stars: 0), .district)
    }

    func testNextUpgradeIsAlwaysUnearned() {
        let thresholds = Restaurant.milestones
        for (index, stars) in thresholds.enumerated() {
            XCTAssertEqual(CounterStyle.nextGoal(stars: stars - 1), stars)
            XCTAssertEqual(Restaurant.stage(stars: stars), index + 1)
            XCTAssertNotEqual(CounterStyle.upgrade(at: index), CounterStyle.upgrade(at: index + 1))
        }
        XCTAssertNil(CounterStyle.nextGoal(stars: 1_500))
        XCTAssertNil(CounterStyle.nextGoal(stars: 3_000))
    }
}
