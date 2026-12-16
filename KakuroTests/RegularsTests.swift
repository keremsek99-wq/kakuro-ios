import XCTest
@testable import Kakuro

final class RegularsTests: XCTestCase {
    func testTwelveInOrder() {
        let all = Regulars.all
        XCTAssertEqual(all.count, 12)
        XCTAssertEqual(Set(all.map(\.id)).count, all.count)
        XCTAssertEqual(all.map(\.joinsAt), all.map(\.joinsAt).sorted())
        XCTAssertEqual(Set(all.map(\.joinsAt)).count, all.count, "one regular per milestone")
    }

    func testJoining() {
        XCTAssertTrue(Regulars.joined(served: 0).isEmpty)
        XCTAssertEqual(Regulars.next(served: 0)?.name, "Pip")
        XCTAssertEqual(Regulars.joined(served: 10).map(\.name), ["Pip", "Mabel"])
        XCTAssertEqual(Regulars.newcomers(before: 4, after: 5).map(\.name), ["Pip"])
        XCTAssertTrue(Regulars.newcomers(before: 5, after: 6).isEmpty)
        XCTAssertNil(Regulars.next(served: 250))
    }

    func testEveryoneHasALine() {
        let lines = Regulars.all.map(\.line)
        XCTAssertEqual(Set(lines).count, lines.count)
    }
}
