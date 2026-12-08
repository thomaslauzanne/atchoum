import Charts
import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// Snapshot of the journal to hand to an allergist, rendered as an A4 PDF.
struct JournalReport: Sendable {
    struct Row: Sendable, Identifiable {
        let date: Date
        let pollen: Double
        let nose, eyes, sneezing, breathing: Int
        let medications: [String]
        let note: String

        var id: Date { date }
        var score: Int { nose + eyes + sneezing + breathing }
    }

    let city: String
    let allergens: [String]
    let source: DataSource
    let generated: Date
    /// Oldest first.
    let rows: [Row]

    var correlation: Double? { JournalStatistics.correlation(rows.map { ($0.pollen, Double($0.score) / 12 * 5) }) }
    var averageScore: Double { rows.isEmpty ? 0 : Double(rows.map(\.score).reduce(0, +)) / Double(rows.count) }
    var treatedDays: Int { rows.filter { !$0.medications.isEmpty }.count }

    @MainActor
    init(entries: [SymptomEntry], model: AppModel, days: Int = 30, now: Date = .now) {
        let start = Calendar.current.date(byAdding: .day, value: -days, to: Calendar.current.startOfDay(for: now)) ?? now
        city = model.preferences.city.name
        allergens = model.preferences.trackedAllergens.sorted { $0.peakDay < $1.peakDay }.map(\.localizedName)
        source = model.preferences.dataSource
        generated = now
        rows = entries
            .filter { $0.date >= start }
            .sorted { $0.date < $1.date }
            .map { entry in
                Row(
                    date: entry.date,
                    pollen: model.pollen(on: entry.date).level,
                    nose: entry.nose, eyes: entry.eyes, sneezing: entry.sneezing, breathing: entry.breathing,
                    medications: entry.medications.sorted { $0.rawValue < $1.rawValue }.map { String(localized: $0.name) },
                    note: entry.note
                )
            }
    }

    // MARK: - PDF

    static let pageSize = CGSize(width: 595, height: 842) // A4 in points
    private static let rowsOnFirstPage = 12
    /// Rows can wrap onto two lines when several treatments are listed: 20 always fit.
    private static let rowsPerPage = 20

    /// Rows split into pages: fewer on the first one, which also holds the summary and chart.
    var pages: [[Row]] {
        guard rows.count > Self.rowsOnFirstPage else { return [rows] }
        var pages = [Array(rows.prefix(Self.rowsOnFirstPage))]
        var rest = rows.dropFirst(Self.rowsOnFirstPage)
        while !rest.isEmpty {
            pages.append(Array(rest.prefix(Self.rowsPerPage)))
            rest = rest.dropFirst(Self.rowsPerPage)
        }
        return pages
    }

    @MainActor
    func writePDF() throws -> URL {
        let name = String(localized: "Atchoum - Journal des symptômes")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).pdf")
        var box = CGRect(origin: .zero, size: Self.pageSize)
        guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { throw CocoaError(.fileWriteUnknown) }

        let pages = pages
        for (index, rows) in pages.enumerated() {
            let page = ReportPage(report: self, rows: rows, pageIndex: index, pageCount: pages.count)
                .frame(width: Self.pageSize.width, height: Self.pageSize.height)
                .environment(\.colorScheme, .light)
            let renderer = ImageRenderer(content: page)
            renderer.proposedSize = ProposedViewSize(Self.pageSize)
            renderer.render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return url
    }
}

extension JournalReport: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { report in
            SentTransferredFile(try await report.writePDF())
        }
    }
}

// MARK: - Page layout

private let accent = Color(hex: 0xE0662B)

