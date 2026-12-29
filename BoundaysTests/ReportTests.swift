import XCTest
@testable import Boundays

final class ReportTests: XCTestCase {
    private func sample() -> Report {
        let today = d(2026, 12, 28)
        let rule = RulePreset.schengen90_180.rule(country: "")
        let stays = [stay("ES", d(2026, 11, 1)), stay("FR", d(2026, 10, 1), d(2026, 10, 10))]
        let snap = CounterSnapshot.make(rule: rule, title: "Schengen 90/180", flag: "🇪🇺", stays: stays, today: today)
        return Report(rows: [], stays: stays, today: today).with(lines: [snap])
    }

    func testCSVQuotesAndEscapes() {
        XCTAssertEqual(Report.csvField("a\"b"), "\"a\"\"b\"")
        XCTAssertEqual(Report.csvField("=SUM(A1)"), "\"'=SUM(A1)\"")
        XCTAssertEqual(Report.csvField("Spain, mainland"), "\"Spain, mainland\"")
    }

    func testCSVHasCountersStaysAndDisclaimer() {
        let csv = sample().csv()
        XCTAssertTrue(csv.contains("\"Schengen 90/180\",\"68\",\"90\",\"22\""))
        XCTAssertTrue(csv.contains("\"Spain\""))
        XCTAssertTrue(csv.contains("\"France\",\"1 Oct 2026\",\"10 Oct 2026\",\"10\""))
        XCTAssertTrue(csv.contains("not tax or immigration advice"))
    }

    func testOngoingStayCountsThroughToday() {
        let line = sample().stays.first { $0.country == "Spain" }
        XCTAssertEqual(line?.days, 58)
        XCTAssertTrue(line?.to.hasPrefix("ongoing") == true)
    }

    func testPDFIsAValidDocument() throws {
        let data = sample().pdfData()
        XCTAssertTrue(String(decoding: data.prefix(5), as: UTF8.self).hasPrefix("%PDF"))
        let url = try sample().writePDF()
        XCTAssertGreaterThan(try Data(contentsOf: url).count, 1000)
    }

    func testEmptyReportStillBuilds() {
        let report = Report(rows: [], stays: [], today: d(2026, 1, 1))
        XCTAssertTrue(report.csv().contains("Boundays report"))
        XCTAssertFalse(report.pdfData().isEmpty)
    }
}

private extension Report {
    /// Test helper: builds lines straight from snapshots, since `CounterRow` needs a SwiftData model.
    func with(lines snaps: [CounterSnapshot]) -> Report {
        var copy = self
        copy.lines = snaps.map { Line(name: $0.title, used: $0.used, limit: $0.limit, left: $0.left, status: $0.pill, method: $0.method, informational: $0.isInformational) }
        return copy
    }
}

final class FixListTests: XCTestCase {
    func testRecentCountriesAreMostRecentFirstAndCapped() {
        let defaults = UserDefaults(suiteName: "recent-test-\(UUID().uuidString)")!
        for code in ["ES", "FR", "IT", "ES", "DE", "PT", "GB"] { RecentCountries.remember(code, defaults: defaults) }
        XCTAssertEqual(RecentCountries.load(defaults), ["GB", "PT", "DE", "ES", "IT"])
    }

    func testItalyOnDayAlreadyCountedViaSpainExplainsNoChange() {
        let today = d(2026, 12, 29)
        let rule = RulePreset.schengen90_180.rule(country: "")
        let spain = stay("ES", d(2026, 12, 13))
        let trip = Stay(countryCode: "IT", start: today, end: today)
        let inputs = [TripImpact.Input(title: "Schengen 90/180", rule: rule)]
        XCTAssertTrue(TripImpact.evaluate(trip: trip, others: [spain], counters: inputs, today: today).isEmpty)
        let counted = TripImpact.alreadyCounted(trip: trip, others: [spain], counters: inputs, today: today)
        XCTAssertEqual(counted?.otherCountry, "ES")
        XCTAssertEqual(counted?.titles, ["Schengen 90/180"])
    }

    func testItalyOnAFreshDayAddsOneSchengenDay() {
        let today = d(2026, 12, 29)
        let rule = RulePreset.schengen90_180.rule(country: "")
        let trip = Stay(countryCode: "IT", start: today, end: today)
        let impact = TripImpact.evaluate(trip: trip, others: [stay("IN", d(2026, 10, 1))], counters: [TripImpact.Input(title: "Schengen", rule: rule)], today: today)
        XCTAssertEqual(impact.map { $0.after - $0.before }, [1])
    }

    func testOnboardingEarnBackMatchesTheHomeCounter() {
        // The insight's "next day frees up" must be the date Home shows for the same stay.
        let today = d(2026, 12, 29)
        let arrival = today - 60
        let plan = SeedPlan.make(goal: .schengen, country: "ES", today: today)
        let insight = Insight.make(goal: .schengen, plan: plan, arrival: arrival, today: today)
        let snap = CounterSnapshot.make(rule: plan.rule, title: "x", flag: "", stays: [Stay(countryCode: "ES", start: arrival, end: nil)], today: today)
        XCTAssertEqual(insight.earnValue, snap.earnText)
    }

    func testInsightForNonSchengenLocationSaysSoAndKeepsTheirCountry() {
        let today = d(2026, 12, 29)
        let plan = SeedPlan.make(goal: .schengen, country: "IN", today: today)
        let insight = Insight.make(goal: .schengen, plan: plan, arrival: today - 60, today: today)
        XCTAssertTrue(insight.message.contains("India"))
        XCTAssertEqual(insight.ringValue, 90)
    }
}
