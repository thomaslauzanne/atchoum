import SwiftUI
import WidgetKit

@main
struct AtchoumWidgetBundle: WidgetBundle {
    var body: some Widget {
        PollenWidget()
    }
}

struct PollenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PollenWidget", provider: PollenTimelineProvider()) { entry in
            PollenWidgetView(entry: entry)
        }
        .configurationDisplayName("Pollen du jour")
        .description("Le niveau de pollen de votre ville, d'un coup d'œil.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Timeline

struct PollenEntry: TimelineEntry {
    let date: Date
    let forecast: PollenForecast
}

struct PollenTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> PollenEntry {
        Self.entry(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (PollenEntry) -> Void) {
        completion(Self.entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PollenEntry>) -> Void) {
        // Preferences are shared with the app through the App Group.
        let preferences = UserPreferences.load()
        guard preferences.dataSource == .openMeteo else {
            let entries = (0..<6).compactMap { hour in
                Calendar.current.date(byAdding: .hour, value: hour, to: .now).map(Self.entry(at:))
            }
            completion(Timeline(entries: entries, policy: .atEnd))
            return
        }
        Task {
            let refresh = Date.now.addingTimeInterval(3600)
            do {
                let forecast = try await OpenMeteoPollenProvider().forecast(
                    for: preferences.city, tracking: preferences.trackedAllergens,
                    season: preferences.simulatedSeason, days: 4
                )
                completion(Timeline(entries: [PollenEntry(date: .now, forecast: forecast)], policy: .after(refresh)))
            } catch {
                // Offline: show the simulation and try again sooner.
                completion(Timeline(entries: [Self.entry(at: .now)], policy: .after(Date.now.addingTimeInterval(900))))
            }
        }
    }

    static func entry(at date: Date) -> PollenEntry {
        let preferences = UserPreferences.load()
        let forecast = MockPollenProvider().makeForecast(
            for: preferences.city,
            tracking: preferences.trackedAllergens,
            season: preferences.simulatedSeason,
            from: date
        )
        return PollenEntry(date: date, forecast: forecast)
    }
}

// MARK: - Views

struct PollenWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: PollenEntry

    private var today: DayForecast { entry.forecast.today }

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: today.level, in: 0...5) {
                Image(systemName: "allergens")
            } currentValueLabel: {
                Text("\(today.category.rawValue)")
            }
            .gaugeStyle(.accessoryCircular)
            .containerBackground(for: .widget) { AccessoryWidgetBackground() }

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("Pollen \(today.category.localizedLabel.lowercased())", systemImage: "allergens")
                    .font(.headline)
                    .widgetAccentable()
                if let dominant = today.dominant {
                    Text("\(dominant.allergen.localizedName) · \(dominant.category.rawValue)/5")
                        .font(.subheadline)
                }
                LevelMeter(level: today.level, spacing: 2, height: 4)
            }
            .containerBackground(for: .widget) {}

        case .accessoryInline:
            Label("\(today.dominant?.allergen.localizedName ?? "Pollen") · \(today.category.localizedLabel)", systemImage: "allergens")
                .containerBackground(for: .widget) {}

        case .systemMedium:
            HStack(spacing: 16) {
                SummaryView(forecast: entry.forecast)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(today.readings.prefix(3)) { reading in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Label(reading.allergen.name, systemImage: reading.allergen.symbol)
                                Spacer()
                                Text("\(reading.category.rawValue)").monospacedDigit()
                            }
                            .font(.caption.weight(.semibold))
                            LevelMeter(level: reading.level, spacing: 2, height: 4)
                        }
                    }
                    Spacer(minLength: 0)
                    HStack {
                        ForEach(entry.forecast.days.dropFirst().prefix(3)) { day in
                            VStack(spacing: 1) {
                                Text(day.date, format: .dateTime.weekday(.abbreviated))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Text("\(day.category.rawValue)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(day.category.color)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .foregroundStyle(.white)
            .containerBackground(for: .widget) { sky }

        default:
            SummaryView(forecast: entry.forecast)
                .foregroundStyle(.white)
                .containerBackground(for: .widget) { sky }
        }
    }

    private var sky: some View {
        LinearGradient(colors: today.category.skyColors, startPoint: .top, endPoint: .bottom)
    }
}

private struct SummaryView: View {
    var forecast: PollenForecast

    var body: some View {
        let today = forecast.today
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text(forecast.city.name).font(.headline)
                Image(systemName: "location.fill").font(.caption2)
            }
            Text("\(today.category.rawValue)")
                .font(.system(size: 50, weight: .light, design: .rounded))
                .contentTransition(.numericText(value: today.level))
            Spacer(minLength: 0)
            if let dominant = today.dominant {
                Image(systemName: dominant.allergen.symbol)
                    .font(.footnote)
                    .foregroundStyle(today.category.color)
                Text(today.category.label)
                    .font(.subheadline.weight(.semibold))
                Text(dominant.allergen.name)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

#Preview(as: .systemSmall) {
    PollenWidget()
} timeline: {
    PollenTimelineProvider.entry(at: .now)
}

#Preview(as: .systemMedium) {
    PollenWidget()
} timeline: {
    PollenTimelineProvider.entry(at: .now)
}

#Preview(as: .accessoryRectangular) {
    PollenWidget()
} timeline: {
    PollenTimelineProvider.entry(at: .now)
}
