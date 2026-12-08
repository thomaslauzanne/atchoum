import Foundation

/// Pollens tracked by the app, with the seasonal profile used by the mock provider.
enum Allergen: String, CaseIterable, Codable, Identifiable, Sendable {
    case alder, cypress, birch, olive, grass, mugwort, ragweed

    enum Family: Sendable { case tree, grass, weed }

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .alder: "Aulne"
        case .cypress: "Cyprès"
        case .birch: "Bouleau"
        case .olive: "Olivier"
        case .grass: "Graminées"
        case .mugwort: "Armoise"
        case .ragweed: "Ambroisie"
        }
    }

    var localizedName: String { String(localized: name) }

    var symbol: String {
        switch self {
        case .alder: "tree"
        case .cypress: "tree.circle.fill"
        case .birch: "tree.fill"
        case .olive: "leaf.fill"
        case .grass: "laurel.leading"
        case .mugwort: "leaf"
        case .ragweed: "camera.macro"
        }
    }

    var family: Family {
        switch self {
        case .alder, .cypress, .birch, .olive: .tree
        case .grass: .grass
        case .mugwort, .ragweed: .weed
        }
    }

    var season: LocalizedStringResource {
        switch self {
        case .alder: "Janvier – mars"
        case .cypress: "Février – avril"
        case .birch: "Mars – mai"
        case .olive: "Mai – juin"
        case .grass: "Mai – juillet"
        case .mugwort: "Juillet – septembre"
        case .ragweed: "Août – octobre"
        }
    }

    /// Day of year when the season peaks.
    var peakDay: Double {
        switch self {
        case .alder: 45
        case .cypress: 65
        case .birch: 100
        case .olive: 140
        case .grass: 160
        case .mugwort: 220
        case .ragweed: 245
        }
    }

    /// Season width (standard deviation, in days).
    var seasonSpread: Double {
        switch self {
        case .alder: 18
        case .cypress: 20
        case .birch: 15
        case .olive: 12
        case .grass: 26
        case .mugwort: 14
        case .ragweed: 14
        }
    }

    /// Peak concentration in grains/m³ for a fully exposed region.
    var peakConcentration: Double {
        switch self {
        case .alder: 140
        case .cypress: 300
        case .birch: 190
        case .olive: 220
        case .grass: 120
        case .mugwort: 40
        case .ragweed: 90
        }
    }

    /// Concentrations (grains/m³) at which levels 1 to 5 start.
    var thresholds: [Double] {
        switch family {
        case .tree: [1, 10, 30, 80, 200]
        case .grass: [1, 5, 15, 40, 80]
        case .weed: [1, 3, 10, 25, 50]
        }
    }

    /// Continuous level between 0 and 5 for a concentration.
    func level(for concentration: Double) -> Double {
        let t = thresholds
        guard concentration >= t[0] else { return max(0, concentration / t[0]) }
        for i in 1..<t.count where concentration < t[i] {
            return Double(i) + (concentration - t[i - 1]) / (t[i] - t[i - 1])
        }
        return 5
    }
}
