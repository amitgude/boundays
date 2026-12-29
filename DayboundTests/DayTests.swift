import XCTest
@testable import Daybound

final class DayTests: XCTestCase {
    func testEpochAndKnownDates() {
        XCTAssertEqual(Day(1970, 1, 1).ordinal, 0)
        XCTAssertEqual(Day(2026, 12, 28) + 29, Day(2027, 1, 26))
    }

    func testCivilRoundTrip() {
        for ordinal in stride(from: -800, through: 30_000, by: 7) {
            let day = Day(ordinal: ordinal)
            XCTAssertEqual(Day(day.year, day.month, day.day), day)
        }
    }

    func testLeapYears() {
        XCTAssertEqual(Day(2028, 3, 1) - Day(2028, 2, 28), 2)   // leap
        XCTAssertEqual(Day(2027, 3, 1) - Day(2027, 2, 28), 1)
        XCTAssertEqual(Day(2000, 3, 1) - Day(2000, 2, 28), 2)   // divisible by 400
        XCTAssertEqual(Day(1900, 3, 1) - Day(1900, 2, 28), 1)   // divisible by 100, not 400
        XCTAssertEqual(Day(2028, 12, 31) - Day(2028, 1, 1), 365)
        XCTAssertEqual(Day(2027, 12, 31) - Day(2027, 1, 1), 364)
    }

    func testRangesAreIterable() {
        XCTAssertEqual((Day(2026, 1, 1)...Day(2026, 3, 31)).count, 90)
    }

    func testDateConversionIgnoresTimeOfDayAndTimeZone() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let lateEvening = cal.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 23, minute: 30))!
        let early = cal.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 0, minute: 5))!
        XCTAssertEqual(Day(date: lateEvening, calendar: cal), Day(2026, 12, 28))
        XCTAssertEqual(Day(date: early, calendar: cal), Day(2026, 12, 28))
        XCTAssertEqual(cal.dateComponents([.year, .month, .day, .hour], from: Day(2026, 12, 28).date(calendar: cal)).hour, 0)
    }
}
