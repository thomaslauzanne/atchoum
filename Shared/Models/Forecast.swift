import Foundation

struct AllergenReading: Identifiable, Hashable, Sendable {
    let allergen: Allergen
    /// Grains per m³.
    let concentration: Double
    /// Continuous level between 0 and 5.
    let level: Double

    var id: Allergen { allergen }
    var category: PollenLevel { PollenLevel(level) }
}

struct HourlyReading: Identifiable, Hashable, Sendable {
    let date: Date
    let level: Double

    var id: Date { date }
    var category: PollenLevel { PollenLevel(level) }
}

struct DayForecast: Identifiable, Sendable {
    /// Start of the (real) day this forecast covers.
    let date: Date
    let weather: Weather
    let highTemperature: Int
    /// Tracked allergens, strongest first.
    let readings: [AllergenReading]
    let hourly: [HourlyReading]

    var id: Date { date }
    var level: Double { readings.first?.level ?? 0 }
    var category: PollenLevel { PollenLevel(level) }
    var dominant: AllergenReading? { readings.first }

    /// Lowest and highest hourly levels, shown like the Weather app's temperature range.
    var range: ClosedRange<Double> {
        let levels = hourly.map(\.level)
        guard let low = levels.min(), let high = levels.max() else { return level...level }
        return low...high
    }

    func reading(for allergen: Allergen) -> AllergenReading? {
        readings.first { $0.allergen == allergen }
    }
}

struct PollenForecast: Sendable {
    let city: City
    /// Today first, then the following days.
    let days: [DayForecast]
    /// Measured past days, when the source provides them (used by the journal).
    var history: [DayForecast] = []

    var today: DayForecast { days[0] }

    /// The next `count` hours starting with the current one.
    func upcomingHours(from now: Date = .now, count: Int = 12) -> [HourlyReading] {
        let start = Calendar.current.dateInterval(of: .hour, for: now)?.start ?? now
        return days.lazy.flatMap(\.hourly).filter { $0.date >= start }.prefix(count).map { $0 }
    }

    /// Whether an allergen will rise, fall or stay stable tomorrow.
    func trend(for allergen: Allergen) -> Trend {
        guard days.count > 1,
              let today = days[0].reading(for: allergen)?.level,
              let tomorrow = days[1].reading(for: allergen)?.level else { return .stable }
        if tomorrow - today > 0.5 { return .rising }
        if today - tomorrow > 0.5 { return .falling }
        return .stable
    }
}

enum Trend: Sendable {
    case rising, falling, stable

    var symbol: String {
        switch self {
        case .rising: "arrow.up.right"
        case .falling: "arrow.down.right"
        case .stable: "arrow.right"
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .rising: "En hausse demain"
        case .falling: "En baisse demain"
        case .stable: "Stable demain"
        }
    }
}
