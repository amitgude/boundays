import XCTest
@testable import Daybound

/// ESTA 90 per visit and Thailand 60 per entry.
final class PerVisitTests: XCTestCase {
    private let thailand = RulePreset.thailand60.rule(country: "")
    private let esta = RulePreset.esta90.rule(country: "")

    func testCountResetsOnReEntry() {
        let e = engine(today: d(2026, 3, 10),
                       stay("TH", d(2026, 1, 1), d(2026, 1, 30)),
                       stay("LA", d(2026, 1, 30), d(2026, 3, 1)),
                       stay("TH", d(2026, 3, 1)))
        XCTAssertEqual(e.daysUsed(thailand, on: d(2026, 1, 30)), 30)
        XCTAssertEqual(e.daysUsed(thailand), 10)   // fresh entry, not 40
        XCTAssertEqual(e.daysLeft(thailand), 50)
    }

    func testSameDayExitAndReEntryStartsANewVisit() {
        let e = engine(today: d(2026, 1, 20),
                       stay("TH", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("MY", d(2026, 1, 10), d(2026, 1, 10)),
                       stay("TH", d(2026, 1, 10)))
        XCTAssertEqual(e.daysUsed(thailand), 11)   // 10–20 Jan, the visit-run resets the clock
    }

    func testDaysBetweenVisitsCountAsZero() {
        let e = engine(today: d(2026, 2, 15), stay("TH", d(2026, 1, 1), d(2026, 1, 30)))
        XCTAssertEqual(e.daysUsed(thailand), 0)
    }

    func testSixtiethDayIsAllowedAndSixtyFirstIsNot() {
        let ok = engine(today: d(2026, 3, 1), stay("TH", d(2026, 1, 1)))        // 1 Jan … 1 Mar = 60 days
        XCTAssertEqual(ok.daysUsed(thailand), 60)
        XCTAssertFalse(ok.isBreached(thailand))
        let over = engine(today: d(2026, 3, 2), stay("TH", d(2026, 1, 1)))
        XCTAssertTrue(over.isBreached(thailand))
    }

    func testEstaBridgesCanadaAndMexicoWithoutResettingTheClock() {
        let e = engine(today: d(2026, 2, 1),
                       stay("US", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("CA", d(2026, 1, 10), d(2026, 1, 20)),
                       stay("US", d(2026, 1, 20)))
        XCTAssertEqual(e.daysUsed(esta), 32)   // 1 Jan … 1 Feb, Canada days included
    }

    func testEstaResetsAfterVisitingANonBridgingCountry() {
        let e = engine(today: d(2026, 2, 1),
                       stay("US", d(2026, 1, 1), d(2026, 1, 10)),
                       stay("GB", d(2026, 1, 10), d(2026, 1, 20)),
                       stay("US", d(2026, 1, 20)))
        XCTAssertEqual(e.daysUsed(esta), 13)   // 20 Jan … 1 Feb
    }

    // The wireframe's "Visa holder" sample: day 47 of 90, leave by 9 Feb 2027.
    func testWireframeEstaPersona() {
        let e = engine(today: d(2026, 12, 28), stay("US", d(2026, 11, 12)))
        XCTAssertEqual(e.daysUsed(esta), 47)
        XCTAssertEqual(e.daysLeft(esta), 43)
        XCTAssertEqual(e.leaveBy(esta), .lastSafeDay(d(2027, 2, 9)))
        XCTAssertEqual(e.earnBack(esta), .newEntry)
    }

    func testLeaveByForAFutureEntryUsesTheFullAllowance() {
        let e = engine(today: d(2026, 1, 1), stay("IN", d(2025, 12, 1)))
        XCTAssertEqual(e.leaveBy(thailand), .lastSafeDay(d(2026, 1, 2) + 59))
    }
}
