import SwiftUI
import StoreKit
import UIKit
import SwiftData

/// Subscription, counting preferences, privacy, support and the disclaimer.
struct SettingsSection: View {
    @Environment(\.live) private var live
    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall
    @Environment(\.modelContext) private var context
    @Binding var toast: String?

    @AppStorage(Feedback.soundDefaultsKey) private var sound = true
    @State private var managing = false
    @State private var restoring = false

    /// Where support mail goes. Placeholder until the real address exists.
    static let supportEmail = "boundays.support@gmail.com"

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("Settings").dbFont(.title).foregroundStyle(Palette.ink)

            card("Boundays Pro", store.isPro ? "Active. Thank you for supporting an app with no ads and no account." : "Free plan: one counter, manual logging, full history and CSV export.") {
                if store.isPro {
                    Button("Manage subscription") { managing = true }.buttonStyle(.chunky(.secondary))
                } else {
                    Button("See Pro") {
                        dismiss()   // the paywall is presented by the app shell, so close this sheet first
                        Task { try? await Task.sleep(for: .milliseconds(450)); showPaywall(.extraCounter) }
                    }.buttonStyle(.chunky(.secondary))
                }
                Button(restoring ? "Restoring…" : "Restore purchases") { restore() }
                    .buttonStyle(.chunky(.quiet)).frame(maxWidth: .infinity).disabled(restoring)
            }

            countingCard

            card("Sounds", "Soft taps and chimes. Haptics stay on.") {
                Toggle("Sounds", isOn: $sound).tint(Palette.sky).dbFont(.body).foregroundStyle(Palette.ink)
            }

            card("Private by design", "Your trips and counters live on this phone only. No account, no server, no analytics. The only network call is looking up which country a GPS point is in, and only the country is kept.") {}

            card("Help", "Questions, ideas, a rule that looks wrong? Milo reads every message.") {
                if let url = URL(string: "mailto:\(Self.supportEmail)?subject=Boundays") {
                    Link("Email support", destination: url).dbFont(.button).foregroundStyle(Palette.sky)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }

            #if DEBUG
            card("Developer", "Screenshot-ready data: replaces every counter, trip and day record with the wireframe's Schengen persona.") {
                Button("Replace with demo data") { loadDemo() }.buttonStyle(.chunky(.secondary))
            }
            #endif

            Text("Boundays counts days; it is not tax or legal advice.")
                .dbFont(.caption).foregroundStyle(Palette.mutedInk).frame(maxWidth: .infinity)
                .multilineTextAlignment(.center).padding(.top, 8)
            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                .dbFont(.caption).foregroundStyle(Palette.mutedInk).frame(maxWidth: .infinity)
        }
        .manageSubscriptionsSheet(isPresented: $managing)
    }

    private var countingCard: some View {
        card("How days are counted", "Pick how arrival and departure days count for each counter. Official rules vary, so check the one that applies to you.") {
            if live.rows.isEmpty {
                Text("Counters you add will show up here.").dbFont(.caption).foregroundStyle(Palette.mutedInk)
            }
            ForEach(live.rows) { row in
                HStack {
                    Text("\(row.snapshot.flag) \(row.snapshot.title)").dbFont(.callout).foregroundStyle(Palette.ink).lineLimit(1)
                    Spacer(minLength: 8)
                    Menu {
                        Picker("Counting", selection: Binding(get: { row.counter.countingMode }, set: { row.counter.countingMode = $0; Feedback.selection.play() })) {
                            ForEach(CountingMode.allCases, id: \.self) { Text($0.title).tag($0) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(row.counter.countingMode.title).dbFont(.caption).foregroundStyle(Palette.sky)
                            Image(systemName: "chevron.up.chevron.down").font(.system(size: 10, weight: .bold)).foregroundStyle(Palette.sky).accessibilityHidden(true)
                        }
                        .padding(.horizontal, 10).frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .accessibilityLabel("Counting for \(row.snapshot.title)")
                }
            }
        }
    }

    private func card<Content: View>(_ title: String, _ detail: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
            Text(detail).dbFont(.caption).foregroundStyle(Palette.mutedInk).fixedSize(horizontal: false, vertical: true)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 16)
    }

    #if DEBUG
    private func loadDemo() {
        try? context.delete(model: Trip.self)
        try? context.delete(model: DayRecord.self)
        try? context.delete(model: Counter.self)
        DemoData.seed(into: context, today: Day(date: .now))
        try? context.save()
        Feedback.success.play()
        toast = "Demo data loaded."
    }
    #endif

    private func restore() {
        restoring = true
        Task {
            let active = await store.restore()
            restoring = false
            (active ? Feedback.success : Feedback.warning).play()
            toast = active ? "Pro restored. Welcome back!" : "No active subscription found for this Apple ID."
        }
    }
}

extension CountingMode {
    var title: String {
        switch self {
        case .arrivalAndDeparture: "Arrival & departure"
        case .overnightOnly: "Nights only"
        case .fullDaysOnly: "Full days only"
        }
    }
}
