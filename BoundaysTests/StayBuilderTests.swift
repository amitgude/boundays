import XCTest
import SwiftData
@testable import Boundays

final class StayBuilderTests: XCTestCase {
    private func gps(_ code: String, _ y: Int, _ m: Int, _ day: Int) -> DayRecordValue {
        DayRecordValue(day: d(y, m, day), countryCode: code, source: .gps)
    }
    private func manual(_ code: String, _ y: Int, _ m: Int, _ day: Int) -> DayRecordValue {
        DayRecordValue(day: d(y, m, day), countryCode: code, source: .manual)
    }

    func testConsecutiveDaysMergeAndGapsSplit() {
        let stays = StayBuilder.stays(trips: [],
                                      records: [gps("ES", 2026, 1, 1), gps("ES", 2026, 1, 2), gps("ES", 2026, 1, 3), gps("ES", 2026, 1, 6)],
                                      today: d(2026, 2, 1))
        XCTAssertEqual(stays, [stay("ES", d(2026, 1, 1), d(2026, 1, 3)), stay("ES", d(2026, 1, 6), d(2026, 1, 6))])
    }

    func testRunReachingTodayIsOngoing() {
        let stays = StayBuilder.stays(trips: [],
                                      records: [gps("ES", 2026, 12, 26), gps("ES", 2026, 12, 27), gps("ES", 2026, 12, 28)],
                                      today: d(2026, 12, 28))
        XCTAssertEqual(stays, [stay("ES", d(2026, 12, 26))])
    }

    func testManualDayOverridesGPSOnThatDay() {
        let records = (1...5).map { gps("ES", 2026, 1, $0) } + [manual("FR", 2026, 1, 3)]
        let stays = StayBuilder.stays(trips: [], records: records, today: d(2026, 2, 1))
        XCTAssertEqual(stays, [stay("ES", d(2026, 1, 1), d(2026, 1, 2)), stay("FR", d(2026, 1, 3), d(2026, 1, 3)),
                               stay("ES", d(2026, 1, 4), d(2026, 1, 5))])
    }

    func testManualTripOverridesGPSAcrossItsRange() {
        let records = (1...5).map { gps("ES", 2026, 1, $0) }
        let trips = [TripValue(countryCode: "FR", start: d(2026, 1, 2), end: d(2026, 1, 4))]
        let stays = StayBuilder.stays(trips: trips, records: records, today: d(2026, 2, 1))
        XCTAssertEqual(stays, [stay("ES", d(2026, 1, 1), d(2026, 1, 1)), stay("FR", d(2026, 1, 2), d(2026, 1, 4)),
                               stay("ES", d(2026, 1, 5), d(2026, 1, 5))])
    }

    func testOpenManualTripOverridesGPSThroughToday() {
        let records = [gps("ES", 2026, 1, 8), gps("ES", 2026, 1, 9), gps("ES", 2026, 1, 10)]
        let trips = [TripValue(countryCode: "FR", start: d(2026, 1, 8), end: nil)]
        let stays = StayBuilder.stays(trips: trips, records: records, today: d(2026, 1, 10))
        XCTAssertEqual(stays, [stay("FR", d(2026, 1, 8))])
    }

    func testBuiltStaysFeedTheEngine() {
        let records = (1...10).map { gps("ES", 2026, 1, $0) }
        let stays = StayBuilder.stays(trips: [], records: records, today: d(2026, 1, 10))
        XCTAssertEqual(CountingEngine(stays: stays, today: d(2026, 1, 10)).daysUsed(RulePreset.schengen90_180.rule(country: "")), 10)
    }

    // MARK: SwiftData bridge

    @MainActor
    func testModelsRoundTripThroughTheEngine() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Madrid")!
        let container = try ModelContainer(for: DayRecord.self, Trip.self, Counter.self, UserProfile.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        context.insert(Trip(countryCode: "ES", startDate: d(2026, 1, 1).date(calendar: cal), endDate: d(2026, 1, 10).date(calendar: cal)))
        context.insert(DayRecord(date: d(2026, 1, 12).date(calendar: cal), countryCode: "FR", source: .gps))
        context.insert(Counter(preset: .schengen90_180))
        context.insert(UserProfile(goal: .schengen, homeCountry: "IN"))
        try context.save()

        let trips = try context.fetch(FetchDescriptor<Trip>()).map { $0.value(calendar: cal) }
        let records = try context.fetch(FetchDescriptor<DayRecord>()).map { $0.value(calendar: cal) }
        let counter = try XCTUnwrap(context.fetch(FetchDescriptor<Counter>()).first)
        let rule = try XCTUnwrap(counter.rule)

        let stays = StayBuilder.stays(trips: trips, records: records, today: d(2026, 1, 20))
        XCTAssertEqual(CountingEngine(stays: stays, today: d(2026, 1, 20)).daysUsed(rule), 11)
        XCTAssertEqual(try context.fetch(FetchDescriptor<UserProfile>()).first?.goal, .schengen)
    }

    func testCustomCounterBuildsItsRule() {
        let counter = Counter(customCountry: "PT", limit: 120, windowKind: "rolling", windowDays: 365, mode: .overnightOnly)
        XCTAssertEqual(counter.rule, CountingRule(scope: .country("PT"), limit: 120, window: .rolling(days: 365), mode: .overnightOnly))
        XCTAssertNil(Counter(customCountry: "PT", limit: 1, windowKind: "bogus", mode: .overnightOnly).rule)
    }
}
