import XCTest
@testable import Boundays

/// Calendar-year and fiscal-year thresholds, UK tax year, and the US Substantial Presence Test.
final class TaxWindowTests: XCTestCase {
    func testCalendarYearResetsOnFirstJanuary() {
        let rule = RulePreset.tax183Calendar.rule(country: "ES")
        let e = engine(today: d(2027, 1, 10), stay("ES", d(2026, 12, 20), d(2027, 1, 10)))
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 12, 31)), 12)
        XCTAssertEqual(e.daysUsed(rule, on: d(2027, 1, 10)), 10)
    }

    func testThresholdIsBreachedOnTheDayYouReachIt() {
        let rule = RulePreset.tax183Calendar.rule(country: "ES")
        let e = engine(today: d(2026, 12, 31), stay("ES", d(2026, 1, 1), d(2026, 7, 2)))
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 7, 1)), 182)
        XCTAssertFalse(e.isBreached(rule, on: d(2026, 7, 1)))
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 7, 2)), 183)
        XCTAssertTrue(e.isBreached(rule, on: d(2026, 7, 2)))
    }

    func testLeapYearHasThe366thDay() {
        let rule = RulePreset.tax183Calendar.rule(country: "ES")
        let e = engine(today: d(2028, 12, 31), stay("ES", d(2028, 1, 1), d(2028, 12, 31)))
        XCTAssertEqual(e.daysUsed(rule), 366)
    }

    func testCalendarYearCounterNeverReachesTheLimitBeforeItResets() {
        let rule = RulePreset.tax183Calendar.rule(country: "SG")
        let e = engine(today: d(2026, 12, 28), stay("SG", d(2026, 8, 9)))
        XCTAssertEqual(e.daysUsed(rule), 142)
        XCTAssertEqual(e.daysLeft(rule), 41)
        XCTAssertEqual(e.leaveBy(rule), .notReached(before: d(2027, 1, 1)))
        XCTAssertEqual(e.earnBack(rule), .windowResets(d(2027, 1, 1)))
    }

    func testRolling365CrossesTheThresholdAcrossNewYear() {
        let rule = RulePreset.tax183Rolling365.rule(country: "SG")
        let e = engine(today: d(2026, 12, 28), stay("SG", d(2026, 8, 9)))
        XCTAssertEqual(e.daysUsed(rule), 142)
        // 183 is reached on 7 Feb, so 6 Feb is the last day under the line.
        XCTAssertEqual(e.leaveBy(rule), .lastSafeDay(d(2027, 2, 6)))
    }

    func testFiscalYearStartingInApril() {
        let rule = RulePreset.indiaResidency182.rule(country: "")
        let e = engine(today: d(2026, 4, 10), stay("IN", d(2026, 3, 25), d(2026, 4, 10)))
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 3, 31)), 7)   // 25–31 March
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 4, 1)), 1)
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 4, 10)), 10)
        XCTAssertEqual(e.earnBack(rule), .windowResets(d(2027, 4, 1)))
    }

    func testUKTaxYearStartsOnSixApril() {
        let rule = RulePreset.ukSRT183.rule(country: "")
        let e = engine(today: d(2026, 4, 20), stay("GB", d(2026, 3, 25), d(2026, 4, 10)))
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 4, 5)), 12)   // nights of 25 Mar … 5 Apr
        XCTAssertEqual(e.daysUsed(rule, on: d(2026, 4, 10)), 4)   // nights of 6 … 9 Apr
        XCTAssertEqual(e.earnBack(rule), .windowResets(d(2027, 4, 6)))
    }

    func testUKCountsMidnightsSoDepartureDayIsFree() {
        let rule = RulePreset.ukSRT183.rule(country: "")
        let e = engine(today: d(2026, 10, 1), stay("GB", d(2026, 4, 6)))
        XCTAssertEqual(e.daysUsed(rule), 179)   // 6 Apr … 1 Oct inclusive, tonight assumed
    }

    // MARK: Substantial Presence Test

    private let spt = RulePreset.usSubstantialPresence.rule(country: "")

    func testSPTWeightsPriorYearsByThirdAndSixth() {
        let e = engine(today: d(2026, 5, 30),
                       stay("US", d(2024, 1, 1), d(2024, 2, 29)),   // 60 days
                       stay("US", d(2025, 1, 1), d(2025, 3, 31)),   // 90 days
                       stay("US", d(2026, 1, 1)))                   // 150 days to 30 May
        XCTAssertEqual(e.daysUsed(spt), 190)   // 150 + 90/3 + 60/6
        XCTAssertTrue(e.isBreached(spt))
    }

    func testSPTExactly183IsMet() {
        let e = engine(today: d(2026, 5, 30),
                       stay("US", d(2024, 1, 1), d(2024, 1, 18)),   // 18 → 3
                       stay("US", d(2025, 1, 1), d(2025, 3, 31)),   // 90 → 30
                       stay("US", d(2026, 1, 1)))                   // 150
        XCTAssertEqual(e.daysUsed(spt), 183)
        XCTAssertTrue(e.isBreached(spt))
    }

    func testSPTOneDayShortIsNotMet() {
        let e = engine(today: d(2026, 5, 29),
                       stay("US", d(2024, 1, 1), d(2024, 1, 18)),
                       stay("US", d(2025, 1, 1), d(2025, 3, 31)),
                       stay("US", d(2026, 1, 1)))
        XCTAssertEqual(e.daysUsed(spt), 182)
        XCTAssertFalse(e.isBreached(spt))
        XCTAssertEqual(e.daysLeft(spt), 1)
    }

    func testSPTNeedsAtLeast31DaysInTheCurrentYear() {
        let e = engine(today: d(2026, 1, 20),
                       stay("US", d(2024, 1, 1), d(2024, 12, 31)),   // 366 days
                       stay("US", d(2025, 1, 1), d(2025, 12, 31)),   // 365 days
                       stay("US", d(2026, 1, 1)))                    // 20 days
        XCTAssertEqual(e.daysUsed(spt), 202)    // 20 + 365/3 + 366/6, rounded down
        XCTAssertFalse(e.isBreached(spt))       // only 20 days this year
        XCTAssertTrue(engine(today: d(2026, 2, 1),
                             stay("US", d(2024, 1, 1), d(2024, 12, 31)),
                             stay("US", d(2025, 1, 1), d(2025, 12, 31)),
                             stay("US", d(2026, 1, 1))).isBreached(spt))   // 32 days this year
    }

    func testSPTResetsToTheNextCalendarYear() {
        let e = engine(today: d(2026, 5, 29), stay("US", d(2026, 1, 1)))
        XCTAssertEqual(e.earnBack(spt), .windowResets(d(2027, 1, 1)))
    }
}
