import XCTest
import SwiftData
@testable import Boundays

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

final class TripImpactTests: XCTestCase {
    private let today = d(2026, 12, 28)
    private let schengen = TripImpact.Input(title: "Schengen 90/180", rule: RulePreset.schengen90_180.rule(country: ""))
    private let abroad = TripImpact.Input(title: "Days abroad", rule: RulePreset.daysAbroad.rule(country: "IN"))

    func testPastTripShowsBeforeAndAfter() {
        let others = [stay("FR", d(2026, 10, 9), d(2026, 10, 30))]
        let trip = Stay(countryCode: "PT", start: d(2026, 11, 3), end: d(2026, 11, 24))
        let impacts = TripImpact.evaluate(trip: trip, others: others, counters: [schengen, abroad], today: today)
        XCTAssertEqual(impacts.map(\.title), ["Schengen 90/180", "Days abroad"])
        XCTAssertEqual(impacts[0].before, 22)
        XCTAssertEqual(impacts[0].after, 44)
        XCTAssertFalse(impacts[0].breaks)
    }

    func testTripOutsideAnyRuleChangesNothing() {
        let impacts = TripImpact.evaluate(trip: Stay(countryCode: "JP", start: d(2026, 11, 1), end: d(2026, 11, 5)),
                                          others: [], counters: [schengen], today: today)
        XCTAssertTrue(impacts.isEmpty)
    }

    func testPlannedTripThatBreaksTheLimitIsFlagged() {
        let others = [stay("DE", d(2026, 11, 1), d(2026, 12, 28))]       // 58 days used
        let trip = Stay(countryCode: "IT", start: d(2027, 1, 5), end: d(2027, 2, 15))   // +42 days: over 90
        let impacts = TripImpact.evaluate(trip: trip, others: others, counters: [schengen], today: today)
        XCTAssertEqual(impacts.first?.breaks, true)
        XCTAssertEqual(TripImpact.verdict(impacts), "breaks Schengen 90/180")
    }

    func testPlannedTripThatFitsSaysStillLegal() {
        let others = [stay("DE", d(2026, 11, 1), d(2026, 12, 28))]
        let trip = Stay(countryCode: "IT", start: d(2027, 1, 5), end: d(2027, 1, 12))
        let impacts = TripImpact.evaluate(trip: trip, others: others, counters: [schengen], today: today)
        XCTAssertEqual(TripImpact.verdict(impacts), "still legal ✓")
    }

    func testTripTextMatchesTheWireframe() {
        XCTAssertEqual(TripText.detail(start: d(2026, 12, 12), end: nil, today: today), "12 Dec 2026 → today · 17 days · counting")
        XCTAssertEqual(TripText.detail(start: d(2026, 11, 3), end: d(2026, 11, 24), today: today), "3 – 24 Nov 2026 · 22 days")
        XCTAssertEqual(TripText.detail(start: d(2026, 8, 14), end: d(2026, 10, 8), today: today, homeBase: true), "14 Aug – 8 Oct 2026 · 56 days · home base")
        XCTAssertEqual(TripText.detail(start: d(2027, 1, 2), end: d(2027, 1, 9), today: today, verdict: "still legal ✓"), "2 – 9 Jan 2027 · 8 days · planned · still legal ✓")
    }
}
