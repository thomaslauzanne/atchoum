import Charts
import SwiftUI

struct AllergenDetailView: View {
    var allergen: Allergen
    var forecast: PollenForecast
    @Environment(\.dismiss) private var dismiss

    private var points: [(date: Date, reading: AllergenReading)] {
        forecast.days.compactMap { day in day.reading(for: allergen).map { (day.date, $0) } }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let today = forecast.today.reading(for: allergen) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(today.category.rawValue)")
                                .font(.system(size: 64, weight: .thin, design: .rounded))
                            VStack(alignment: .leading) {
                                Text(today.category.label).font(.title3.weight(.semibold))
                                Text("\(Int(today.concentration)) grains/m³ aujourd'hui")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(today.category.summary)
                            .font(.callout)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Prochains jours")
                            .font(.headline)
                        Chart(points, id: \.date) { point in
                            BarMark(
                                x: .value("Jour", point.date, unit: .day),
                                y: .value("Niveau", point.reading.level)
                            )
                            .foregroundStyle(point.reading.category.color.gradient)
                            .clipShape(.capsule)
                        }
                        .chartYScale(domain: 0...5)
                        .chartYAxis {
                            AxisMarks(values: [0, 1, 2, 3, 4, 5]) { AxisGridLine(); AxisValueLabel() }
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .day)) {
                                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                            }
                        }
                        .frame(height: 180)
                    }
                    .padding(16)
                    .glassCard()

                    VStack(alignment: .leading, spacing: 12) {
                        LabeledContent("Saison", value: String(localized: allergen.season))
                        Divider()
                        LabeledContent("Ville", value: forecast.city.name)
                    }
                    .padding(16)
                    .glassCard()
                }
                .padding(20)
            }
            .scrollContentBackground(.hidden)
            .navigationTitle(Text(allergen.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Image(systemName: allergen.symbol)
                        .foregroundStyle(forecast.today.reading(for: allergen)?.category.color ?? .white)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .presentationDetents([.medium, .large])
        .presentationBackground {
            LevelBackground(level: forecast.today.reading(for: allergen)?.category ?? .none)
        }
    }
}

#Preview {
    Color.black.sheet(isPresented: .constant(true)) {
        AllergenDetailView(
            allergen: .birch,
            forecast: MockPollenProvider().makeForecast(for: City.all[0], tracking: [.birch], season: .spring)
        )
    }
}
