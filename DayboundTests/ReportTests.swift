import XCTest
@testable import Daybound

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
        XCTAssertTrue(report.csv().contains("Daybound report"))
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
