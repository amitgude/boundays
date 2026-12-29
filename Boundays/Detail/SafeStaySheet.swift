import SwiftUI

/// Safe-stay calculator: pick an entry date and a length, see at once whether the rule holds.
struct SafeStaySheet: View {
    var snapshot: CounterSnapshot
    var stays: [Stay]
    var today: Day

    @Environment(\.dismiss) private var dismiss
    @State private var entry: Date
    @State private var length = 10

    init(snapshot: CounterSnapshot, stays: [Stay], today: Day) {
        self.snapshot = snapshot
        self.stays = stays
        self.today = today
        // Default to "stay 10 more days": 10 days starting tomorrow, joined to any stay already under way.
        _entry = State(initialValue: (today + 1).date())
    }

    private var entryDay: Day { Day(date: entry) }
    private var engine: CountingEngine { CountingEngine(stays: stays, today: today) }
    private var check: StayCheck { engine.isStayValid(snapshot.rule, entry: entryDay, length: length) }

    /// Days still free once the planned stay ends (only meaningful when the stay is valid and the rule counts days left).
    private var leftAfter: Int? {
        guard check.isValid, snapshot.rule.breach != .informational else { return nil }
        let exit = entryDay + (length - 1)
        let planned = stays + [Stay(countryCode: snapshot.rule.scope.representativeCode, start: entryDay, end: exit)]
        return CountingEngine(stays: planned, today: today).daysLeft(snapshot.rule, on: exit)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    result
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Arrive on").dbFont(.kicker).foregroundStyle(Palette.sky)
                        DatePicker("Arrival date", selection: $entry, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .tint(Palette.sky)
                    }
                    .chunkyCard(padding: 12)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Stay for").dbFont(.kicker).foregroundStyle(Palette.sky)
                        Stepper(value: $length, in: 1...400) {
                            Text("\(length) \(length == 1 ? "day" : "days")").dbFont(.headline).foregroundStyle(Palette.ink)
                        }
                        Text("Arrival day counts as day 1. You'd leave on \((entryDay + (length - 1)).display).")
                            .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                    }
                    .chunkyCard()
                }
                .padding(24)
            }
            .background(ScreenBackground())
            .navigationTitle("Plan a stay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .presentationDetents([.large])
        .onChange(of: check.isValid) { _, valid in (valid ? Feedback.success : Feedback.warning).play() }
    }

    private var result: some View {
        let valid = check.isValid
        return HStack(alignment: .center, spacing: 12) {
            MiloView(mood: valid ? .calm : .concerned, size: 76)
            VStack(alignment: .leading, spacing: 4) {
                Text(valid ? "Still legal ✓" : "That breaks the rule")
                    .dbFont(.headline).foregroundStyle(valid ? Palette.success : Palette.danger)
                Text(message(valid: valid)).dbFont(.callout).foregroundStyle(Palette.ink)
            }
            Spacer(minLength: 0)
        }
        .chunkyCard(padding: 14)
        .animation(Motion.spring, value: valid)
        .accessibilityElement(children: .combine)
    }

    private func message(valid: Bool) -> String {
        if valid {
            let tail = leftAfter.map { " You'd have \($0) day\($0 == 1 ? "" : "s") left afterwards." } ?? ""
            return "Staying \(length) day\(length == 1 ? "" : "s") from \(entryDay.displayShort) keeps you inside the limit.\(tail)"
        }
        let breach = check.firstBreach.map { "You'd go over on \($0.display). " } ?? ""
        let max = check.maxValidLength
        return "\(breach)The longest safe stay from \(entryDay.displayShort) is \(max) day\(max == 1 ? "" : "s")."
    }
}
