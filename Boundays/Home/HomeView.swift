import SwiftUI
import SwiftData

/// Daily-open screen (wireframe "Home"): where you are, Milo's one-line status, every counter at a glance.
struct HomeView: View {
    @Environment(\.live) private var live
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall
    @Environment(\.switchTab) private var switchTab
    @State private var path: [PersistentIdentifier] = []
    @State private var showSettings = false

    var body: some View {
        let rows = live.rows
        NavigationStack(path: $path) {
            ScrollView {
                if rows.isEmpty {
                    EmptyHome()
                } else {
                    content(rows)
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .contentMargins(.bottom, 110, for: .scrollContent)
            .background(ScreenBackground())
            .overlay(alignment: .topTrailing) {
                Button { Feedback.tap.play(); showSettings = true } label: {
                    Image(systemName: "gearshape.fill").font(.system(size: 18, weight: .semibold)).foregroundStyle(Palette.mutedInk)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel("Settings")
                .padding(.trailing, 12)
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .navigationTitle("All counters")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PersistentIdentifier.self) { id in
                if let row = rows.first(where: { $0.id == id }) {
                    CounterDetailView(counter: row.counter, snapshot: row.snapshot, stays: live.stays)
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ rows: [CounterRow]) -> some View {
        let lead = rows.filter { !$0.snapshot.isInformational }.min { $0.snapshot.left < $1.snapshot.left } ?? rows[0]
        let country = CurrentLocation.countryCode(stays: live.stays)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(live.today.displayLong).dbFont(.kicker).foregroundStyle(Palette.sky)
                    Text(country.map { "You're in \(Country.name($0))" } ?? "Where are you today?")
                        .dbFont(.title).foregroundStyle(Palette.ink)
                }
                Spacer()
                MiloView(mood: lead.snapshot.status.miloMood, size: 78)
            }
            .padding(.top, 40)
            .rise(0)

            SpeechBubble(text: lead.snapshot.headline,
                         detail: Entitlement.allows(.earnBack, isPro: store.isPro) ? lead.snapshot.earnText : nil)
                .padding(.top, 8)
                .rise(1)

            VStack(spacing: 12) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    let locked = Entitlement.isCounterLocked(index: index, isPro: store.isPro)
                    Button {
                        if locked {
                            Feedback.tap.play()
                            showPaywall(.extraCounter)
                        } else {
                            Feedback.tap.play()
                            path.append(row.id)
                        }
                    } label: {
                        CounterCard(snapshot: row.snapshot, locked: locked, index: index)
                    }
                    .buttonStyle(PressableStyle())
                    .rise(index + 2)
                }
            }
            .padding(.top, 20)

            if !store.isPro {
                Text("Free plan · 1 counter. Tap a locked counter to see the limit paywall.")
                    .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 14)
                    .rise(rows.count + 2)
            }

            Button("Add trip") { switchTab(.trips) }
                .buttonStyle(.chunky(.primary))
                .padding(.top, 18)
                .rise(rows.count + 3)
        }
    }
}

/// First-run / nothing-counted state: Milo and a way forward, never a blank screen.
struct EmptyHome: View {
    @Environment(\.switchTab) private var switchTab

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 80)
            MiloView(mood: .calm, size: 160)
            Text("Nothing to count yet").dbFont(.title).foregroundStyle(Palette.ink)
            Text("Add a counter and log where you are. Milo does the maths.")
                .dbFont(.callout).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.center)
            Button("Add a counter") { switchTab(.counters) }
                .buttonStyle(.chunky(.primary))
                .padding(.top, 10)
        }
        .frame(maxWidth: .infinity)
    }
}
