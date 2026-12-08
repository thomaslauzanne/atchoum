import SwiftUI

// MARK: - Hourly

struct HourlyCard: View {
    var forecast: PollenForecast

    var body: some View {
        let hours = forecast.upcomingHours()
        GlassCard(title: "Prévisions horaires", symbol: "clock.fill") {
            Text(summary(hours))
                .font(.subheadline)

            ScrollView(.horizontal) {
                HStack(spacing: 18) {
                    ForEach(Array(hours.enumerated()), id: \.element.id) { index, hour in
                        HourColumn(hour: hour, isNow: index == 0)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func summary(_ hours: [HourlyReading]) -> String {
        guard let peak = hours.max(by: { $0.level < $1.level }), let now = hours.first else { return "" }
        if peak.id == now.id || peak.level - now.level < 0.5 {
            return String(localized: "Niveau stable dans les prochaines heures.")
        }
        let time = peak.date.formatted(.dateTime.hour())
        return String(localized: "Pic attendu vers \(time), niveau \(peak.category.localizedLabel.lowercased()).")
    }
}

private struct HourColumn: View {
    var hour: HourlyReading
    var isNow: Bool

    var body: some View {
        VStack(spacing: 8) {
            Group {
                if isNow {
                    Text("Maint.")
                } else {
                    Text(hour.date, format: .dateTime.hour())
                }
            }
            .font(.footnote.weight(.semibold))

            ZStack(alignment: .bottom) {
                Capsule().fill(.white.opacity(0.15))
                Capsule()
                    .fill(hour.category.color.gradient)
                    .frame(height: max(6, 54 * hour.level / 5))
            }
            .frame(width: 8, height: 54)

            Text("\(hour.category.rawValue)")
                .font(.callout.weight(.medium))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Allergen tile

struct AllergenTile: View {
    var reading: AllergenReading
    var trend: Trend

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(reading.allergen.name, systemImage: reading.allergen.symbol)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(reading.category.rawValue)")
                    .font(.system(size: 40, weight: .regular, design: .rounded))
                Text(reading.category.label)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            LevelMeter(level: reading.level)

            HStack {
                Text("\(Int(reading.concentration)) grains/m³")
                Spacer(minLength: 4)
                Image(systemName: trend.symbol)
                    .accessibilityLabel(Text(trend.label))
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect(cornerRadius: 22))
        .glassCard()
    }
}

// MARK: - Week

struct WeekCard: View {
    var forecast: PollenForecast

    var body: some View {
        GlassCard(title: "Prévisions sur \(forecast.days.count) jours", symbol: "calendar") {
            VStack(spacing: 0) {
                ForEach(Array(forecast.days.enumerated()), id: \.element.id) { index, day in
                    if index > 0 { Divider() }
                    DayRow(day: day, isToday: index == 0)
                }
            }
        }
    }
}

private struct DayRow: View {
    var day: DayForecast
    var isToday: Bool

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if isToday {
                    Text("Auj.")
                } else {
                    Text(day.date, format: .dateTime.weekday(.abbreviated))
                }
            }
            .font(.headline)
            .frame(width: 52, alignment: .leading)

            VStack(spacing: 0) {
                Image(systemName: day.weather.symbol)
                    .symbolRenderingMode(.multicolor)
                    .font(.title3)
                Text("\(day.highTemperature)°")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 36)

            // Hourly low–high range over the full calm-to-red scale, like temperatures in Weather.
            GeometryReader { proxy in
                let start = proxy.size.width * day.range.lowerBound / 5
                let end = max(start + 8, proxy.size.width * day.range.upperBound / 5)
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.15))
                    PollenLevel.scale
                        .mask(alignment: .leading) {
                            Capsule().frame(width: end - start).offset(x: start)
                        }
                }
            }
            .frame(height: 6)

            Text("\(day.category.rawValue)")
                .font(.headline)
                .monospacedDigit()
                .frame(width: 18, alignment: .trailing)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide)))
        .accessibilityValue(Text("\(day.category.localizedLabel), \(String(localized: day.weather.label))"))
    }
}

// MARK: - Advice

struct AdviceCard: View {
    var day: DayForecast

    var body: some View {
        GlassCard(title: "Conseils du jour", symbol: "lightbulb.fill") {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Advice.tips(for: day)) { tip in
                    Label {
                        Text(tip.text)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: tip.symbol)
                            .foregroundStyle(day.category.color)
                            .frame(width: 28)
                    }
                }
            }
        }
    }
}

#Preview {
    let forecast = MockPollenProvider().makeForecast(for: City.all[0], tracking: [.birch, .grass, .alder], season: .spring)
    ScrollView {
        VStack(spacing: 14) {
            HourlyCard(forecast: forecast)
            AllergenTile(reading: forecast.today.readings[0], trend: .rising)
            WeekCard(forecast: forecast)
            AdviceCard(day: forecast.today)
        }
        .padding()
    }
    .background(LevelBackground(level: forecast.today.category))
    .environment(\.colorScheme, .dark)
}
