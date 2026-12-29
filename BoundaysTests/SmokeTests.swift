import XCTest
@testable import Boundays

final class SmokeTests: XCTestCase {
    func testEveryMoodHasAccessibilityLabel() {
        for mood in MiloMood.allCases {
            XCTAssertFalse(mood.accessibilityLabel.isEmpty)
        }
    }
}