private struct ReportPage: View {
    let report: JournalReport
    let rows: [JournalReport.Row]
    let pageIndex: Int
    let pageCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if pageIndex == 0 {
                header
                summary
                chart
            }
            table
            Spacer(minLength: 0)
            footer
        }
        .padding(40)
        .background(.white)
        .foregroundStyle(.black)
    }

    private var period: String {
        guard let first = report.rows.first?.date, let last = report.rows.last?.date else { return "" }
        return (first..<last.addingTimeInterval(1)).formatted(.interval.day().month(.wide).year())
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Journal des symptômes")
                    .font(.system(size: 24, weight: .bold))
                Text("\(report.city) · \(period)")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text("Allergies suivies : \(report.allergens.formatted(.list(type: .and)))")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label("Atchoum", systemImage: "allergens")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(accent)
        }
    }

    private var summary: some View {
        HStack(spacing: 10) {
            StatBox(value: "\(report.rows.count)", label: "Jours notés")
            StatBox(value: report.averageScore.formatted(.number.precision(.fractionLength(1))) + "/12", label: "Score moyen")
            StatBox(value: "\(report.treatedDays)", label: "Jours avec traitement")
            StatBox(
                value: report.correlation.map { $0.formatted(.number.precision(.fractionLength(2))) } ?? "–",
                label: "Lien avec le pollen"
            )
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var chart: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Symptômes (barres) et niveau de pollen (courbe), sur 5")
                .font(.system(size: 11, weight: .semibold))
            Chart {
                ForEach(report.rows) { row in
                    BarMark(x: .value("Jour", row.date, unit: .day), y: .value("Symptômes", Double(row.score) / 12 * 5))
                        .foregroundStyle(Color.gray.opacity(0.45))
                }
                ForEach(report.rows) { row in
                    LineMark(x: .value("Jour", row.date, unit: .day), y: .value("Pollen", row.pollen))
                        .foregroundStyle(accent)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                        .interpolationMethod(.catmullRom)
                }
            }
            .chartYScale(domain: 0...5)
            .chartXAxis { AxisMarks(values: .stride(by: .day, count: 5)) { AxisValueLabel(format: .dateTime.day().month(.abbreviated)) } }
            .frame(height: 140)
        }
    }

    private var table: some View {
        VStack(spacing: 0) {
            ReportRowView(cells: [
                String(localized: "Date"), String(localized: "Pollen"), String(localized: "Nez"), String(localized: "Yeux"),
                String(localized: "Étern."), String(localized: "Resp."), String(localized: "Traitement"), String(localized: "Note"),
            ], isHeader: true)
            ForEach(rows) { row in
                ReportRowView(cells: [
                    row.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                    "\(PollenLevel(row.pollen).rawValue)/5",
                    "\(row.nose)", "\(row.eyes)", "\(row.sneezing)", "\(row.breathing)",
                    row.medications.joined(separator: ", "),
                    row.note,
                ], isHeader: false)
            }
        }
    }

    private var footer: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Symptômes notés de 0 (aucun) à 3 (fort). \(sourceNote)")
                Text("Généré le \(report.generated.formatted(date: .long, time: .shortened)). Ce document ne remplace pas un avis médical.")
            }
            Spacer()
            Text("\(pageIndex + 1)/\(pageCount)")
        }
        .font(.system(size: 9))
        .foregroundStyle(.secondary)
    }

    private var sourceNote: String {
        switch report.source {
        case .simulated: String(localized: "Niveaux de pollen simulés (démonstration).")
        case .openMeteo: String(localized: "Pollen : Copernicus (CAMS) via Open-Meteo.com.")
        }
    }
}

private struct StatBox: View {
    let value: String
    let label: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 20, weight: .semibold, design: .rounded))
            Text(label).font(.system(size: 10)).foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(white: 0.95), in: .rect(cornerRadius: 8))
    }
}

private struct ReportRowView: View {
    let cells: [String]
    let isHeader: Bool

    /// Relative column widths: date, pollen, four symptoms, treatment, note.
    private let widths: [CGFloat] = [78, 40, 30, 30, 34, 34, 120, 149]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { index, cell in
                Text(cell)
                    .lineLimit(2)
                    .frame(width: widths[index], alignment: index == 0 || index >= 6 ? .leading : .center)
            }
        }
        .font(.system(size: 9, weight: isHeader ? .semibold : .regular))
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Color(white: isHeader ? 0.6 : 0.88)).frame(height: 0.5) }
    }
}
