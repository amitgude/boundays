import XCTest
import SwiftData
@testable import Daybound

final class AlertPlannerTests: XCTestCase {
    private let today = d(2026, 12, 28)   // a Monday

    private func schengenInput(stays: [Stay]) -> AlertPlanner.CounterInput {
        let snap = CounterSnapshot.make(rule: RulePreset.schengen90_180.rule(country: ""), title: "Schengen 90/180", flag: "🇪🇺", stays: stays, today: today)
        return .init(id: "c1", title: "Schengen 90/180", snapshot: snap)
    }

    private var persona: [Stay] {
        [stay("FR", d(2026, 10, 9), d(2026, 10, 30)), stay("PT", d(2026, 11, 3), d(2026, 11, 24)),
         Stay(countryCode: "ES", start: d(2026, 12, 12), end: nil)]
    }

    func testWeekdayNumbering() {
        XCTAssertEqual(d(2026, 12, 28).weekday, 2)   // Monday
        XCTAssertEqual(d(1970, 1, 1).weekday, 5)     // Thursday
        XCTAssertEqual(d(2024, 2, 29).weekday, 5)    // Thursday
    }

    func testLimitAlertsFireAt14_7_2AndOnTheLastSafeDay() {
        // Last safe day for the persona is 26 Jan 2027.
        let plan = AlertPlanner.plan(counters: [schengenInput(stays: persona)], trips: [],
                                     preferences: AlertPreferences(limit: true, weekly: false, tripCheckIns: false), today: today)
        XCTAssertEqual(plan.map(\.day), [d(2027, 1, 12), d(2027, 1, 19), d(2027, 1, 24), d(2027, 1, 26)])
        XCTAssertEqual(plan.last?.title, "Last safe day is today")
        XCTAssertTrue(plan.allSatisfy { $0.kind == .limit })
    }

    func testPastWarningsAreSkipped() {
        // Only 5 days to the last safe day: the 14- and 7-day warnings are already behind us.
        let stays = [Stay(countryCode: "DE", start: today - 84, end: nil)]
        let input = schengenInput(stays: stays)
        let plan = AlertPlanner.plan(counters: [input], trips: [], preferences: AlertPreferences(limit: true, weekly: false, tripCheckIns: false), today: today)
        XCTAssertTrue(plan.allSatisfy { $0.day > today })
        XCTAssertLessThanOrEqual(plan.count, 2)
    }

    func testSwitchedOffAlertsProduceNothing() {
        let plan = AlertPlanner.plan(counters: [schengenInput(stays: persona)], trips: [],
                                     preferences: AlertPreferences(limit: false, weekly: false, tripCheckIns: false), today: today)
        XCTAssertTrue(plan.isEmpty)
    }

    func testWeeklyReportIsTheNextFourMondays() {
        let plan = AlertPlanner.plan(counters: [schengenInput(stays: persona)], trips: [],
                                     preferences: AlertPreferences(limit: false, weekly: true, tripCheckIns: false), today: today)
        XCTAssertEqual(plan.map(\.day), [d(2027, 1, 4), d(2027, 1, 11), d(2027, 1, 18), d(2027, 1, 25)])
    }

    func testTripCheckInsFollowEndedTripsAndOpenStays() {
        let trips = [AlertPlanner.TripInput(id: "a", country: "IT", start: d(2027, 1, 2), end: d(2027, 1, 9)),
                     AlertPlanner.TripInput(id: "b", country: "ES", start: d(2026, 12, 12), end: nil),
                     AlertPlanner.TripInput(id: "c", country: "FR", start: d(2026, 10, 9), end: d(2026, 10, 30))]
        let plan = AlertPlanner.plan(counters: [], trips: trips, preferences: AlertPreferences(limit: false, weekly: false, tripCheckIns: true), today: today)
        XCTAssertEqual(plan.map(\.id), ["checkin-a", "checkin-b"])
        XCTAssertEqual(plan.first { $0.id == "checkin-a" }?.day, d(2027, 1, 10))
        XCTAssertEqual(plan.first { $0.id == "checkin-b" }?.day, d(2027, 1, 11))            // 12 Dec + 30
        XCTAssertNil(plan.first { $0.id == "checkin-c" })                                    // long past: no nagging
    }

    func testPlanNeverExceedsTheSystemLimit() {
        let many = (0..<40).map { i in AlertPlanner.CounterInput(id: "c\(i)", title: "C\(i)", snapshot: schengenInput(stays: persona).snapshot) }
        XCTAssertLessThanOrEqual(AlertPlanner.plan(counters: many, trips: [], preferences: AlertPreferences(), today: today).count, AlertPlanner.cap)
    }
}

@MainActor
final class AutoTrackingTests: XCTestCase {
    private var container: ModelContainer?   // must outlive the context, or SwiftData crashes

    private func makeContext() throws -> ModelContext {
        let container = try ModelContainer(for: DayRecord.self, Trip.self, Counter.self, UserProfile.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        self.container = container
        return container.mainContext
    }

    func testRecordingTheSameDayTwiceWritesOnce() throws {
        let context = try makeContext()
        XCTAssertEqual(AutoTrackingLog.record(country: "ES", days: d(2026, 12, 28)...d(2026, 12, 28), into: context), 1)
        XCTAssertEqual(AutoTrackingLog.record(country: "ES", days: d(2026, 12, 28)...d(2026, 12, 28), into: context), 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<DayRecord>()).count, 1)
    }

    func testSameDayBorderCrossingKeepsBothCountries() throws {
        let context = try makeContext()
        AutoTrackingLog.record(country: "ES", days: d(2026, 12, 28)...d(2026, 12, 28), into: context)
        AutoTrackingLog.record(country: "FR", days: d(2026, 12, 28)...d(2026, 12, 28), into: context)
        XCTAssertEqual(try context.fetch(FetchDescriptor<DayRecord>()).count, 2)
    }

    func testVisitDaysAreCappedAndEndAtToday() {
        let today = d(2026, 12, 28)
        let arrival = d(2026, 6, 1).date(), departure = Date.distantFuture
        let range = AutoTrackingLog.visitDays(arrival: arrival, departure: departure, today: today, maxDays: 60)
        XCTAssertEqual(range.upperBound, today)
        XCTAssertEqual(range.upperBound - range.lowerBound + 1, 60)
    }

    func testManualTripsHideTheGPSDaysTheyCover() {
        let today = d(2026, 12, 28)
        let trips = [TripValue(countryCode: "FR", start: d(2026, 12, 20), end: d(2026, 12, 22))]
        let gps = (18...24).map { DayRecordValue(day: d(2026, 12, $0), countryCode: "ES", source: .gps) }
        let auto = StayBuilder.autoStays(trips: trips, records: gps, today: today)
        // GPS Spain days on 20-22 Dec are overridden by the manual France trip, leaving 18-19 and 23-24.
        XCTAssertEqual(auto.map(\.start), [d(2026, 12, 18), d(2026, 12, 23)])
        XCTAssertEqual(auto.map(\.end), [d(2026, 12, 19), d(2026, 12, 24)])
    }
}
