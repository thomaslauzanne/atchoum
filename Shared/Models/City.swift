import Foundation

struct City: Identifiable, Hashable, Sendable {
    enum Region: Sendable { case north, rhone, southwest, south }

    let id: String
    let name: String
    let region: Region
    let latitude: Double
    let longitude: Double

    /// How strongly each pollen is present in the city's region (1 = fully exposed).
    func exposure(to allergen: Allergen) -> Double {
        switch (region, allergen) {
        case (.north, .alder): 1
        case (.north, .cypress): 0.15
        case (.north, .birch): 1
        case (.north, .olive): 0.02
        case (.north, .grass): 1
        case (.north, .mugwort): 1
        case (.north, .ragweed): 0.1
        case (.rhone, .alder): 0.8
        case (.rhone, .cypress): 0.5
        case (.rhone, .birch): 0.7
        case (.rhone, .olive): 0.1
        case (.rhone, .grass): 0.9
        case (.rhone, .mugwort): 0.8
        case (.rhone, .ragweed): 1
        case (.southwest, .alder): 0.8
        case (.southwest, .cypress): 0.6
        case (.southwest, .birch): 0.5
        case (.southwest, .olive): 0.15
        case (.southwest, .grass): 1.1
        case (.southwest, .mugwort): 0.7
        case (.southwest, .ragweed): 0.3
        case (.south, .alder): 0.4
        case (.south, .cypress): 1
        case (.south, .birch): 0.25
        case (.south, .olive): 1
        case (.south, .grass): 0.8
        case (.south, .mugwort): 0.6
        case (.south, .ragweed): 0.35
        }
    }

    /// Mean temperature offset compared to Paris, in °C.
    var warmth: Double {
        switch region {
        case .north: 0
        case .rhone: 1
        case .southwest: 2
        case .south: 4
        }
    }

    static let all: [City] = [
        City(id: "paris", name: "Paris", region: .north, latitude: 48.8566, longitude: 2.3522),
        City(id: "lyon", name: "Lyon", region: .rhone, latitude: 45.764, longitude: 4.8357),
        City(id: "marseille", name: "Marseille", region: .south, latitude: 43.2965, longitude: 5.3698),
        City(id: "toulouse", name: "Toulouse", region: .southwest, latitude: 43.6047, longitude: 1.4442),
        City(id: "nice", name: "Nice", region: .south, latitude: 43.7102, longitude: 7.262),
        City(id: "nantes", name: "Nantes", region: .north, latitude: 47.2184, longitude: -1.5536),
        City(id: "montpellier", name: "Montpellier", region: .south, latitude: 43.6108, longitude: 3.8767),
        City(id: "strasbourg", name: "Strasbourg", region: .north, latitude: 48.5734, longitude: 7.7521),
        City(id: "bordeaux", name: "Bordeaux", region: .southwest, latitude: 44.8378, longitude: -0.5792),
        City(id: "lille", name: "Lille", region: .north, latitude: 50.6292, longitude: 3.0573),
        City(id: "rennes", name: "Rennes", region: .north, latitude: 48.1173, longitude: -1.6778),
        City(id: "grenoble", name: "Grenoble", region: .rhone, latitude: 45.1885, longitude: 5.7245),
    ]

    static func with(id: String) -> City {
        all.first { $0.id == id } ?? all[0]
    }

    /// Identifier used in preferences for "My location".
    static let currentLocationID = "current"

    var isCurrentLocation: Bool { id == Self.currentLocationID }

    /// The closest listed city, which gives the simulation its regional pollen profile.
    static func nearest(latitude: Double, longitude: Double) -> City {
        let scale = cos(latitude * .pi / 180)
        return all.min { first, second in
            let a = pow(first.latitude - latitude, 2) + pow((first.longitude - longitude) * scale, 2)
            let b = pow(second.latitude - latitude, 2) + pow((second.longitude - longitude) * scale, 2)
            return a < b
        } ?? all[0]
    }
}

/// The user's position, saved so the widget can use it too.
struct SavedLocation: Codable, Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let name: String

    var city: City {
        City(
            id: City.currentLocationID, name: name,
            region: City.nearest(latitude: latitude, longitude: longitude).region,
            latitude: latitude, longitude: longitude
        )
    }
}
