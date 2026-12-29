import XCTest
@testable import Daybound

/// The safe-stay calculator: pick an entry date and a length, get valid / invalid.
final class SafeStayTests: XCTestCase {
    private let schengen = RulePreset.schengen90_180.rule(country: "")

    func testStayThatUsesExactlyTheRemainingDaysIsValid() {
        let e = engine(today: d(2026, 3, 2), stay("FR", d(2026, 1, 1), d(2026, 3, 1)))   // 60 days used
        let check = e.isStayValid(schengen, entry: d(2026, 4, 1), length: 30)
        XCTAssertTrue(check.isValid)
        XCTAssertNil(check.firstBreach)
        XCTAssertEqual(check.maxValidLength, 30)
    }

    func testOneDayTooLongIsInvalidAndNamesTheBreachDay() {
        let e = engine(today: d(2026, 3, 2), stay("FR", d(2026, 1, 1), d(2026, 3, 1)))
        let check = e.isStayValid(schengen, entry: d(2026, 4, 1), length: 31)
        XCTAssertFalse(check.isValid)
        XCTAssertEqual(check.firstBreach, d(2026, 5, 1))
        XCTAssertEqual(check.maxValidLength, 30)
    }

    func testLaterEntryRecoversDaysAsTheWindowRollsOn() {
        let e = engine(today: d(2026, 3, 2), stay("FR", d(2026, 1, 1), d(2026, 3, 1)))
        let check = e.isStayValid(schengen, entry: d(2026, 8, 1), length: 90)
        XCTAssertTrue(check.isValid)   // the winter days have long left the 180-day window
    }

    func testThresholdRuleIsBrokenByReachingTheLine() {
        let rule = RulePreset.tax183Calendar.rule(country: "SG")
        let e = engine(today: d(2026, 7, 15), stay("SG", d(2026, 1, 1), d(2026, 6, 30)))   // 181 days
        XCTAssertTrue(e.isStayValid(rule, entry: d(2026, 8, 1), length: 1).isValid)         // 182
        let two = e.isStayValid(rule, entry: d(2026, 8, 1), length: 2)                      // 183
        XCTAssertFalse(two.isValid)
        XCTAssertEqual(two.firstBreach, d(2026, 8, 2))
        XCTAssertEqual(two.maxValidLength, 1)
    }

    func testPerVisitStayIsCappedAtTheVisitLimit() {
        let thailand = RulePreset.thailand60.rule(country: "")
        let e = engine(today: d(2026, 1, 1))
        XCTAssertTrue(e.isStayValid(thailand, entry: d(2026, 3, 1), length: 60).isValid)
        XCTAssertFalse(e.isStayValid(thailand, entry: d(2026, 3, 1), length: 61).isValid)
        XCTAssertEqual(e.isStayValid(thailand, entry: d(2026, 3, 1), length: 10).maxValidLength, 60)
    }

    func testPlannedTripsLaterInTheWindowAreProtected() {
        // A planned 40-day trip in June means a 60-day April stay would push the June trip over 90.
        let e = engine(today: d(2026, 3, 1), stay("FR", d(2026, 6, 1), d(2026, 7, 10)))
        let check = e.isStayValid(schengen, entry: d(2026, 4, 1), length: 60)
        XCTAssertFalse(check.isValid)
        XCTAssertEqual(check.maxValidLength, 50)
    }
}
