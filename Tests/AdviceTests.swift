import Foundation
import Testing

@Suite("Advice")
struct AdviceTests {
    private func day(level: Double, weather: Weather) -> DayForecast {
        DayForecast(
            date: .now, weather: weather, highTemperature: 15,
            readings: [AllergenReading(allergen: .birch, concentration: 0, level: level)],
            hourly: []
        )
    }

    @Test("Never more than three tips, and never the same one twice", arguments: Weather.allCases, [0.0, 2.5, 4.5])
    func shape(weather: Weather, level: Double) {
        let tips = Advice.tips(for: day(level: level, weather: weather))
        #expect((1...3).contains(tips.count))
        #expect(Set(tips.map(\.id)).count == tips.count)
    }

    @Test("A rainy day never suggests outdoor activities")
    func rain() {
        let symbols = Advice.tips(for: day(level: 0, weather: .rainy)).map(\.symbol)
        #expect(symbols.first == "cloud.rain.fill")
        #expect(!symbols.contains("figure.run"))
        #expect(!symbols.contains("tshirt.fill"))
    }

    @Test("High levels recommend treatment")
    func high() {
        let symbols = Advice.tips(for: day(level: 4.5, weather: .sunny)).map(\.symbol)
        #expect(symbols.contains("pills.fill"))
    }
}
