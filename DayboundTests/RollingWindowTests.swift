import XCTest
@testable import Daybound

/// Schengen 90/180 and other rolling windows.
final class RollingWindowTests: XCTestCase {
    private let schengen = RulePreset.schengen90_180.rule(country: "")

    func testNinetyDaysUsesTheWholeAllowance() {
        let e = engine(today: d(2026, 3, 31), stay("ES", d(2026, 1, 1), d(2026, 3, 31)))
        XCTAssertEqual(e.daysUsed(schengen), 90)
        XCTAssertEqual(e.daysLeft(schengen), 0)
        XCTAssertFalse(e.isBreached(schengen))
    }

    func testNinetyFirstDayIsAnOverstay() {
        let e = engine(today: d(2026, 4, 1), stay("ES", d(2026, 1, 1), d(2026, 4, 1)))
        XCTAssertEqual(e.daysUsed(schengen), 91)
        XCTAssertEqual(e.daysLeft(schengen), -1)
        XCTAssertTrue(e.isBreached(schengen))
        XCTAssertEqual(e.leaveBy(schengen), .alreadyBreached)
    }

    func testDaysRollOffOneByOneAfterTheWindowPasses() {
        let e = engine(today: d(2026, 3, 31), stay("ES", d(2026, 1, 1), d(2026, 3, 31)))
        XCTAssertEqual(e.daysUsed(schengen, on: d(2026, 6, 29)), 90)   // 1 Jan is still the 180th day back
        XCTAssertEqual(e.daysUsed(schengen, on: d(2026, 6, 30)), 89)
        XCTAssertEqual(e.daysUsed(schengen, on: d(2026, 7, 1)), 88)
        XCTAssertEqual(e.earnBack(schengen), .rollsOff(d(2026, 6, 30)))
        XCTAssertEqual(e.earnBackDate(schengen), d(2026, 6, 30))
    }

    func testWindowAcrossALeapDay() {
        let e = engine(today: d(2028, 3, 5), stay("ES", d(2028, 2, 20), d(2028, 3, 5)))
        XCTAssertEqual(e.daysUsed(schengen), 15)   // 10 days in Feb (incl. 29 Feb) + 5 in March
    }

    func testRolling365AcrossALeapDay() {
        let rule = RulePreset.tax183Rolling365.rule(country: "ES")
        let e = engine(today: d(2028, 3, 1), stay("ES", d(2027, 3, 1), d(2027, 3, 10)))
        XCTAssertEqual(d(2028, 2, 29) - d(2027, 3, 1), 365)       // the leap day takes a slot in the year
        XCTAssertEqual(e.daysUsed(rule, on: d(2028, 2, 28)), 10)  // window still starts 1 Mar 2027
        XCTAssertEqual(e.daysUsed(rule, on: d(2028, 2, 29)), 9)   // starts 2 Mar 2027
        XCTAssertEqual(e.daysUsed(rule, on: d(2028, 3, 1)), 8)
    }

    func testDaysLeftIsLimitMinusUsedBeforeAnyStay() {
        let e = engine(today: d(2026, 1, 1))
        XCTAssertEqual(e.daysUsed(schengen), 0)
        XCTAssertEqual(e.daysLeft(schengen), 90)
        XCTAssertNil(e.earnBack(schengen))
    }

    func testUAE90Within180() {
        let uae = RulePreset.uae90_180.rule(country: "")
        let e = engine(today: d(2026, 3, 31), stay("AE", d(2026, 1, 1), d(2026, 3, 31)))
        XCTAssertEqual(e.daysUsed(uae), 90)
        XCTAssertEqual(e.daysLeft(uae), 0)
    }

    // The wireframe's "Schengen nomad" sample: 61 of 90 used, 29 left, leave by 26 Jan 2027.
    func testWireframeSchengenPersona() {
        let e = engine(today: d(2026, 12, 28),
                       stay("IN", d(2026, 8, 14), d(2026, 10, 8)),
                       stay("FR", d(2026, 10, 9), d(2026, 10, 30)),
                       stay("PT", d(2026, 11, 3), d(2026, 11, 24)),
                       stay("ES", d(2026, 12, 12)))
        XCTAssertEqual(e.daysUsed(schengen), 61)
        XCTAssertEqual(e.daysLeft(schengen), 29)
        XCTAssertEqual(e.leaveBy(schengen), .lastSafeDay(d(2027, 1, 26)))
        XCTAssertEqual(e.earnBackDate(schengen), d(2027, 4, 7))   // 9 Oct + 180 days
    }

    func testLeaveByWhenLeavingTodayIsTheLastSafeDay() {
        let e = engine(today: d(2026, 3, 31), stay("ES", d(2026, 1, 1)))
        XCTAssertEqual(e.leaveBy(schengen), .lastSafeDay(d(2026, 3, 31)))
    }

    func testLeaveByForSomeoneNotInTheZoneAssumesArrivalTomorrow() {
        let e = engine(today: d(2026, 1, 1), stay("IN", d(2025, 12, 1)))
        XCTAssertEqual(e.leaveBy(schengen), .lastSafeDay(d(2026, 1, 2) + 89))
    }
}
