import SwiftUI

/// Hard paywall after the personal insight (wireframe "paywall"), softened by an exit drawer that offers the free counter.
/// The same view serves contextual paywalls: pass the `feature` the user ran into and the headline adapts.
struct PaywallView: View {
    enum Outcome { case subscribed, free }

    var goal: Goal = .schengen
    var feature: ProFeature?
    var counterName: String
    var onFinish: (Outcome) -> Void

    @Environment(ProStore.self) private var store
    @State private var selected: PlanOption.Kind = .yearly
    @State private var showDrawer = false
    @State private var message: String?
    @State private var showTerms = false
    @State private var ctaBreath = false

    private var headline: String {
        if let feature { return feature.paywallHeadline }
        switch goal {
        case .schengen: return "Never miscount\nSchengen again"
        case .tax: return "Never miscount\nthe tax line again"
        case .visa: return "Never miscount\na visa again"
        case .curious: return "Never miscount\na border again"
        }
    }

    private var yearly: PlanOption? { store.plans.first { $0.kind == .yearly } }
    private var monthly: PlanOption? { store.plans.first { $0.kind == .monthly } }
    private var chosen: PlanOption? { selected == .yearly ? yearly : monthly }
    private var trialDays: Int { chosen?.trialDays ?? yearly?.trialDays ?? 7 }
    private var savings: Int? {
        guard let yearly, let monthly else { return nil }
        return PlanOption.savingsPercent(yearly: yearly.priceValue, monthly: monthly.priceValue)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                HStack {
                    Button {
                        Feedback.tap.play()
                        // The "keep one counter free" drawer is for first-run; a contextual paywall just closes.
                        if feature != nil { onFinish(.free) } else { withAnimation(Motion.spring) { showDrawer = true } }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Palette.mutedInk)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Close")
                    Spacer()
                }
                content
            }
            .padding(.horizontal, 24)

