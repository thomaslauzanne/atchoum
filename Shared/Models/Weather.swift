import Foundation

/// Simulated weather, which drives how much pollen is in the air.
enum Weather: String, CaseIterable, Codable, Sendable {
    case sunny, partlyCloudy, cloudy, rainy, windy

    var symbol: String {
        switch self {
        case .sunny: "sun.max.fill"
        case .partlyCloudy: "cloud.sun.fill"
        case .cloudy: "cloud.fill"
        case .rainy: "cloud.rain.fill"
        case .windy: "wind"
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .sunny: "Ensoleillé"
        case .partlyCloudy: "Éclaircies"
        case .cloudy: "Nuageux"
        case .rainy: "Pluie"
        case .windy: "Venteux"
        }
    }

    /// Rain washes pollen out of the air, sun and wind spread it.
    var pollenFactor: Double {
        switch self {
        case .sunny: 1.15
        case .partlyCloudy: 1
        case .cloudy: 0.8
        case .rainy: 0.3
        case .windy: 1.35
        }
    }
}
