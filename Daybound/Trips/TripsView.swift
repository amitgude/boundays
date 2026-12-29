import SwiftUI
import SwiftData

/// Timeline tab (wireframe "Timeline — log once, every counter updates"): newest trip first on a dashed rail.
struct TripsView: View {
    @Environment(\.live) private var live
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @State private var editing: TripFormSheet.Mode?
    @State private var toast: Toast?

    struct Toast: Equatable { var text: String; var mood: MiloMood }

    private var trips: [Trip] {
        live.trips.sorted { ($0.startDate, $0.countryCode) > ($1.startDate, $1.countryCode) }
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Your trips").dbFont(.title).foregroundStyle(Palette.ink)
                        Spacer()
                        ChoiceChip(title: "+ Add trip", selected: true) { editing = .add }
                    }
                    .padding(.top, 16)
                    Text("One log. Every counter recounts instantly.")
                        .dbFont(.callout).foregroundStyle(Palette.mutedInk)
                        .padding(.top, 2).padding(.bottom, 4)

                    if trips.isEmpty {
                        EmptyTrips { editing = .add }
                    } else {
                        ForEach(Array(trips.enumerated()), id: \.element.persistentModelID) { index, trip in
                            TripRow(trip: trip, isLast: index == trips.count - 1,
                                    homeBase: profiles.first?.homeCountry == trip.countryCode) {
                                Feedback.tap.play()
                                editing = .edit(trip)
                            }
                            .rise(index)
                        }
                    }

                    Button("Import from calendar — coming soon") {}
                        .buttonStyle(.chunky(.quiet))
                        .disabled(true)
                        .opacity(0.6)
                        .padding(.top, 10)
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .contentMargins(.bottom, 110, for: .scrollContent)

            if let toast {
                MiloSays(mood: toast.mood, text: toast.text, miloSize: 64)
                    .padding(.horizontal, 24).padding(.top, 8)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .background(ScreenBackground())
        .sheet(item: $editing) { mode in
            TripFormSheet(mode: mode) { outcome in show(outcome) }
        }
    }

    private func show(_ outcome: TripFormSheet.Outcome) {
        let toast: Toast
        switch outcome {
        case .saved(let legal): toast = Toast(text: legal ? "Logged. Still legal ✓" : "Logged. Careful: that breaks a limit.", mood: legal ? .celebrating : .concerned)
        case .deleted: toast = Toast(text: "Trip removed. Counters recounted.", mood: .calm)
        }
        withAnimation(Motion.spring) { self.toast = toast }
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            withAnimation(Motion.spring) { self.toast = nil }
        }
    }
}

extension TripFormSheet.Mode: Identifiable {
    var id: String {
        switch self {
        case .add: "add"
        case .edit(let trip): "edit-\(trip.persistentModelID.hashValue)"
        }
    }
}

struct TripRow: View {
    var trip: Trip
    var isLast: Bool
    var homeBase: Bool
    var action: () -> Void

    @Environment(\.live) private var live

    var body: some View {
        let value = trip.value()
        HStack(alignment: .top, spacing: 13) {
            VStack(spacing: 3) {
                Circle().fill(Palette.tripDot).frame(width: 15, height: 15)
                    .overlay(Circle().strokeBorder(Palette.tripRing, lineWidth: 3))
                    .padding(.top, 14)
                if !isLast {
                    Rectangle().fill(Color.clear)
                        .overlay(alignment: .top) {
                            VStack(spacing: 5) { ForEach(0..<40, id: \.self) { _ in Capsule().fill(Palette.tripRing).frame(width: 3, height: 5) } }
                        }
                        .frame(width: 3)
                        .clipped()
                }
            }
            Button(action: action) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Country.flag(trip.countryCode)) \(Country.name(trip.countryCode))")
                        .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
                    Text(TripText.detail(start: value.start, end: value.end, today: live.today, verdict: verdict(value), homeBase: homeBase))
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .chunkyCard(padding: 14)
            }
            .buttonStyle(PressableStyle())
            .accessibilityHint("Opens this trip to edit")
        }
        .padding(.top, 14)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Planned trips show whether they keep every counter inside its limit.
    private func verdict(_ value: TripValue) -> String? {
        guard value.start > live.today else { return nil }
        let others = StayBuilder.stays(trips: live.trips.filter { $0.persistentModelID != trip.persistentModelID }.map { $0.value() },
                                       records: live.records.map { $0.value() }, today: live.today)
        let inputs = live.counters.compactMap { c in c.rule.map { TripImpact.Input(title: c.title, rule: $0) } }
        let impacts = TripImpact.evaluate(trip: Stay(countryCode: value.countryCode, start: value.start, end: value.end),
                                          others: others, counters: inputs, today: live.today)
        return TripImpact.verdict(impacts)
    }
}

struct EmptyTrips: View {
    var add: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            MiloView(mood: .calm, size: 150)
            Text("No trips yet").dbFont(.headline).foregroundStyle(Palette.ink)
            Text("Log where you've been once. Every counter works out the rest.")
                .dbFont(.callout).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.center)
            Button("Add your first trip", action: add).buttonStyle(.chunky(.primary)).padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}
