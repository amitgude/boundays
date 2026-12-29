import Foundation
import SwiftData

/// Screenshot-ready sample data: the wireframe's Schengen nomad, shifted so it is always "now".
/// Spain (ongoing) 16 days ago, Portugal and France before it, and India as the home base.
enum DemoData {
    static func seed(into context: ModelContext, today: Day, calendar: Calendar = .current) {
        func date(_ day: Day) -> Date { day.date(calendar: calendar) }
        let trips: [(String, Int, Int?)] = [
            ("ES", 16, nil), ("PT", 55, 34), ("FR", 80, 59), ("IN", 136, 81),
        ]
        for (code, startAgo, endAgo) in trips {
            context.insert(Trip(countryCode: code, startDate: date(today - startAgo), endDate: endAgo.map { date(today - $0) }))
        }
        context.insert(UserProfile(goal: .schengen, homeCountry: "IN"))
        context.insert(Counter(preset: .schengen90_180, createdAt: .now))
        context.insert(Counter(preset: .tax183Calendar, countryCode: "ES", createdAt: .now.addingTimeInterval(1)))
        context.insert(Counter(preset: .tax183Calendar, countryCode: "PT", createdAt: .now.addingTimeInterval(2)))
        try? context.save()
    }
}
