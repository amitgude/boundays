import SwiftUI
import StoreKit

/// Export tab (wireframe "Export report"): Milo, the report preview, CSV and PDF. Settings sit underneath so the
/// app has one place for subscription, counting preferences, privacy and support.
struct ExportView: View {
    @Environment(\.live) private var live
    @Environment(ProStore.self) private var store
    @Environment(\.showPaywall) private var showPaywall

    @State private var shareItem: ShareItem?
    @State private var toast: String?
    @State private var restoring = false

    private var report: Report { Report(rows: live.rows, stays: live.stays, today: live.today) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Export report").dbFont(.title).foregroundStyle(Palette.ink)
                    .padding(.top, 16).rise(0)

                MiloSays(mood: .celebrating, text: "Your year, adviser-ready.",
                         detail: "Every trip, every rule, every count, with the counting method stated.", miloSize: 96)
                    .padding(.top, 26).rise(1)

                preview.padding(.top, 16).rise(2)

                Button("Download CSV report") { export(.csv) }
                    .buttonStyle(.chunky).padding(.top, 16).rise(3)
                Button("PDF for my accountant →") { export(.pdf) }
                    .buttonStyle(.chunky(.quiet)).frame(maxWidth: .infinity).padding(.top, 6).rise(4)

                if !store.isPro {
                    Text("Reports are part of Daybound Pro. Your trips are always yours to see.")
                        .dbFont(.caption).foregroundStyle(Palette.mutedInk).frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center).padding(.top, 4)
                }

                SettingsSection(toast: $toast).padding(.top, 26).rise(5)
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 24, for: .scrollContent)
        .contentMargins(.bottom, 110, for: .scrollContent)
        .background(ScreenBackground())
        .sheet(item: $shareItem) { item in ActivityView(url: item.url).presentationDetents([.medium, .large]) }
        .overlay(alignment: .top) { ToastBanner(text: toast) }
        .onChange(of: toast) { _, new in
            guard new != nil else { return }
            Task { try? await Task.sleep(for: .seconds(2.4)); toast = nil }
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Report preview · \(String(report.year))").dbFont(.kicker).foregroundStyle(Palette.sky).padding(.bottom, 6)
            if report.lines.isEmpty {
                HStack(spacing: 10) {
                    MiloView(mood: .calm, size: 52)
                    Text("Add a counter and I'll put it here.").dbFont(.callout).foregroundStyle(Palette.mutedInk)
                }
            }
            ForEach(Array(report.lines.enumerated()), id: \.offset) { _, line in
                HStack {
                    Text(line.name).font(.system(size: 14, design: .rounded)).foregroundStyle(Palette.ink)
                    Spacer(minLength: 8)
                    Text(line.informational ? "\(line.used) days" : "\(line.used) / \(line.limit) days")
                        .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(Palette.ink)
                }
                .padding(.vertical, 9)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.hairline).frame(height: 1) }
            }
            Text("Estimates only — not tax or immigration advice.")
                .dbFont(.caption).foregroundStyle(Palette.mutedInk).padding(.top, 9)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .chunkyCard(padding: 16)
    }

    private enum Format { case csv, pdf }

    private func export(_ format: Format) {
        guard store.isPro else { Feedback.tap.play(); showPaywall(.export); return }
        do {
            let url = try format == .csv ? report.writeCSV() : report.writePDF()
            Feedback.success.play()
            shareItem = ShareItem(url: url)
        } catch {
            Feedback.warning.play()
            toast = "Couldn't create the report. Try again."
        }
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    var url: URL
}

/// The system share sheet, so the file can go to Mail, Files, AirDrop or an accountant's app.
struct ActivityView: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ToastBanner: View {
    var text: String?
    var body: some View {
        if let text {
            Text(text).dbFont(.callout).foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(Capsule().fill(Palette.ink))
                .padding(.top, 8).transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}
