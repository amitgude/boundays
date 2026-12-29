import XCTest
@testable import Daybound

func d(_ y: Int, _ m: Int, _ day: Int) -> Day { Day(y, m, day) }

func stay(_ code: String, _ start: Day, _ end: Day? = nil) -> Stay {
    Stay(countryCode: code, start: start, end: end)
}

func engine(today: Day, _ stays: Stay...) -> CountingEngine {
    CountingEngine(stays: stays, today: today)
}
