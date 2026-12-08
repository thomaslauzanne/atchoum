import Foundation

/// Real forecasts from Open-Meteo: pollen from the Copernicus (CAMS) European model, weather from
/// the Open-Meteo forecast API. Free, no API key, Europe only, about 4 days ahead, no cypress.
struct OpenMeteoPollenProvider: PollenProvider {
    /// Allergens the CAMS model covers.
    static let supportedAllergens: Set<Allergen> = [.alder, .birch, .grass, .mugwort, .olive, .ragweed]

    enum ProviderError: Error { case noData }

    var session: URLSession = .shared
    /// Past days fetched alongside the forecast, so the journal can compare symptoms with real pollen.
    var historyDays = 14

    func forecast(
        for city: City,
        tracking allergens: Set<Allergen>,
        season: SimulatedSeason,
        days: Int
    ) async throws -> PollenForecast {
        async let airQuality = data(from: "https://air-quality-api.open-meteo.com/v1/air-quality", city: city, extra: [
            URLQueryItem(name: "hourly", value: "alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen"),
            URLQueryItem(name: "forecast_days", value: "5"),
        ])
        async let weather = data(from: "https://api.open-meteo.com/v1/forecast", city: city, extra: [
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,wind_speed_10m_max"),
            URLQueryItem(name: "forecast_days", value: "7"),
        ])
        return try Self.makeForecast(
            airQuality: try await airQuality, weather: try await weather,
            city: city, tracking: allergens, days: days
        )
    }

    private func data(from endpoint: String, city: City, extra: [URLQueryItem]) async throws -> Data {
        var components = URLComponents(string: endpoint)!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "past_days", value: String(historyDays)),
        ] + extra
        let (data, response) = try await session.data(from: components.url!)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    // MARK: - Parsing

    private struct AirQualityResponse: Decodable {
        struct Hourly: Decodable {
            let time: [String]
            let alderPollen, birchPollen, grassPollen, mugwortPollen, olivePollen, ragweedPollen: [Double?]

            enum CodingKeys: String, CodingKey {
                case time
                case alderPollen = "alder_pollen"
                case birchPollen = "birch_pollen"
                case grassPollen = "grass_pollen"
                case mugwortPollen = "mugwort_pollen"
                case olivePollen = "olive_pollen"
                case ragweedPollen = "ragweed_pollen"
            }
        }
        let timezone: String
        let hourly: Hourly

        func series(for allergen: Allergen) -> [Double?] {
            switch allergen {
            case .alder: hourly.alderPollen
            case .birch: hourly.birchPollen
            case .grass: hourly.grassPollen
            case .mugwort: hourly.mugwortPollen
            case .olive: hourly.olivePollen
            case .ragweed: hourly.ragweedPollen
            case .cypress: []
            }
        }

        func value(_ allergen: Allergen, at hour: Int) -> Double? {
            series(for: allergen)[safe: hour] ?? nil
        }
    }

    private struct WeatherResponse: Decodable {
        struct Daily: Decodable {
            let time: [String]
            let weatherCode: [Int?]
            let temperature2mMax: [Double?]
            let windSpeed10mMax: [Double?]

            // Explicit keys: `.convertFromSnakeCase` would turn "temperature_2m_max" into "temperature2MMax".
            enum CodingKeys: String, CodingKey {
                case time
                case weatherCode = "weather_code"
                case temperature2mMax = "temperature_2m_max"
                case windSpeed10mMax = "wind_speed_10m_max"
            }
        }
        let daily: Daily
    }

    /// Builds a forecast from raw API responses. Separate from the network so it can be tested.
    static func makeForecast(
        airQuality: Data,
        weather: Data,
        city: City,
        tracking allergens: Set<Allergen>,
        days: Int,
        now: Date = .now
    ) throws -> PollenForecast {
        let decoder = JSONDecoder()
        let air = try decoder.decode(AirQualityResponse.self, from: airQuality)
        let sky = try decoder.decode(WeatherResponse.self, from: weather).daily

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: air.timezone) ?? .current
        // Times come in the city's local time without an offset, e.g. "2026-04-12T14:00".
        let hourFormat = DateFormatter()
        hourFormat.locale = Locale(identifier: "en_US_POSIX")
        hourFormat.timeZone = calendar.timeZone
        hourFormat.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let tracked = (allergens.isEmpty ? Set(Allergen.allCases) : allergens).intersection(supportedAllergens)
        let hoursByDay = Dictionary(grouping: air.hourly.time.indices) { String(air.hourly.time[$0].prefix(10)) }

        var all: [DayForecast] = []
        for (index, dayString) in sky.time.enumerated() {
            guard let hours = hoursByDay[dayString],
                  let firstHour = hours.first,
                  let date = hourFormat.date(from: air.hourly.time[firstHour]) else { continue }

            let readings = Self.dailyReadings(air: air, hours: hours, tracked: tracked)
            guard !readings.isEmpty || tracked.isEmpty else { continue }

            var hourly: [HourlyReading] = []
            for hour in hours {
                guard let hourDate = hourFormat.date(from: air.hourly.time[hour]) else { continue }
                let levels: [Double] = tracked.compactMap { allergen in air.value(allergen, at: hour).map(allergen.level(for:)) }
                hourly.append(HourlyReading(date: hourDate, level: levels.max() ?? 0))
            }

            let code: Int? = sky.weatherCode[safe: index] ?? nil
            let wind: Double? = sky.windSpeed10mMax[safe: index] ?? nil
            let temperature: Double = (sky.temperature2mMax[safe: index] ?? nil) ?? 0
            all.append(DayForecast(
                date: calendar.startOfDay(for: date),
                weather: Self.weather(code: code, wind: wind),
                highTemperature: Int(temperature.rounded()),
                readings: readings,
                hourly: hourly
            ))
        }

        let today = calendar.startOfDay(for: now)
        let upcoming = all.filter { $0.date >= today }.prefix(days)
        guard !upcoming.isEmpty else { throw ProviderError.noData }
        return PollenForecast(city: city, days: Array(upcoming), history: all.filter { $0.date < today })
    }

    /// Daily mean concentration of each tracked allergen, strongest first.
    private static func dailyReadings(air: AirQualityResponse, hours: [Int], tracked: Set<Allergen>) -> [AllergenReading] {
        var readings: [AllergenReading] = []
        for allergen in tracked {
            let values: [Double] = hours.compactMap { air.value(allergen, at: $0) }
            guard !values.isEmpty else { continue }
            let mean = values.reduce(0, +) / Double(values.count)
            readings.append(AllergenReading(allergen: allergen, concentration: mean, level: allergen.level(for: mean)))
        }
        return readings.sorted { $0.level == $1.level ? $0.concentration > $1.concentration : $0.level > $1.level }
    }

    /// Maps a WMO weather code and the max wind speed (km/h) onto the app's weather kinds.
    static func weather(code: Int?, wind: Double?) -> Weather {
        switch code ?? 0 {
        case 51...67, 80...82, 95...99: return .rainy
        case _ where (wind ?? 0) >= 35: return .windy
        case 0, 1: return .sunny
        case 2: return .partlyCloudy
        default: return .cloudy
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
