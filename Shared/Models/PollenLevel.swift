import Foundation

/// Risk scale from 0 to 5, modelled on the French RNSA allergy risk index.
enum PollenLevel: Int, CaseIterable, Codable, Comparable, Identifiable, Sendable {
    case none, veryLow, low, moderate, high, veryHigh

    init(_ value: Double) {
        self = PollenLevel(rawValue: min(5, max(0, Int(value.rounded(.down))))) ?? .none
    }

    var id: Int { rawValue }

    static func < (lhs: PollenLevel, rhs: PollenLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: LocalizedStringResource {
        switch self {
        case .none: "Nul"
        case .veryLow: "Très faible"
        case .low: "Faible"
        case .moderate: "Moyen"
        case .high: "Élevé"
        case .veryHigh: "Très élevé"
        }
    }

    var localizedLabel: String { String(localized: label) }

    var summary: LocalizedStringResource {
        switch self {
        case .none: "Aucun pollen allergisant détecté."
        case .veryLow: "Air quasiment sans pollen, profitez-en."
        case .low: "Peu de pollen, la plupart des allergiques sont tranquilles."
        case .moderate: "Les personnes sensibles peuvent ressentir des symptômes."
        case .high: "Symptômes probables, pensez à votre traitement."
        case .veryHigh: "Journée difficile, limitez les sorties prolongées."
        }
    }
}
