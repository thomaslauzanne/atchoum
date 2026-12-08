import Charts
import SwiftUI

/// Overlays symptoms on the pollen level for the last two weeks and sums up how they relate.
struct InsightCard: View {
    @Environment(AppModel.self) private var model
    var entries: [SymptomEntry]

    private struct Point: Identifiable {
        let date: Date
        let pollen: Double
        let symptoms: Double?
        var id: Date { date }
    }

    private var points: [Point] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<14).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let entry = entries.first { calendar.isDate($0.date, inSameDayAs: date) }
            return Point(date: date, pollen: model.pollen(on: date).level, symptoms: entry?.level)
        }
    }

    var body: some View {
        let points = points
        GlassCard(title: "Symptômes et pollen", symbol: "chart.xyaxis.line") {
            Text(insight(points))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            Chart {
                ForEach(points) { point in
                    if let symptoms = point.symptoms {
                        BarMark(
                            x: .value("Jour", point.date, unit: .day),
                            y: .value("Niveau", symptoms),
                            width: .fixed(8)
                        )
                        .foregroundStyle(by: .value("Série", String(localized: "Symptômes")))
                        .clipShape(.capsule)
                    }
                }
                ForEach(points) { point in
                    AreaMark(x: .value("Jour", point.date, unit: .day), y: .value("Niveau", point.pollen))
                        .foregroundStyle(
                            LinearGradient(colors: [PollenLevel.high.color.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom)
                        )
                        .interpolationMethod(.catmullRom)
                    LineMark(x: .value("Jour", point.date, unit: .day), y: .value("Niveau", point.pollen))
                        .foregroundStyle(by: .value("Série", String(localized: "Pollen")))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                }
            }
            .chartForegroundStyleScale([
                String(localized: "Symptômes"): Color.white.opacity(0.85),
                String(localized: "Pollen"): PollenLevel.high.color,
            ])
            .chartYScale(domain: 0...5)
            .chartYAxis {
                AxisMarks(values: [0, 2.5, 5]) { AxisGridLine().foregroundStyle(.white.opacity(0.15)) }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) {
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .chartLegend(position: .bottom, alignment: .leading)
            .frame(height: 190)
        }
    }

    private func insight(_ points: [Point]) -> String {
        let pairs = points.compactMap { point in point.symptoms.map { (point.pollen, $0) } }
        guard let r = JournalStatistics.correlation(pairs) else {
            return String(localized: "Notez vos symptômes quelques jours pour voir apparaître le lien avec le pollen.")
        }
        let formatted = r.formatted(.number.precision(.fractionLength(2)))
        switch JournalStatistics.strength(of: r) {
        case .strong:
            return String(localized: "Vos symptômes suivent de près le niveau de pollen (corrélation \(formatted)).")
        case .moderate:
            return String(localized: "Vos symptômes semblent liés au pollen (corrélation \(formatted)).")
        case .weak:
            return String(localized: "Pas de lien net entre vos symptômes et le pollen pour l'instant (corrélation \(formatted)).")
        }
    }
}
