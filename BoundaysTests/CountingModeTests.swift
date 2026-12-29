import XCTest
@testable import Boundays

/// Arrival/departure, overnight and full-day counting, plus same-day border crossings.
final class CountingModeTests: XCTestCase {
    private func rule(_ mode: CountingMode, _ country: String) -> CountingRule {
        CountingRule(scope: .country(country), limit: 365, window: .calendarYear, mode: mode, breach: .informational)
    }

    func testArrivalAndDepartureCountsBothEnds() {
        let e = engine(today: d(2026, 2, 1), stay("ES", d(2026, 1, 1), d(2026, 1, 10)))
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "ES")), 10)
    }

    func testOvernightCountsNightsNotDepartureDay() {
        let e = engine(today: d(2026, 2, 1), stay("ES", d(2026, 1, 1), d(2026, 1, 10)))
        XCTAssertEqual(e.daysUsed(rule(.overnightOnly, "ES")), 9)
    }

    func testFullDaysExcludeArrivalAndDeparture() {
        let e = engine(today: d(2026, 2, 1), stay("ES", d(2026, 1, 1), d(2026, 1, 10)))
        XCTAssertEqual(e.daysUsed(rule(.fullDaysOnly, "ES")), 8)
    }

    func testSameDayTripCountsOnlyUnderArrivalAndDeparture() {
        let e = engine(today: d(2026, 2, 1), stay("ES", d(2026, 1, 5), d(2026, 1, 5)))
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "ES")), 1)
        XCTAssertEqual(e.daysUsed(rule(.overnightOnly, "ES")), 0)
        XCTAssertEqual(e.daysUsed(rule(.fullDaysOnly, "ES")), 0)
    }

    func testOngoingStayProjectsTodayInEveryMode() {
        // Documented choice: the current day counts for an ongoing stay (tonight is assumed).
        let e = engine(today: d(2026, 1, 5), stay("ES", d(2026, 1, 1)))
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "ES")), 5)
        XCTAssertEqual(e.daysUsed(rule(.overnightOnly, "ES")), 5)
        XCTAssertEqual(e.daysUsed(rule(.fullDaysOnly, "ES")), 4)
    }

    func testSameDayCrossingCountsInBothCountriesButOnceInTheZone() {
        let e = engine(today: d(2026, 1, 20),
                       stay("ES", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("FR", d(2026, 1, 10), d(2026, 1, 15)))
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "ES")), 10)
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "FR")), 6)
        XCTAssertEqual(e.daysUsed(RulePreset.schengen90_180.rule(country: "")), 15)   // not 16
    }

    func testOvernightCrossingDayBelongsToTheCountryYouSleepIn() {
        let e = engine(today: d(2026, 1, 20),
                       stay("ES", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("FR", d(2026, 1, 10), d(2026, 1, 15)))
        XCTAssertEqual(e.daysUsed(rule(.overnightOnly, "ES")), 9)
        XCTAssertEqual(e.daysUsed(rule(.overnightOnly, "FR")), 5)
    }

    func testOverlappingAndRepeatedStaysCountEachDayOnce() {
        let e = engine(today: d(2026, 1, 31),
                       stay("ES", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("ES", d(2026, 1, 10), d(2026, 1, 15)),
                       stay("ES", d(2026, 1, 5), d(2026, 1, 8)))
        XCTAssertEqual(e.daysUsed(rule(.arrivalAndDeparture, "ES")), 15)
    }

    func testAbroadScopeCountsEveryCountryExceptHome() {
        let abroad = RulePreset.daysAbroad.rule(country: "IN")
        let e = engine(today: d(2026, 1, 25),
                       stay("ES", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("IN", d(2026, 1, 10), d(2026, 1, 20)),
                       stay("SG", d(2026, 1, 20), d(2026, 1, 25)))
        XCTAssertEqual(e.daysUsed(abroad), 16)   // 10 in Spain + 6 in Singapore; India never counts
        XCTAssertFalse(e.isBreached(abroad))     // informational counters never breach
    }

    func testSchengenZoneRespectsAccessionDates() {
        let e = engine(today: d(2026, 1, 1),
                       stay("HR", d(2022, 12, 20), d(2023, 1, 5)),
                       stay("RO", d(2024, 6, 1), d(2024, 6, 10)))
        // Croatia only counts from 1 Jan 2023 (6 days: 1–5 Jan = 5, so 5); Romania from 1 Jan 2025 (0).
        XCTAssertEqual(e.daysUsed(RulePreset.schengen90_180.rule(country: ""), on: d(2023, 1, 5)), 5)
        XCTAssertEqual(e.daysUsed(RulePreset.schengen90_180.rule(country: ""), on: d(2024, 6, 10)), 0)
    }
}
