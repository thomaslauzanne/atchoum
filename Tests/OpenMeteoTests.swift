import Foundation
import Testing

/// Parses real Open-Meteo responses for Paris, 10–12 April 2026, saved in `Fixtures/`.
@Suite("Open-Meteo parsing")
struct OpenMeteoTests {
    private final class BundleToken {}

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle(for: BundleToken.self).url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func forecast(now: Date, tracking: Set<Allergen> = [.birch, .grass]) throws -> PollenForecast {
        try OpenMeteoPollenProvider.makeForecast(
            airQuality: fixture("paris-april-air"),
            weather: fixture("paris-april-weather"),
            city: City.with(id: "paris"), tracking: tracking, days: 7, now: now
        )
    }

    private func parisNoon(day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar.date(from: DateComponents(year: 2026, month: 4, day: day, hour: 12))!
    }

    @Test("Builds one day per date with daily means and 24 hourly levels")
    func days() throws {
        let result = try forecast(now: parisNoon(day: 10))
        #expect(result.days.count == 3)
        #expect(result.history.isEmpty)
        let birch = try #require(result.today.reading(for: .birch))
        #expect(abs(birch.concentration - 20.3) < 0.1)
        #expect(birch.category == .low)
        #expect(result.today.hourly.count == 24)
        #expect(result.today.dominant?.allergen == .birch)
    }

    @Test("Past days go to history, used by the journal")
    func history() throws {
        let result = try forecast(now: parisNoon(day: 11))
        #expect(result.history.count == 1)
        #expect(result.days.count == 2)
        #expect(result.history[0].level > result.today.level)
    }

    @Test("WMO codes map to the app's weather")
    func weather() throws {
        let result = try forecast(now: parisNoon(day: 10))
        #expect(result.days.map(\.weather) == [.cloudy, .rainy, .rainy])
        #expect(OpenMeteoPollenProvider.weather(code: 0, wind: 10) == .sunny)
        #expect(OpenMeteoPollenProvider.weather(code: 2, wind: 50) == .windy)
        #expect(OpenMeteoPollenProvider.weather(code: 81, wind: 50) == .rainy)
    }

    @Test("Cypress is not covered, so tracking only cypress gives empty readings")
    func unsupported() throws {
        let result = try forecast(now: parisNoon(day: 10), tracking: [.cypress])
        #expect(result.today.readings.isEmpty)
        #expect(result.today.level == 0)
    }

    @Test("A forecast entirely in the past is an error")
    func noUpcomingDays() {
        #expect(throws: OpenMeteoPollenProvider.ProviderError.self) {
            try forecast(now: parisNoon(day: 20))
        }
    }
}
