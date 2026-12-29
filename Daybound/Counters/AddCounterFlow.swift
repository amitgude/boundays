import SwiftUI
import SwiftData

extension RulePreset {
    /// One line under the name in the picker: what the rule is.
    var summary: String {
        switch self {
        case .schengen90_180: "90 days in any 180, all Schengen countries together"
        case .tax183Calendar: "183 days in a calendar year makes you tax resident"
        case .tax183Rolling365: "183 days in any rolling 365 days"
        case .usSubstantialPresence: "IRS weighted 3-year test, 183 days"
        case .esta90: "90 days per entry on ESTA, Canada and Mexico included"
        case .uae90_180: "90 days in any 180 as a visitor"
        case .thailand60: "60 days per entry on a visa exemption"
        case .ukSRT183: "Basic 183-day test, midnights, 6 Apr to 5 Apr"
        case .indiaResidency182: "182 days in the Apr–Mar financial year"
        case .daysAbroad: "Just count: days spent outside your home country"
        case .daysAtHome: "Just count: days spent in one country this year"
        }
    }

    var symbol: String {
        switch self {
        case .schengen90_180: "globe.europe.africa.fill"
        case .tax183Calendar, .tax183Rolling365, .ukSRT183, .indiaResidency182: "percent"
        case .usSubstantialPresence, .esta90: "airplane.arrival"
        case .uae90_180, .thailand60: "airplane.departure"
        case .daysAbroad, .daysAtHome: "safari.fill"
        }
    }
}

/// Pick a preset (and a country if the rule needs one) or build a custom counter.
struct AddCounterFlow: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.live) private var live
    @State private var pendingPreset: RulePreset?
    @State private var showCustom = false

    private var existing: Set<String> {
        Set(live.counters.map { "\($0.ruleID)|\($0.countryCode)" })
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(RulePreset.allCases, id: \.self) { preset in
                        let taken = !preset.needsCountry && existing.contains("\(preset.rawValue)|")
                        Button {
                            Feedback.selection.play()
                            if preset.needsCountry { pendingPreset = preset } else { add(preset, country: "") }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: preset.symbol).foregroundStyle(Palette.sky).frame(width: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.title(countryName: preset.needsCountry ? "Country" : nil).replacingOccurrences(of: "Country · ", with: ""))
                                        .dbFont(.headline).foregroundStyle(Palette.ink)
                                    Text(preset.summary).dbFont(.caption).foregroundStyle(Palette.mutedInk)
                                }
                                Spacer()
                                if taken { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.success) }
                            }
                            .contentShape(Rectangle())
                        }
                        .disabled(taken)
                    }
                } header: { Text("Rules built in") }
                Section {
                    Button {
                        showCustom = true
                    } label: {
                        Label("Custom counter", systemImage: "slider.horizontal.3").dbFont(.headline).foregroundStyle(Palette.ink)
                    }
                } header: { Text("Your own") } footer: {
                    Text("Pick a country, a limit and how days are counted.")
                }
            }
            .navigationTitle("Add a counter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(item: $pendingPreset) { preset in
                CountryPicker(selected: nil) { code in add(preset, country: code) }
            }
            .sheet(isPresented: $showCustom) { CustomCounterForm { dismiss() } }
        }
    }

    private func add(_ preset: RulePreset, country: String) {
        context.insert(Counter(preset: preset, countryCode: country))
        try? context.save()
        Feedback.success.play()
        dismiss()
    }
}

extension RulePreset: Identifiable { var id: String { rawValue } }

struct CustomCounterForm: View {
    var onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var country = "ES"
    @State private var limit = 90
    @State private var window = "rolling"
    @State private var windowDays = 180
    @State private var mode: CountingMode = .arrivalAndDeparture
    @State private var picking = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Country") {
                    Button {
                        picking = true
                    } label: {
                        HStack {
                            Text("\(Country.flag(country))  \(Country.name(country))").foregroundStyle(Palette.ink)
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Palette.mutedInk)
                        }
                        .contentShape(Rectangle())
                    }
                }
                Section("Limit") {
                    Stepper("\(limit) days", value: $limit, in: 1...730)
                    Picker("Counted over", selection: $window) {
                        Text("Rolling window").tag("rolling")
                        Text("Calendar year").tag("calendar")
                        Text("Each visit").tag("perVisit")
                    }
                    if window == "rolling" { Stepper("Window: \(windowDays) days", value: $windowDays, in: 7...730) }
                }
                Section {
                    Picker("Counting method", selection: $mode) {
                        Text("Arrival and departure days").tag(CountingMode.arrivalAndDeparture)
                        Text("Overnight stays only").tag(CountingMode.overnightOnly)
                        Text("Full days only").tag(CountingMode.fullDaysOnly)
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: { Text("How days count") } footer: {
                    Text("Check the rule's own wording. Countries differ on arrival and departure days.")
                }
            }
            .navigationTitle("Custom counter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Add") { save() } }
            }
            .sheet(isPresented: $picking) { CountryPicker(selected: country) { country = $0 } }
        }
    }

    private func save() {
        context.insert(Counter(customCountry: country, limit: limit, windowKind: window,
                               windowDays: window == "rolling" ? windowDays : 0, mode: mode))
        try? context.save()
        Feedback.success.play()
        dismiss()
        onDone()
    }
}