            if showDrawer {
                ExitDrawer(counterName: counterName,
                           useFree: { Feedback.selection.play(); onFinish(.free) },
                           backToTrial: { withAnimation(Motion.spring) { showDrawer = false } })
                    .transition(.opacity)
            }
        }
        .sheet(isPresented: $showTerms) { TermsSheet() }
        .task { if store.loadState == .idle || store.loadState == .failed { await store.loadProducts() } }
    }

    @ViewBuilder
    private var content: some View {
        switch store.loadState {
        case .idle, .loading where store.plans.isEmpty:
            StatusPane(mood: .calm, title: "Fetching your plans…", detail: "One moment, Milo is asking the App Store.", showsProgress: true)
        case .failed where store.plans.isEmpty:
            StatusPane(mood: .concerned, title: "Couldn't reach the App Store",
                       detail: "Check your connection and try again. Your free counter works without it.",
                       primary: ("Try again", { Task { await store.loadProducts() } }),
                       secondary: ("Continue with the free counter", { onFinish(.free) }))
        default:
            plans
        }
    }

    private var plans: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    MiloView(mood: .calm, size: 64).rise(0)
                    Text(headline)
                        .dbFont(.title)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Palette.ink)
                        .padding(.top, 4)
                        .rise(1)
                    TrialTimeline(trialDays: trialDays)
                        .padding(.top, 14)
                        .rise(2)
                    Text("\(trialDays)-day free trial timeline")
                        .dbFont(.caption)
                        .foregroundStyle(Palette.mutedInk)
                        .padding(.top, 6)
                        .rise(2)
                    VStack(spacing: 14) {
                        if let yearly {
                            PlanCard(plan: yearly, savingsPercent: savings, selected: selected == .yearly) { select(.yearly) }
                        }
                        if let monthly {
                            PlanCard(plan: monthly, savingsPercent: nil, selected: selected == .monthly) { select(.monthly) }
                        }
                    }
                    .padding(.top, 18)
                    .rise(3)
                    VStack(alignment: .leading, spacing: 8) {
                        benefit("Milo logs your trips from GPS — only the country is saved, on this phone")
                        benefit("Leave-by alerts at 30, 7 and 3 days")
                        benefit("Unlimited counters — Schengen, tax, visa, custom")
                        benefit("Accountant-ready PDF & CSV export")
                        benefit("Your history is never locked, even if you cancel")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)
                    .rise(4)
                }
                .padding(.horizontal, 6)   // room for the selected plan's 1.015 scale and glow
                .padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            if let message {
                Text(message).dbFont(.caption).foregroundStyle(Palette.danger)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 6)
                    .transition(.opacity)
            }
            Button {
                Task { await buy() }
            } label: {
                if store.isBusy { ProgressView().tint(.white) } else { Text(ctaTitle) }
            }
            .buttonStyle(.chunky(.accent))
            .disabled(store.isBusy || chosen == nil)
            .scaleEffect(ctaBreath ? 1.0 : 1.03)    // breathes once, then stops: no endless sales pulse
            .onAppear { withAnimation(.easeInOut(duration: 0.9)) { ctaBreath = true } }

            Text(disclosure)
                .dbFont(.pill).fontWeight(.medium)
                .foregroundStyle(Palette.mutedInk)
                .multilineTextAlignment(.center)
                .padding(.top, 6)
            HStack(spacing: 14) {
                if chosen?.trialDays != nil { Text("No charge today") }
                if chosen?.trialDays != nil { Text("·") }
                Button("Restore purchases") { Task { await restore() } }
                Text("·")
                Button("Terms") { showTerms = true }
            }
            .dbFont(.pill).fontWeight(.medium)
            .foregroundStyle(Palette.mutedInk)
            .padding(.vertical, 6)
            .padding(.bottom, 4)
        }
    }

    private var ctaTitle: String { chosen?.trialDays != nil ? "Start my free week" : "Subscribe" }

    private var disclosure: String {
        guard let chosen else { return "" }
        let period = chosen.kind == .yearly ? "year" : "month"
        let trial = chosen.trialDays.map { "\($0) days free, then " } ?? ""
        return "\(trial)\(chosen.displayPrice) per \(period). Renews automatically. Cancel anytime in Settings."
    }

    private func benefit(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Palette.success))
            Text(text).dbFont(.callout).foregroundStyle(Palette.ink)
        }
    }

    private func select(_ kind: PlanOption.Kind) {
        Feedback.selection.play()
        withAnimation(Motion.spring) { selected = kind; message = nil }
    }

    private func buy() async {
        guard let chosen else { return }
        message = nil
        Feedback.tap.play()
        switch await store.purchase(chosen) {
        case .success:
            Feedback.celebrate.play()
            onFinish(.subscribed)
        case .cancelled: break
        case .pending: withAnimation { message = "Waiting for approval. Pro turns on as soon as it's confirmed." }
        case .failed(let reason): withAnimation { message = reason }; Feedback.error.play()
        }
    }

    private func restore() async {
        message = nil
        if await store.restore() {
            Feedback.celebrate.play()
            onFinish(.subscribed)
        } else {
            withAnimation { message = "Nothing to restore for this Apple ID yet." }
        }
    }
}

/// Milo + message + up to two actions, for the loading and error states.
struct StatusPane: View {
    var mood: MiloMood
    var title: String
    var detail: String
    var showsProgress = false
    var primary: (String, () -> Void)?
    var secondary: (String, () -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            MiloView(mood: mood, size: 150)
            Text(title).dbFont(.title).foregroundStyle(Palette.ink).multilineTextAlignment(.center)
            Text(detail).dbFont(.callout).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.center)
            if showsProgress { ProgressView().padding(.top, 4) }
            Spacer()
            if let primary { Button(primary.0, action: primary.1).buttonStyle(.chunky(.primary)) }
            if let secondary { Button(secondary.0, action: secondary.1).buttonStyle(.chunky(.quiet)) }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }
}
