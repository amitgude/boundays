import SwiftUI
import UIKit

/// Alerts tab (wireframe "Milo's watch"): the widget preview and the three notification switches.
struct AlertsView: View {
    @Environment(\.live) private var live
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("alert.limit") private var limit = true
    @AppStorage("alert.weekly") private var weekly = true
    @AppStorage("alert.tripCheckIns") private var tripCheckIns = false
    @State private var permission: AlertScheduler.Permission = .unknown

    private var nearest: CounterSnapshot? {
        live.rows.enumerated()
            .filter { !Entitlement.isCounterLocked(index: $0.offset, isPro: store.isPro) && !$0.element.snapshot.isInformational }
            .map(\.element.snapshot)
            .min { $0.left < $1.left }
    }

    private var currentCountryName: String {
        CurrentLocation.countryCode(stays: live.stays).map(Country.name) ?? "your last trip"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Milo's watch").dbFont(.title).foregroundStyle(Palette.ink)
                    .padding(.top, 16).rise(0)

                WidgetPreview(snapshot: nearest).padding(.top, 14).rise(1)

                if permission == .denied {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            MiloView(mood: .concerned, size: 56)
                            Text("Notifications are off for Daybound. I can't warn you before a limit.")
                                .dbFont(.callout).foregroundStyle(Palette.ink)
                        }
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        }
                        .buttonStyle(.chunky(.secondary))
                    }
                    .chunkyCard(padding: 14)
                    .padding(.top, 11)
                }

                switchRow("Leave-by warnings", "30, 7 and 3 days before any limit, and on the last safe day", isOn: $limit, delay: 2)
                switchRow("Weekly Milo report", "Every Monday: where you stand", isOn: $weekly, delay: 3)
                switchRow("Trip check-ins", "“Still in \(currentCountryName)?” when a trip should have ended", isOn: $tripCheckIns, delay: 4)

                if !store.isPro {
                    Text("Alerts are part of Daybound Pro.")
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk)
                        .frame(maxWidth: .infinity).padding(.top, 14)
                }
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 24, for: .scrollContent)
        .contentMargins(.bottom, 110, for: .scrollContent)
        .background(ScreenBackground())
        .task(id: scenePhase) { permission = await AlertScheduler.shared.permission() }
    }

    private func switchRow(_ title: String, _ detail: String, isOn: Binding<Bool>, delay: Int) -> some View {
        // A switch only reads "on" when the preference is on AND iOS will actually deliver the notification.
        let gated = Binding(get: { isOn.wrappedValue && store.isPro && permission == .granted }, set: { newValue in
            guard store.isPro else { Feedback.tap.play(); showPaywall(.alerts); return }
            if newValue { Task { await turnOn(isOn) } } else { isOn.wrappedValue = false; Feedback.selection.play() }
        })
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
                Text(detail).dbFont(.caption).foregroundStyle(Palette.mutedInk).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            MiloSwitch(isOn: gated).accessibilityLabel(title)
        }
        .chunkyCard(padding: 14)
        .padding(.top, 11)
        .rise(delay)
    }

    /// Notification permission is requested here, in context, the first time a switch goes on.
    private func turnOn(_ binding: Binding<Bool>) async {
        if await AlertScheduler.shared.permission() == .unknown { _ = await AlertScheduler.shared.requestPermission() }
        permission = await AlertScheduler.shared.permission()
        binding.wrappedValue = permission == .granted
        (permission == .granted ? Feedback.success : Feedback.warning).play()
    }
}

/// The wireframe's switch: 54×32, sky when on, white knob that springs across.
struct MiloSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Capsule()
                .fill(isOn ? Palette.tripDot : Palette.tickRing)
                .frame(width: 54, height: 32)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(.white).frame(width: 26, height: 26).padding(3)
                        .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                }
                .animation(Motion.snappy, value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

/// Mirror of the home-screen widget (built in M8): nearest limit, days left, safe-until.
struct WidgetPreview: View {
    var snapshot: CounterSnapshot?

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text("DAYBOUND WIDGET").font(.system(size: 12, weight: .medium, design: .rounded)).tracking(1.2).opacity(0.75)
                Text(snapshot.map { "\($0.left) days" } ?? "No counters")
                    .font(.system(size: 34, weight: .heavy, design: .rounded)).padding(.top, 4)
                    .contentTransition(.numericText())
                Text(snapshot?.unit ?? "Add a counter to see it here").font(.system(size: 13.5, design: .rounded)).opacity(0.9)
                if let snapshot {
                    Text(snapshot.headline).font(.system(size: 13, design: .rounded)).opacity(0.75).padding(.top, 5)
                }
            }
            Spacer()
            MiloView(mood: snapshot?.status.miloMood ?? .calm, size: 74)
        }
        .foregroundStyle(.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(LinearGradient(colors: [Color(hex: 0x0C2A4A), Color(hex: 0x155E8A)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .shadow(color: Color(hex: 0x0C2A4A).opacity(0.5), radius: 18, y: 14))
        .animation(Motion.spring, value: snapshot)
        .accessibilityElement(children: .combine)
    }
}
