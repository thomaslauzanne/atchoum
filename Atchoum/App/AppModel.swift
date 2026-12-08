import Foundation
import Observation
import WidgetKit

@MainActor
@Observable
final class AppModel {
    var preferences: UserPreferences {
        didSet {
            guard preferences != oldValue else { return }
            preferences.save()
            WidgetCenter.shared.reloadAllTimelines()
            Task { await refresh() }
        }
    }

    private(set) var forecast: PollenForecast?
    /// True when real data was requested but could not be loaded, so simulated data is shown instead.
    private(set) var isShowingFallback = false

    private let mock = MockPollenProvider()
    private let live = OpenMeteoPollenProvider()
    let notifications = NotificationScheduler()
    private let location = LocationService()

    init() {
        var preferences = UserPreferences.load()
        #if DEBUG
        // Launch arguments for screenshots and tests, e.g. `-demoCity marseille -demoSeason lateWinter`.
        // Applied before `self.preferences` is set, so they last for this launch only and are not saved.
        let arguments = UserDefaults.standard
        if let city = arguments.string(forKey: "demoCity") { preferences.cityID = city }
        if let season = arguments.string(forKey: "demoSeason").flatMap(SimulatedSeason.init(rawValue:)) {
            preferences.simulatedSeason = season
        }
        if let source = arguments.string(forKey: "demoSource").flatMap(DataSource.init(rawValue:)) {
            preferences.dataSource = source
        }
        if arguments.object(forKey: "demoOnboarding") != nil {
            preferences.hasCompletedOnboarding = !arguments.bool(forKey: "demoOnboarding")
        }
        if let allergens = arguments.string(forKey: "demoAllergens") {
            preferences.trackedAllergens = Set(allergens.split(separator: ",").compactMap { Allergen(rawValue: String($0)) })
        }
        #endif
        self.preferences = preferences
        // The mock answers instantly: show it on the first frame instead of fading in from grey.
        if preferences.dataSource == .simulated {
            forecast = simulatedForecast(for: preferences)
        }
    }

    func refresh() async {
        let requested = preferences
        let result: PollenForecast
        var failed = false
        switch requested.dataSource {
        case .simulated:
            result = simulatedForecast(for: requested)
        case .openMeteo:
            do {
                result = try await live.forecast(
                    for: requested.city, tracking: requested.trackedAllergens,
                    season: requested.simulatedSeason, days: 7
                )
            } catch {
                result = simulatedForecast(for: requested)
                failed = true
            }
        }
        // Settings may have changed while the request was in flight: keep only the latest answer.
        guard requested == preferences else { return }
        forecast = result
        isShowingFallback = failed
        await notifications.reschedule(preferences: requested, forecast: result)
    }

    /// Looks up the user's position and switches to it. Returns false if it is denied or unavailable.
    @discardableResult
    func useCurrentLocation() async -> Bool {
        guard let found = try? await location.locate() else { return false }
        var updated = preferences
        updated.currentLocation = found
        updated.cityID = City.currentLocationID
        preferences = updated
        return true
    }

    /// Keeps "My location" up to date when the app opens.
    func refreshLocationIfNeeded() async {
        guard preferences.cityID == City.currentLocationID else { return }
        if !(await useCurrentLocation()), preferences.currentLocation == nil {
            preferences.cityID = City.all[0].id
        }
    }

    private func simulatedForecast(for preferences: UserPreferences) -> PollenForecast {
        mock.makeForecast(for: preferences.city, tracking: preferences.trackedAllergens, season: preferences.simulatedSeason)
    }

    /// Model with data already loaded, for SwiftUI previews.
    static var preview: AppModel {
        let model = AppModel()
        model.preferences.hasCompletedOnboarding = true
        model.preferences.dataSource = .simulated
        model.forecast = model.simulatedForecast(for: model.preferences)
        return model
    }

    /// Pollen on a past or current day, for the journal: measured history when the source has it,
    /// the simulation otherwise.
    func pollen(on date: Date) -> DayForecast {
        let calendar = Calendar.current
        if let forecast, let day = (forecast.history + forecast.days).first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
            return day
        }
        return mock.day(
            date,
            city: preferences.city,
            allergens: preferences.trackedAllergens,
            season: preferences.simulatedSeason
        )
    }
}
