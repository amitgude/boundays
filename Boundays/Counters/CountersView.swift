import SwiftUI
import SwiftData

/// Counters tab: every counter in one list, plus the way to add another (gated: Free gets one).
struct CountersView: View {
    @Environment(\.live) private var live
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall
    @State private var path: [PersistentIdentifier] = []
    @State private var adding = false

    var body: some View {
        let rows = live.rows
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Counters").dbFont(.title).foregroundStyle(Palette.ink)
                        Spacer()
                        Button("+ Add counter") { addTapped(count: rows.count) }
                            .buttonStyle(.plain)
                            .dbFont(.callout).fontWeight(.bold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Palette.sky))
                    }
                    .padding(.top, 16)
                    Text("Each counter is one rule. They all read the same trip log.")
                        .dbFont(.callout).foregroundStyle(Palette.mutedInk)

                    if rows.isEmpty {
                        VStack(spacing: 12) {
                            MiloView(mood: .calm, size: 130)
                            Text("No counters yet").dbFont(.headline).foregroundStyle(Palette.ink)
                            Text("Pick a rule like Schengen 90/180 or a 183-day tax line.")
                                .dbFont(.callout).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.top, 40)
                    }

                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                        let locked = Entitlement.isCounterLocked(index: index, isPro: store.isPro)
                        Button {
                            Feedback.tap.play()
                            if locked { showPaywall(.extraCounter) } else { path.append(row.id) }
                        } label: {
                            CounterCard(snapshot: row.snapshot, locked: locked, index: index)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 24, for: .scrollContent)
            .contentMargins(.bottom, 110, for: .scrollContent)
            .background(ScreenBackground())
            .navigationTitle("Counters")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PersistentIdentifier.self) { id in
                if let row = rows.first(where: { $0.id == id }) {
                    CounterDetailView(counter: row.counter, snapshot: row.snapshot, stays: live.stays)
                }
            }
            .sheet(isPresented: $adding) { AddCounterFlow() }
        }
    }

    private func addTapped(count: Int) {
        Feedback.tap.play()
        if Entitlement.canAddCounter(currentCount: count, isPro: store.isPro) { adding = true }
        else { showPaywall(.extraCounter) }
    }
}
