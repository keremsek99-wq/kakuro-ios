import Foundation
import XCTest
@testable import Kakuro

final class ShopTests: XCTestCase {
    func testRewardedRequestsAreSerializedAndBackOffUntilSuccess() {
        var load = RewardedLoad()
        let now = Date(timeIntervalSince1970: 100)
        XCTAssertEqual(load.begin(now: now), 0)
        XCTAssertNil(load.begin(now: now))
        load.end(success: false, now: now)
        XCTAssertEqual(load.begin(now: now.addingTimeInterval(1)), 1)
        XCTAssertNil(load.begin(now: now.addingTimeInterval(2)))
        load.end(success: false, now: now.addingTimeInterval(2))
        XCTAssertEqual(load.begin(now: now.addingTimeInterval(2)), 4)
        load.end(success: true, now: now.addingTimeInterval(6))
        XCTAssertEqual(load.begin(now: now.addingTimeInterval(6)), 0)
        load.end(success: false, now: now.addingTimeInterval(6))
        XCTAssertEqual(load.begin(now: now.addingTimeInterval(6)), 2)
    }

    func testNoFillCannotBlockAWholeSession() {
        var load = RewardedLoad()
        var now = Date(timeIntervalSince1970: 1_000)
        for _ in 0..<12 {
            let delay = load.begin(now: now) ?? .infinity
            XCTAssertLessThanOrEqual(delay, 30)
            now = now.addingTimeInterval(delay)
            load.end(success: false, now: now)
        }
        XCTAssertEqual(load.begin(now: now.addingTimeInterval(31)), 0)
    }

    func testOnlyMissingStoreProductsAreRequestedAgain() {
        let small = HintPack.small.rawValue
        let medium = HintPack.medium.rawValue
        XCTAssertEqual(Store.missingProducts(hasNoAdsPrice: true, packs: [small]), [medium])
        XCTAssertEqual(Store.missingProducts(hasNoAdsPrice: false, packs: [small, medium]), [Store.noAdsID])
        XCTAssertEqual(Store.missingProducts(hasNoAdsPrice: true, packs: [small, medium]), [])
    }
}
