import SwiftUI
import SwiftData

/// Add or edit a trip. Shows, before saving, what the trip does to each counter.
struct TripFormSheet: View {
    enum Mode { case add(prefill: Stay? = nil), edit(Trip) }
    enum Outcome { case saved(legal: Bool), deleted }

    var mode: Mode
    var onDone: (Outcome) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.live) private var live
    @State private var country: String
    @State private var start: Date
    @State private var end: Date
    @State private var stillThere: Bool
    @State private var pickingCountry = false
    @State private var confirmDelete = false

    init(mode: Mode, onDone: @escaping (Outcome) -> Void) {
        self.mode = mode
        self.onDone = onDone
        let today = Day(date: .now)
        switch mode {
        case .add(let prefill):
            _country = State(initialValue: prefill?.countryCode ?? "")
            _start = State(initialValue: (prefill?.start ?? today).date())
            _end = State(initialValue: (prefill?.end ?? today).date())
            _stillThere = State(initialValue: prefill != nil && prefill?.end == nil)
        case .edit(let trip):
            _country = State(initialValue: trip.countryCode)
            _start = State(initialValue: trip.startDate)
            _end = State(initialValue: trip.endDate ?? today.date())
            _stillThere = State(initialValue: trip.endDate == nil)
        }
    }

    private var isEditing: Bool { if case .edit = mode { true } else { false } }
    private var startDay: Day { Day(date: start) }
    private var endDay: Day? { stillThere ? nil : Day(date: end) }
    private var rangeValid: Bool { endDay.map { $0 >= startDay } ?? (startDay <= live.today) }
    private var canSave: Bool { !country.isEmpty && rangeValid }

    private var others: [Stay] {
        var trips = live.trips
        if case .edit(let editing) = mode { trips.removeAll { $0.persistentModelID == editing.persistentModelID } }
        return StayBuilder.stays(trips: trips.map { $0.value() }, records: live.records.map { $0.value() }, today: live.today)
    }

    private var impacts: [CounterImpact] {
        guard canSave else { return [] }
        let inputs = live.counters.compactMap { c in c.rule.map { TripImpact.Input(title: c.title, rule: $0) } }
        return TripImpact.evaluate(trip: Stay(countryCode: country, start: startDay, end: endDay), others: others,
                                   counters: inputs, today: live.today)
    }

    private var alreadyCounted: (titles: [String], otherCountry: String)? {
        guard canSave, impacts.isEmpty else { return nil }
        let inputs = live.counters.compactMap { c in c.rule.map { TripImpact.Input(title: c.title, rule: $0) } }
        return TripImpact.alreadyCounted(trip: Stay(countryCode: country, start: startDay, end: endDay), others: others,
                                         counters: inputs, today: live.today)
    }

    private var overlap: (country: String, days: Int)? {
        guard canSave else { return nil }
        let newEnd = endDay ?? live.today
        for stay in others where stay.countryCode != country {
            let a = max(stay.start, startDay), b = min(stay.end ?? live.today, newEnd)
            if b - a >= 1 { return (stay.countryCode, b - a + 1) }   // a one-day overlap is a normal border hop
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    impactCard
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Where").dbFont(.kicker).foregroundStyle(Palette.sky)
                        Button { pickingCountry = true } label: {
                            HStack {
                                Text(country.isEmpty ? "Choose a country" : "\(Country.flag(country))  \(Country.name(country))")
                                    .dbFont(.headline).foregroundStyle(country.isEmpty ? Palette.mutedInk : Palette.ink)
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Palette.mutedInk)
                            }
                            .contentShape(Rectangle())
                        }
                    }
                    .chunkyCard()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("When").dbFont(.kicker).foregroundStyle(Palette.sky)
                        DatePicker("Arrived", selection: $start, displayedComponents: .date).tint(Palette.sky)
                        Toggle("I'm still there", isOn: $stillThere.animation(Motion.spring)).tint(Palette.sky)
                        if !stillThere {
                            DatePicker("Left", selection: $end, in: start..., displayedComponents: .date).tint(Palette.sky)
                        }
                        if !rangeValid {
                            Text(stillThere ? "You can't still be somewhere you haven't arrived yet. Turn that off for a planned trip." : "The leaving date has to be on or after the arrival date.")
                                .dbFont(.caption).foregroundStyle(Palette.danger)
                        }
                    }
                    .dbFont(.body)
                    .chunkyCard()

                    if let overlap {
                        Text("This overlaps your \(Country.name(overlap.country)) stay by \(overlap.days) days. Both countries will count those days.")
                            .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                    }

                    Button(isEditing ? "Save changes" : "Add trip") { save() }
                        .buttonStyle(.chunky(.primary))
                        .disabled(!canSave)
                        .opacity(canSave ? 1 : 0.5)
                    if isEditing {
                        Button("Delete trip") { confirmDelete = true }
                            .buttonStyle(.chunky(.quiet))
                            .foregroundStyle(Palette.danger)
                    }
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(ScreenBackground())
            .navigationTitle(isEditing ? "Edit trip" : "Add a trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(isPresented: $pickingCountry) { CountryPicker(selected: country.isEmpty ? nil : country) { country = $0 } }
            .confirmationDialog("Delete this trip?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete trip", role: .destructive) { delete() }
            } message: { Text("Every counter will recount without it.") }
        }
        .presentationDetents([.large])
    }

    @ViewBuilder
    private var impactCard: some View {
        let list = impacts
        let broken = list.contains(where: \.breaks)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                MiloView(mood: broken ? .concerned : .calm, size: 60)
                Text(headline(list, broken: broken)).dbFont(.headline).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
            }
            ForEach(list) { impact in
                HStack {
                    Text(impact.title).dbFont(.callout).foregroundStyle(Palette.ink)
                    Spacer()
                    Text(impact.informational ? "\(impact.before) → \(impact.after) days" : "\(impact.before) → \(impact.after) of \(impact.limit)")
                        .dbFont(.callout).fontWeight(.bold)
                        .foregroundStyle(impact.breaks ? Palette.danger : Palette.ink)
                        .contentTransition(.numericText())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 14)
        .animation(Motion.spring, value: list)
        .accessibilityElement(children: .combine)
    }

    private func headline(_ list: [CounterImpact], broken: Bool) -> String {
        if country.isEmpty { return "Pick a country and I'll show what it does to your counters." }
        if !canSave { return "Check the dates and I'll recount." }
        if list.isEmpty {
            if let counted = alreadyCounted {
                return "No new days: you're already logged in \(Country.name(counted.otherCountry)) then, and \(counted.titles.joined(separator: " and ")) counts each day once."
            }
            return "That doesn't change any of your counters."
        }
        return broken ? "Careful: this \(TripImpact.verdict(list))." : "Still legal ✓ Here's the recount."
    }

    private func save() {
        let legal = !impacts.contains(where: \.breaks)
        switch mode {
        case .add:
            context.insert(Trip(countryCode: country, startDate: startDay.date(), endDate: endDay?.date()))
        case .edit(let trip):
            trip.countryCode = country
            trip.startDate = startDay.date()
            trip.endDate = endDay?.date()
        }
        try? context.save()
        (legal ? Feedback.success : Feedback.warning).play()
        dismiss()
        onDone(.saved(legal: legal))
    }

    private func delete() {
        if case .edit(let trip) = mode { context.delete(trip); try? context.save() }
        Feedback.tap.play()
        dismiss()
        onDone(.deleted)
    }
}
