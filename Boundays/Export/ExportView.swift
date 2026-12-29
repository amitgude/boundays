import SwiftUI
import StoreKit
import UniformTypeIdentifiers
import LinkPresentation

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
                Button(store.isPro ? "PDF for my accountant →" : "PDF for my accountant · Pro →") { export(.pdf) }
                    .buttonStyle(.chunky(.quiet)).frame(maxWidth: .infinity).padding(.top, 6).rise(4)

                Text(store.isPro ? "CSV and PDF are yours any time, even if you cancel."
                                 : "CSV is free forever. The polished PDF is part of Boundays Pro.")
                    .dbFont(.caption).foregroundStyle(Palette.mutedInk).frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center).padding(.top, 4)

                Text("Settings, subscription and privacy live behind the gear on Home.")
                    .dbFont(.caption).foregroundStyle(Palette.mutedInk).frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center).padding(.top, 18)
            }
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, 24, for: .scrollContent)
        .contentMargins(.bottom, 110, for: .scrollContent)
        .background(ScreenBackground())
        .sheet(item: $shareItem) { item in ActivityView(item: item).presentationDetents([.medium, .large]) }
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
        if format == .pdf, !Entitlement.allows(.pdfReport, isPro: store.isPro) { Feedback.tap.play(); showPaywall(.pdfReport); return }
        do {
            let url = try format == .csv ? report.writeCSV() : report.writePDF()
            Feedback.success.play()
            shareItem = ShareItem(url: url, type: format == .csv ? .commaSeparatedText : .pdf,
                                  title: format == .csv ? "Boundays report \(report.year).csv" : "Boundays report \(report.year).pdf")
        } catch {
            Feedback.warning.play()
            toast = "Couldn't create the report. Try again."
        }
    }
}

struct ShareItem: Identifiable {
    let id = UUID()
    var url: URL
    var type: UTType
    var title: String
}

/// The system share sheet, so the file can go to Mail, Files, AirDrop or an accountant's app.
struct ActivityView: UIViewControllerRepresentable {
    var item: ShareItem
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [ReportItemSource(item: item)], applicationActivities: nil)
    }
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

/// Hands the share sheet the file together with its real type, so a CSV shows as a CSV (not "Text Document")
/// and Mail, Numbers and Files treat it as one.
final class ReportItemSource: NSObject, UIActivityItemSource {
    let item: ShareItem
    init(item: ShareItem) { self.item = item }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { item.url }
    func activityViewController(_ controller: UIActivityViewController, itemForActivityType type: UIActivity.ActivityType?) -> Any? { item.url }
    func activityViewController(_ controller: UIActivityViewController, dataTypeIdentifierForActivityType type: UIActivity.ActivityType?) -> String { item.type.identifier }
    func activityViewController(_ controller: UIActivityViewController, subjectForActivityType type: UIActivity.ActivityType?) -> String { item.title }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = item.title
        metadata.originalURL = item.url
        metadata.url = item.url
        return metadata
    }
}
