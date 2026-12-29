import Foundation
import UIKit

/// Everything an adviser needs on one report: the counters with their counted days and the counting method in
/// plain words, then every stay. Built from the same snapshots the app shows, so the report never disagrees with
/// the screen. Pure values in, CSV text or PDF data out.
struct Report {
    struct Line: Equatable {
        var name: String
        var used: Int
        var limit: Int
        var left: Int
        var status: String
        var method: String
        var informational: Bool
    }

    struct StayLine: Equatable {
        var country: String
        var from: String
        var to: String
        var days: Int
    }

    static let disclaimer = "Estimates only — not tax or immigration advice. Daybound counts days; check the rules that apply to you with a qualified adviser."

    var generated: Day
    var lines: [Line]
    var stays: [StayLine]

    init(rows: [CounterRow], stays: [Stay], today: Day) {
        generated = today
        lines = rows.map { row in
            let s = row.snapshot
            return Line(name: s.title, used: s.used, limit: s.limit, left: s.left, status: s.pill,
                        method: s.method, informational: s.isInformational)
        }
        self.stays = stays.sorted { $0.start > $1.start }.map { stay in
            let end = stay.end ?? today
            return StayLine(country: Country.name(stay.countryCode), from: stay.start.display,
                            to: stay.end == nil ? "ongoing (\(today.display))" : end.display,
                            days: max(0, end.ordinal - stay.start.ordinal + 1))
        }
    }

    var year: Int { generated.year }

    // MARK: CSV

    /// RFC 4180 quoting, plus a leading apostrophe on anything a spreadsheet could read as a formula.
    static func csvField(_ value: String) -> String {
        var text = value
        if let first = text.first, "=+-@\t\r".contains(first) { text = "'" + text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    func csv() -> String {
        var rows: [[String]] = [
            ["Daybound report", "Generated \(generated.display)"],
            [],
            ["Counter", "Days used", "Limit", "Days left", "Status", "How days are counted"],
        ]
        for l in lines {
            rows.append([l.name, "\(l.used)", l.informational ? "" : "\(l.limit)", l.informational ? "" : "\(l.left)", l.status, l.method])
        }
        rows += [[], ["Country", "From", "To", "Days present"]]
        for s in stays { rows.append([s.country, s.from, s.to, "\(s.days)"]) }
        rows += [[], [Report.disclaimer]]
        return rows.map { $0.map(Report.csvField).joined(separator: ",") }.joined(separator: "\n") + "\n"
    }

    /// Writes the CSV to a temporary file and returns its URL, ready for the share sheet.
    func writeCSV() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("daybound-report-\(year).csv")
        try csv().write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: PDF

    func pdfData() -> Data {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)   // A4 in points
        let margin: CGFloat = 48
        let width = page.width - margin * 2
        let ink = UIColor(red: 0.09, green: 0.20, blue: 0.29, alpha: 1)
        let muted = UIColor(red: 0.42, green: 0.51, blue: 0.59, alpha: 1)
        let blue = UIColor(red: 0.18, green: 0.50, blue: 0.85, alpha: 1)

        func font(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont {
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        }

        let renderer = UIGraphicsPDFRenderer(bounds: page, format: {
            let f = UIGraphicsPDFRendererFormat()
            f.documentInfo = [kCGPDFContextTitle as String: "Daybound report \(year)", kCGPDFContextCreator as String: "Daybound"]
            return f
        }())

        return renderer.pdfData { ctx in
            var y: CGFloat = margin

            func newPage() { ctx.beginPage(); y = margin }
            func ensure(_ height: CGFloat) { if y + height > page.height - margin { newPage() } }

            @discardableResult
            func draw(_ text: String, _ f: UIFont, _ color: UIColor, x: CGFloat = margin, w: CGFloat = width, gap: CGFloat = 4) -> CGFloat {
                let style = NSMutableParagraphStyle(); style.lineBreakMode = .byWordWrapping
                let attrs: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: color, .paragraphStyle: style]
                let box = (text as NSString).boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                                                          options: .usesLineFragmentOrigin, attributes: attrs, context: nil)
                let h = ceil(box.height)
                ensure(h)
                (text as NSString).draw(with: CGRect(x: x, y: y, width: w, height: h), options: .usesLineFragmentOrigin, attributes: attrs, context: nil)
                y += h + gap
                return h
            }

            func rule() {
                ensure(8)
                let path = UIBezierPath(); path.move(to: CGPoint(x: margin, y: y)); path.addLine(to: CGPoint(x: margin + width, y: y))
                UIColor(red: 0.86, green: 0.92, blue: 0.99, alpha: 1).setStroke(); path.lineWidth = 1; path.stroke()
                y += 8
            }

            newPage()
            draw("DAYBOUND", font(11, .bold), blue, gap: 2)
            draw("Day-count report \(year)", font(26, .heavy), ink, gap: 2)
            draw("Generated \(generated.display)", font(12), muted, gap: 14)

            draw("Counters", font(15, .bold), ink, gap: 6)
            rule()
            if lines.isEmpty { draw("No counters yet.", font(12), muted) }
            for l in lines {
                ensure(60)
                let amount = l.informational ? "\(l.used) days" : "\(l.used) / \(l.limit) days"
                let top = y
                let h = draw(l.name, font(13, .bold), ink, w: width - 150, gap: 0)
                let saved = y; y = top
                draw(amount, font(13, .bold), ink, x: margin + width - 140, w: 140, gap: 0)
                y = max(saved, top + h) + 2
                draw(l.status, font(11), muted, gap: 2)
                draw(l.method, font(10.5), muted, gap: 8)
                rule()
            }

            y += 10
            ensure(60)
            draw("Stays", font(15, .bold), ink, gap: 6)
            rule()
            if stays.isEmpty { draw("No trips logged.", font(12), muted) }
            for s in stays {
                ensure(20)
                let top = y
                draw(s.country, font(12, .semibold), ink, w: 150, gap: 0)
                y = top; draw("\(s.from) → \(s.to)", font(12), ink, x: margin + 160, w: 250, gap: 0)
                y = top; draw("\(s.days) days", font(12, .semibold), ink, x: margin + 420, w: 80, gap: 0)
                y = top + 20
            }

            y += 14
            draw(Report.disclaimer, font(10.5), muted)
        }
    }

    func writePDF() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("daybound-report-\(year).pdf")
        try pdfData().write(to: url, options: .atomic)
        return url
    }
}
