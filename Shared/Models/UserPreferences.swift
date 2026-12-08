import Foundation

/// Mock data can be shifted to a pollen season so the app is never empty for a demo.
enum SimulatedSeason: String, CaseIterable, Codable, Identifiable, Sendable {
    case realDate, lateWinter, spring, earlySummer, lateSummer

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .realDate: "Date réelle"
        case .lateWinter: "Fin d'hiver (cyprès)"
        case .spring: "Printemps (bouleau)"
        case .earlySummer: "Début d'été (graminées)"
        case .lateSummer: "Fin d'été (ambroisie)"
        }
    }

    /// Day of year that "today" is mapped to.
    var anchorDay: Int? {
        switch self {
        case .realDate: nil
        case .lateWinter: 62
        case .spring: 90
        case .earlySummer: 158
        case .lateSummer: 240
        }
    }

    /// The day of year the mock provider should use for a real date.
    func simulatedDayOfYear(for date: Date, today: Date = .now) -> Int {
        let calendar = Calendar.current
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        guard let anchorDay else { return day }
        let offset = calendar.dateComponents(
            [.day], from: calendar.startOfDay(for: today), to: calendar.startOfDay(for: date)
        ).day ?? 0
        return (anchorDay + offset - 1 + 365) % 365 + 1
    }
}

enum DataSource: String, CaseIterable, Codable, Identifiable, Sendable {
    case simulated, openMeteo

    var id: String { rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .simulated: "Données simulées"
        case .openMeteo: "Open-Meteo (réelles)"
        }
    }
}

struct UserPreferences: Codable, Equatable, Sendable {
    var trackedAllergens: Set<Allergen> = [.birch, .grass]
    var cityID = "paris"
    var alertThreshold: PollenLevel = .moderate
    var notificationsEnabled = true
    var notificationHour = 7
    var notificationMinute = 30
    var hasCompletedOnboarding = false
    var simulatedSeason: SimulatedSeason = .spring
    var dataSource: DataSource = .simulated
    var currentLocation: SavedLocation?

    var city: City {
        if cityID == City.currentLocationID, let currentLocation { return currentLocation.city }
        return City.with(id: cityID)
    }

    init() {}

    /// Missing keys fall back to defaults, so adding a setting never wipes the saved ones.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = UserPreferences()
        trackedAllergens = try container.decodeIfPresent(Set<Allergen>.self, forKey: .trackedAllergens) ?? defaults.trackedAllergens
        cityID = try container.decodeIfPresent(String.self, forKey: .cityID) ?? defaults.cityID
        alertThreshold = try container.decodeIfPresent(PollenLevel.self, forKey: .alertThreshold) ?? defaults.alertThreshold
        notificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? defaults.notificationsEnabled
        notificationHour = try container.decodeIfPresent(Int.self, forKey: .notificationHour) ?? defaults.notificationHour
        notificationMinute = try container.decodeIfPresent(Int.self, forKey: .notificationMinute) ?? defaults.notificationMinute
        hasCompletedOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? defaults.hasCompletedOnboarding
        simulatedSeason = try container.decodeIfPresent(SimulatedSeason.self, forKey: .simulatedSeason) ?? defaults.simulatedSeason
        dataSource = try container.decodeIfPresent(DataSource.self, forKey: .dataSource) ?? defaults.dataSource
        currentLocation = try container.decodeIfPresent(SavedLocation.self, forKey: .currentLocation)
    }

    static let appGroup = "group.com.thomas.atchoum"
    private static let key = "preferences"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static func load() -> UserPreferences {
        guard let data = defaults.data(forKey: key),
              let preferences = try? JSONDecoder().decode(UserPreferences.self, from: data) else {
            return UserPreferences()
        }
        return preferences
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        Self.defaults.set(data, forKey: Self.key)
    }
}
