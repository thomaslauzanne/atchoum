import Foundation

/// Source of pollen forecasts. The mock lives behind this protocol so a real API
/// (Open-Meteo, Google Pollen…) can be plugged in later without touching the UI.
protocol PollenProvider: Sendable {
    func forecast(
        for city: City,
        tracking allergens: Set<Allergen>,
        season: SimulatedSeason,
        days: Int
    ) async throws -> PollenForecast
}

/// Deterministic, seasonal fake data: the same city and day always give the same result.
struct MockPollenProvider: PollenProvider {
    func forecast(
        for city: City,
        tracking allergens: Set<Allergen>,
        season: SimulatedSeason,
        days: Int = 7
    ) async throws -> PollenForecast {
        makeForecast(for: city, tracking: allergens, season: season, days: days)
    }

    func makeForecast(
        for city: City,
        tracking allergens: Set<Allergen>,
        season: SimulatedSeason,
        from now: Date = .now,
        days: Int = 7
    ) -> PollenForecast {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let tracked = allergens.isEmpty ? Set(Allergen.allCases) : allergens
        let forecasts = (0..<days).compactMap { offset -> DayForecast? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return day(date, today: today, city: city, allergens: tracked, season: season)
        }
        return PollenForecast(city: city, days: forecasts)
    }

    /// Forecast for a single day, used by the journal to match symptoms with pollen.
    func day(
        _ date: Date,
        today: Date = Calendar.current.startOfDay(for: .now),
        city: City,
        allergens: Set<Allergen>,
        season: SimulatedSeason
    ) -> DayForecast {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let dayOfYear = season.simulatedDayOfYear(for: start, today: today)
        var rng = SeededGenerator(seed: "\(city.id)-\(dayOfYear)")

        let weather = Self.weather(using: &rng)
        let seasonalTemperature = 13.5 + 9 * sin(2 * .pi * (Double(dayOfYear) - 110) / 365)
        let weatherTemperature: Double = switch weather {
        case .sunny: 2
        case .rainy: -3
        case .cloudy: -1
        default: 0
        }
        let temperature = seasonalTemperature + city.warmth + weatherTemperature + rng.next(in: -2...2)

        let daily = allergens.map { allergen -> AllergenReading in
            var allergenRNG = SeededGenerator(seed: "\(city.id)-\(dayOfYear)-\(allergen.rawValue)")
            let distance = Double(dayOfYear) - allergen.peakDay
            let seasonal = exp(-(distance * distance) / (2 * allergen.seasonSpread * allergen.seasonSpread))
            let noise = allergenRNG.next(in: 0.7...1.3)
            let concentration = allergen.peakConcentration * seasonal * city.exposure(to: allergen)
                * weather.pollenFactor * noise
            return AllergenReading(
                allergen: allergen,
                concentration: concentration,
                level: allergen.level(for: concentration)
            )
        }
        .sorted { $0.level == $1.level ? $0.concentration > $1.concentration : $0.level > $1.level }

        // Pollen rises through the morning and peaks early afternoon; showers knock it down.
        let rainStart = Int(rng.next(in: 8...16))
        let hourly = (0..<24).compactMap { hour -> HourlyReading? in
            guard let hourDate = calendar.date(byAdding: .hour, value: hour, to: start) else { return nil }
            let h = Double(hour)
            var factor = 0.08 + 1.2 * exp(-((h - 14) * (h - 14)) / 24)
            if weather == .rainy, (rainStart..<(rainStart + 5)).contains(hour) { factor *= 0.4 }
            let level = daily.map { $0.allergen.level(for: $0.concentration * factor) }.max() ?? 0
            return HourlyReading(date: hourDate, level: level)
        }

        return DayForecast(
            date: start,
            weather: weather,
            highTemperature: Int(temperature.rounded()),
            readings: daily,
            hourly: hourly
        )
    }

    private static func weather(using rng: inout SeededGenerator) -> Weather {
        switch rng.next(in: 0...1) {
        case ..<0.16: .rainy
        case ..<0.36: .cloudy
        case ..<0.62: .partlyCloudy
        case ..<0.88: .sunny
        default: .windy
        }
    }
}

/// SplitMix64 seeded with a stable FNV-1a hash (Swift's `Hasher` changes on every launch).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: String) {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in seed.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        state = hash
    }

    mutating func next() -> UInt64 {
        state &+= 0x9e37_79b9_7f4a_7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9
        z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb
        return z ^ (z >> 31)
    }

    mutating func next(in range: ClosedRange<Double>) -> Double {
        Double.random(in: range, using: &self)
    }
}
