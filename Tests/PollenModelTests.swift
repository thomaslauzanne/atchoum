import Foundation
import Testing

@Suite("Pollen model")
struct PollenModelTests {
    private let provider = MockPollenProvider()
    private let paris = City.with(id: "paris")
    private let calendar = Calendar.current

    private func date(month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
    }

    @Test("Concentration thresholds map to the 0–5 scale")
    func levels() {
        #expect(Allergen.birch.level(for: 0) == 0)
        #expect(PollenLevel(Allergen.birch.level(for: 5)) == .veryLow)
        #expect(PollenLevel(Allergen.birch.level(for: 50)) == .moderate)
        #expect(PollenLevel(Allergen.birch.level(for: 150)) == .high)
        #expect(Allergen.birch.level(for: 1_000) == 5)
        // Weeds are allergenic at much lower concentrations than trees.
        #expect(Allergen.ragweed.level(for: 30) > Allergen.birch.level(for: 30))
    }

    @Test("PollenLevel clamps out-of-range values")
    func clamping() {
        #expect(PollenLevel(-3) == .none)
        #expect(PollenLevel(4.99) == .high)
        #expect(PollenLevel(12) == .veryHigh)
    }

    @Test("The same city and day always give the same forecast")
    func deterministic() {
        let day = date(month: 4, day: 10)
        let first = provider.makeForecast(for: paris, tracking: [.birch, .grass], season: .realDate, from: day)
        let second = provider.makeForecast(for: paris, tracking: [.birch, .grass], season: .realDate, from: day)
        #expect(first.days.map(\.level) == second.days.map(\.level))
        #expect(first.days.map(\.weather) == second.days.map(\.weather))
    }

    @Test("Birch peaks in spring and disappears in autumn")
    func seasonality() {
        func averageBirch(month: Int) -> Double {
            let forecast = provider.makeForecast(for: paris, tracking: [.birch], season: .realDate,
                                                 from: date(month: month, day: 1), days: 28)
            return forecast.days.map(\.level).reduce(0, +) / Double(forecast.days.count)
        }
        #expect(averageBirch(month: 4) > 3)
        #expect(averageBirch(month: 10) < 0.5)
    }

    @Test("Cypress is a southern pollen")
    func regions() {
        let start = date(month: 3, day: 1)
        let marseille = provider.makeForecast(for: City.with(id: "marseille"), tracking: [.cypress],
                                              season: .realDate, from: start, days: 14)
        let lille = provider.makeForecast(for: City.with(id: "lille"), tracking: [.cypress],
                                          season: .realDate, from: start, days: 14)
        let total = { (forecast: PollenForecast) in forecast.days.map(\.level).reduce(0, +) }
        #expect(total(marseille) > total(lille) + 10)
    }

    @Test("Rainy days carry less pollen than sunny ones")
    func weather() {
        let days = (0..<120).map {
            provider.day(date(month: 3, day: 1).addingTimeInterval(Double($0) * 86_400),
                         city: paris, allergens: [.birch, .grass], season: .realDate)
        }
        let rainy = days.filter { $0.weather == .rainy && $0.level > 0.5 }
        let sunny = days.filter { $0.weather == .sunny && $0.level > 0.5 }
        #expect(!rainy.isEmpty && !sunny.isEmpty)
        let mean = { (days: [DayForecast]) in days.map(\.level).reduce(0, +) / Double(days.count) }
        #expect(mean(rainy) < mean(sunny))
    }

    @Test("Hourly levels are lowest at night and peak in the afternoon")
    func hourly() {
        let day = provider.day(date(month: 4, day: 12), city: paris, allergens: [.birch], season: .realDate)
        #expect(day.hourly.count == 24)
        let peakHour = calendar.component(.hour, from: day.hourly.max { $0.level < $1.level }!.date)
        #expect((11...17).contains(peakHour))
        #expect(day.range.lowerBound < day.range.upperBound)
    }

    @Test("Simulated seasons shift today onto their anchor day and wrap around the year")
    func simulatedSeason() {
        let today = date(month: 10, day: 22)
        #expect(SimulatedSeason.spring.simulatedDayOfYear(for: today, today: today) == 90)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        #expect(SimulatedSeason.spring.simulatedDayOfYear(for: tomorrow, today: today) == 91)
        let longAgo = calendar.date(byAdding: .day, value: -120, to: today)!
        #expect((1...365).contains(SimulatedSeason.spring.simulatedDayOfYear(for: longAgo, today: today)))
        #expect(SimulatedSeason.realDate.simulatedDayOfYear(for: today, today: today) == 295)
    }

    @Test("A position borrows the pollen profile of the nearest listed city")
    func nearestCity() {
        #expect(City.nearest(latitude: 43.53, longitude: 5.45).id == "marseille") // Aix-en-Provence
        #expect(City.nearest(latitude: 50.36, longitude: 3.52).id == "lille")     // Valenciennes
        let villeurbanne = SavedLocation(latitude: 45.77, longitude: 4.88, name: "Villeurbanne").city
        #expect(villeurbanne.isCurrentLocation)
        #expect(villeurbanne.name == "Villeurbanne")
        #expect(villeurbanne.region == City.with(id: "lyon").region)
    }

    @Test("Settings saved by an older version still load, with defaults for new fields")
    func preferencesMigration() throws {
        let old = #"{"cityID":"nice","trackedAllergens":["olive"],"hasCompletedOnboarding":true}"#
        let preferences = try JSONDecoder().decode(UserPreferences.self, from: Data(old.utf8))
        #expect(preferences.cityID == "nice")
        #expect(preferences.trackedAllergens == [.olive])
        #expect(preferences.hasCompletedOnboarding)
        #expect(preferences.dataSource == .simulated)
        #expect(preferences.currentLocation == nil)
        #expect(preferences.notificationHour == 7)
    }

    @Test("Preferences survive a save and load round trip")
    func preferencesCoding() throws {
        var preferences = UserPreferences()
        preferences.trackedAllergens = [.ragweed, .olive]
        preferences.alertThreshold = .high
        preferences.simulatedSeason = .lateSummer
        let data = try JSONEncoder().encode(preferences)
        #expect(try JSONDecoder().decode(UserPreferences.self, from: data) == preferences)
    }
}
