import XCTest
import SwiftData
@testable import Boundays

@MainActor
final class OnboardingTests: XCTestCase {
    private let today = d(2026, 12, 29)

    func testSchengenInsightMatchesEngine() {
        let m = OnboardingModel(today: today, region: "ES")
        m.goal = .schengen
        m.since = .oneToThreeMonths
        let insight = m.insight
        XCTAssertEqual(insight.ringValue, 29)           // 61 used of 90, arrival 60 days ago
        XCTAssertEqual(insight.safeValue, d(2027, 1, 27).display)
        XCTAssertTrue(insight.message.contains("61 of your 90"))
    }

    func testVisaInUSUsesEsta() {
        XCTAssertEqual(SeedPlan.make(goal: .visa, country: "US", today: today).preset, .esta90)
        XCTAssertEqual(SeedPlan.make(goal: .visa, country: "AE", today: today).preset, .uae90_180)
    }

    func testVisaWithoutBuiltInRuleFallsBackToPerVisit90() {
        let plan = SeedPlan.make(goal: .visa, country: "SG", today: today)
        XCTAssertNil(plan.preset)
        XCTAssertEqual(plan.rule.limit, 90)
    }

    func testCuriousShowsDaysSoFarNotARule() {
        let m = OnboardingModel(today: today, region: "SG")
        m.goal = .curious
        m.since = .thisMonth
        XCTAssertEqual(m.insight.ringValue, 15)         // 14 days ago + today
        XCTAssertFalse(m.insight.warn)
    }

    func testCommitCreatesProfileCounterAndTrip() throws {
        let container = try ModelContainer(for: DayRecord.self, Trip.self, Counter.self, UserProfile.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let m = OnboardingModel(today: today, region: "ES")
        m.goal = .schengen
        m.commit(into: container.mainContext)
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<UserProfile>()).count, 1)
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<Counter>()).count, 1)
        XCTAssertEqual(try container.mainContext.fetch(FetchDescriptor<Trip>()).count, 1)
    }
}
