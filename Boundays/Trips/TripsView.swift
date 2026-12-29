import SwiftUI
import SwiftData
import UIKit

/// One row on the timeline: a trip the user logged, or a stay the app detected on its own.
struct TimelineItem: Identifiable {
    enum Source { case manual(Trip), auto }
    var id: String
    var country: String
    var start: Day
    var end: Day?
    var source: Source

    var isAuto: Bool { if case .auto = source { true } else { false } }
}

/// Timeline tab (wireframe "Timeline — log once, every counter updates"): newest trip first on a dashed rail.
struct TripsView: View {
    @Environment(\.live) private var live
    @Environment(\.modelContext) private var context
    @Environment(ProStore.self) private var store
    @Environment(LocationTracker.self) private var tracker
    @Environment(\.showPaywall) private var showPaywall
    @Query private var profiles: [UserProfile]
    @State private var editing: TripFormSheet.Mode?
    @State private var toast: Toast?
    @State private var showPrimer = false

    struct Toast: Equatable { var text: String; var mood: MiloMood }

    private var items: [TimelineItem] {
        let manual = live.trips.map {
            TimelineItem(id: "t-\($0.persistentModelID.hashValue)", country: $0.countryCode, start: Day(date: $0.startDate),
                         end: $0.endDate.map { Day(date: $0) }, source: .manual($0))
        }
        let auto = StayBuilder.autoStays(trips: live.trips.map { $0.value() }, records: live.records.map { $0.value() }, today: live.today)
            .map { TimelineItem(id: "a-\($0.countryCode)-\($0.start.ordinal)", country: $0.countryCode, start: $0.start, end: $0.end, source: .auto) }
        return (manual + auto).sorted { ($0.start, $0.country) > ($1.start, $1.country) }
    }

    var body: some View {
        let items = items
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Your trips").dbFont(.title).foregroundStyle(Palette.ink)
                        Spacer()
                        ChoiceChip(title: "+ Add trip", selected: true) { editing = .add() }
                    }
                    .padding(.top, 16)
                    Text("One log. Every counter recounts instantly.")
                        .dbFont(.callout).foregroundStyle(Palette.mutedInk)
                        .padding(.top, 2).padding(.bottom, 4)

                    if items.isEmpty {
                        EmptyTrips { editing = .add() }
                    } else {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                            TripRow(item: item, isLast: index == items.count - 1,
                                    homeBase: profiles.first?.homeCountry == item.country) {
                                Feedback.tap.play()
                                switch item.source {
                                case .manual(let trip): editing = .edit(trip)
                                case .auto: editing = .add(prefill: Stay(countryCode: item.country, start: item.start, end: item.end))
                                }
                            }
                            .rise(index)
                        }
                    }

                    AutoTrackingCard(tracker: tracker, isPro: store.isPro,
                                     loggedCountry: CurrentLocation.countryCode(stays: live.stays),
                                     logDetected: { code in editing = .add(prefill: Stay(countryCode: code, start: live.today, end: nil)) }) {
                        if store.isPro { showPrimer = true } else { showPaywall(.autoTracking) }
                    }
                    .padding(.top, 18)

                    Button("Import from calendar — coming soon") {}
                        .buttonStyle(.chunky(.quiet))
                        .disabled(true)
                        .opacity(0.6)
                        .padding(.top, 6)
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
        .sheet(isPresented: $showPrimer) { LocationPrimerSheet { tracker.enable() } }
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

/// Opt-in GPS tracking: what it does, what state it's in, and the way to turn it on or off.
struct AutoTrackingCard: View {
    var tracker: LocationTracker
    var isPro: Bool
    /// Where the trip log says you are right now (the ongoing stay), which always wins over a GPS fix.
    var loggedCountry: String?
    var logDetected: (String) -> Void
    var turnOn: () -> Void

    /// A GPS fix in a different country than the log says: say so instead of contradicting the Home screen.
    private var mismatch: String? {
        guard tracker.isEnabled, let seen = tracker.lastCountry, let logged = loggedCountry, seen != logged else { return nil }
        return seen
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MiloView(mood: tracker.access == .denied && tracker.isEnabled ? .concerned : .calm, size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("Auto-tracking").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
                        if !isPro { Pill(text: "Pro", kind: .info) }
                    }
                    Text(status).dbFont(.caption).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            if !tracker.isEnabled {
                Button("Let Milo log trips for me", action: turnOn).buttonStyle(.chunky(.secondary))
            } else {
                if tracker.access == .denied || tracker.access == .whenInUse {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    .buttonStyle(.chunky(.secondary))
                }
                if let seen = mismatch {
                    Button("Log \(Country.name(seen)) from today") { logDetected(seen) }.buttonStyle(.chunky(.secondary))
                }
                Button("Turn off auto-tracking") { tracker.disable() }.buttonStyle(.chunky(.quiet))
            }
        }
        .chunkyCard(padding: 14)
    }

    private var status: String {
        guard tracker.isEnabled else { return "Only the country is saved, on this phone. Trips you log yourself always win." }
        switch tracker.access {
        case .always:
            if let seen = mismatch, let logged = loggedCountry {
                return "On. My last GPS fix was in \(Country.name(seen)), but your log still says \(Country.name(logged)), and what you log wins. Log \(Country.name(seen)) to update your counters."
            }
            return tracker.lastCountry.map { "On. Last seen in \(Country.name($0))." } ?? "On. I'll note it when you change country."
        case .whenInUse: return "On while you use the app. Choose “Always” in Settings so I can count with the app closed."
        case .denied: return "Location is off for Boundays. You can still log trips by hand."
        case .notDetermined: return "Waiting for your answer to the location prompt."
        }
    }
}

extension TripFormSheet.Mode: Identifiable {
    var id: String {
        switch self {
        case .add(let prefill): "add-\(prefill?.countryCode ?? "")-\(prefill?.start.ordinal ?? 0)"
        case .edit(let trip): "edit-\(trip.persistentModelID.hashValue)"
        }
    }
}

struct TripRow: View {
    var item: TimelineItem
    var isLast: Bool
    var homeBase: Bool
    var action: () -> Void

    @Environment(\.live) private var live

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            VStack(spacing: 3) {
                Circle().fill(item.isAuto ? Palette.tripRing : Palette.tripDot).frame(width: 15, height: 15)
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
                    HStack(spacing: 8) {
                        Text("\(Country.flag(item.country)) \(Country.name(item.country))")
                            .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
                        if item.isAuto { Pill(text: "Auto", kind: .info) }
                    }
                    Text(TripText.detail(start: item.start, end: item.end, today: live.today, verdict: verdict(), homeBase: homeBase))
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .chunkyCard(padding: 14)
            }
            .buttonStyle(PressableStyle())
            .accessibilityHint(item.isAuto ? "Detected by Milo. Opens a form to correct it" : "Opens this trip to edit")
        }
        .padding(.top, 14)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Planned trips show whether they keep every counter inside its limit.
    private func verdict() -> String? {
        guard item.start > live.today, case .manual(let trip) = item.source else { return nil }
        let others = StayBuilder.stays(trips: live.trips.filter { $0.persistentModelID != trip.persistentModelID }.map { $0.value() },
                                       records: live.records.map { $0.value() }, today: live.today)
        let inputs = live.counters.compactMap { c in c.rule.map { TripImpact.Input(title: c.title, rule: $0) } }
        let impacts = TripImpact.evaluate(trip: Stay(countryCode: item.country, start: item.start, end: item.end),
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
