import XCTest
import SwiftData
@testable import Daybound

final class CounterSnapshotTests: XCTestCase {
    private let today = d(2026, 12, 28)   // the wireframe's "Mon 28 Dec 2026"

    private func schengenPersonaStays() -> [Stay] {
        [stay("IN", d(2026, 8, 14), d(2026, 10, 8)), stay("FR", d(2026, 10, 9), d(2026, 10, 30)),
         stay("PT", d(2026, 11, 3), d(2026, 11, 24)), Stay(countryCode: "ES", start: d(2026, 12, 12), end: nil)]
    }

    func testSchengenPersonaMatchesTheWireframe() {
        let snap = CounterSnapshot.make(rule: RulePreset.schengen90_180.rule(country: ""), title: "Schengen 90/180",
                                        flag: "🇪🇺", stays: schengenPersonaStays(), today: today)
        XCTAssertEqual(snap.used, 61)
        XCTAssertEqual(snap.left, 29)
        XCTAssertEqual(snap.pill, "29 left")
        XCTAssertEqual(snap.leaveValue, d(2027, 1, 26).display)
        XCTAssertEqual(snap.sub, "Leave by \(d(2027, 1, 26).display)")
        XCTAssertEqual(snap.status, .warn)
        XCTAssertEqual(snap.unit, "days left in Schengen")
        XCTAssertEqual(snap.headline, "Safe until \(d(2027, 1, 26).display) if you stay put")
    }

    func testTaxCounterSaysTheLineNotALeaveDate() {
        let rule = RulePreset.tax183Calendar.rule(country: "ES")
        let snap = CounterSnapshot.make(rule: rule, title: "Spain · 183-day tax", flag: "🇪🇸", stays: schengenPersonaStays(), today: today)
        XCTAssertEqual(snap.used, 17)
        XCTAssertEqual(snap.pill, "166 to go")
        XCTAssertEqual(snap.status, .good)
        XCTAssertEqual(snap.sub, "Calendar year 2026")
        XCTAssertEqual(snap.unit, "days to the 183-day line")
    }

    func testBreachedCounterIsDangerAndSaysSo() {
        let long = [Stay(countryCode: "DE", start: today - 100, end: nil)]
        let snap = CounterSnapshot.make(rule: RulePreset.schengen90_180.rule(country: ""), title: "Schengen", flag: "🇪🇺", stays: long, today: today)
        XCTAssertEqual(snap.status, .danger)
        XCTAssertEqual(snap.pill, "Over limit")
        XCTAssertEqual(snap.leaveValue, "Over the limit")
    }

    func testInformationalCounterNeverWarns() {
        let rule = RulePreset.daysAbroad.rule(country: "IN")
        let snap = CounterSnapshot.make(rule: rule, title: "Days abroad", flag: "🌍", stays: schengenPersonaStays(), today: today)
        XCTAssertEqual(snap.status, .info)
        XCTAssertEqual(snap.ringValue, snap.used)
    }

    func testCurrentLocationIsTheOngoingStay() {
        XCTAssertEqual(CurrentLocation.countryCode(stays: schengenPersonaStays()), "ES")
        XCTAssertNil(CurrentLocation.countryCode(stays: [stay("FR", d(2026, 10, 9), d(2026, 10, 30))]))
    }

    @MainActor
    func testDemoDataReproducesThePersona() throws {
        let container = try ModelContainer(for: DayRecord.self, Trip.self, Counter.self, UserProfile.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        DemoData.seed(into: container.mainContext, today: today)
        let trips = try container.mainContext.fetch(FetchDescriptor<Trip>())
        let stays = StayBuilder.stays(trips: trips.map { $0.value() }, records: [], today: today)
        let snap = CounterSnapshot.make(rule: RulePreset.schengen90_180.rule(country: ""), title: "", flag: "", stays: stays, today: today)
        XCTAssertEqual(snap.used, 61)
        XCTAssertEqual(snap.left, 29)
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<Counter>()).count, 3)
    }
}
