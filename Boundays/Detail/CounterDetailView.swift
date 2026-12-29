import SwiftUI
import SwiftData

/// Counter detail (wireframe "Counter detail — the rule, in plain words"): ring, key dates, how the rule counts, planner.
struct CounterDetailView: View {
    var counter: Counter
    var snapshot: CounterSnapshot
    var stays: [Stay]

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.live) private var live
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall
    @State private var showPlanner = false
    @State private var confirmDelete = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(snapshot.title).dbFont(.kicker).foregroundStyle(Palette.sky)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                    .rise(0)
                CounterRing(progress: snapshot.progress, centerValue: snapshot.ringValue, caption: snapshot.unit,
                            warn: snapshot.status == .warn || snapshot.status == .danger)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
                    .rise(1)

                HStack(spacing: 10) {
                    statCard(label: "Used", value: snapshot.isInformational ? "\(snapshot.used) days" : "\(snapshot.used) / \(snapshot.limit)", size: 19)
                    statCard(label: snapshot.leaveLabel, value: snapshot.leaveValue, size: 14)
                }
                .padding(.top, 6)
                .rise(2)

                if let earn = snapshot.earnText {
                    let unlocked = Entitlement.allows(.earnBack, isPro: store.isPro)
                    Button {
                        if !unlocked { Feedback.tap.play(); showPaywall(.earnBack) }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: unlocked ? "arrow.uturn.backward.circle.fill" : "lock.fill").foregroundStyle(Palette.sky)
                                .accessibilityHidden(true)
                            Text(unlocked ? earn : "When do days come back?").dbFont(.callout).fontWeight(.semibold).foregroundStyle(Palette.ink)
                            Spacer()
                            if !unlocked { Pill(text: "Pro", kind: .info) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .chunkyCard(padding: 14)
                    .padding(.top, 12)
                    .accessibilityElement(children: .combine)
                    .rise(3)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        MiloView(mood: snapshot.status.miloMood, size: 52)
                        Text("How this rule counts").dbFont(.kicker).foregroundStyle(Palette.sky)
                    }
                    Text(snapshot.method)
                        .dbFont(.body).foregroundStyle(Palette.ink)
                        .lineSpacing(3)
                    if snapshot.rule.breach == .reaches {
                        Text("Reaching \(snapshot.limit) days is the line: the next day you're past it.")
                            .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                    }
                    Text("Estimates only. Boundays counts days; it is not tax or legal advice.")
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .chunkyCard()
                .padding(.top, 12)
                .rise(4)

                if !snapshot.isInformational {
                    Button(store.isPro ? "What if I stay 10 more days?" : "What if I stay 10 more days? · Pro") {
                        Feedback.tap.play()
                        if Entitlement.allows(.planner, isPro: store.isPro) { showPlanner = true } else { showPaywall(.planner) }
                    }
                    .buttonStyle(.chunky(.primary))
                    .padding(.top, 18)
                    .rise(5)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .background(ScreenBackground())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Delete counter", systemImage: "trash", role: .destructive) { confirmDelete = true }
                } label: {
                    Image(systemName: "ellipsis.circle").foregroundStyle(Palette.mutedInk)
                }
                .accessibilityLabel("Counter options")
            }
        }
        .confirmationDialog("Delete \(snapshot.title)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete counter", role: .destructive) {
                context.delete(counter)
                try? context.save()
                dismiss()
            }
        } message: {
            Text("Your trips stay. Only this counter goes away.")
        }
        .sheet(isPresented: $showPlanner) {
            SafeStaySheet(snapshot: snapshot, stays: stays, today: live.today)
        }
    }

    private func statCard(label: String, value: String, size: CGFloat) -> some View {
        VStack(spacing: 4) {
            Text(label).dbFont(.kicker).foregroundStyle(Palette.sky)
            Text(value)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .chunkyCard(padding: 13)
        .accessibilityElement(children: .combine)
    }
}
