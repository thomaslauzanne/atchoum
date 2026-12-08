import Foundation

struct Advice: Identifiable {
    let symbol: String
    let text: LocalizedStringResource

    var id: String { symbol }

    /// Three practical tips based on the day's level and weather.
    static func tips(for day: DayForecast) -> [Advice] {
        var tips: [Advice] = []

        switch day.weather {
        case .rainy:
            tips.append(Advice(symbol: "cloud.rain.fill", text: "La pluie plaque le pollen au sol : aérez juste après l'averse."))
        case .windy:
            tips.append(Advice(symbol: "wind", text: "Le vent transporte le pollen loin : protégez vos yeux et votre nez."))
        default:
            break
        }

        switch day.category {
        case .high, .veryHigh:
            tips += [
                Advice(symbol: "window.vertical.closed", text: "Gardez les fenêtres fermées en journée, aérez avant 8 h ou après 21 h."),
                Advice(symbol: "pills.fill", text: "Prenez votre traitement dès le matin, avant les premiers symptômes."),
                Advice(symbol: "shower.fill", text: "Rincez-vous les cheveux le soir pour ne pas emporter le pollen au lit."),
            ]
        case .low, .moderate:
            tips += [
                Advice(symbol: "sunglasses.fill", text: "Des lunettes de soleil limitent le contact du pollen avec vos yeux."),
                Advice(symbol: "tshirt.fill", text: "Évitez de faire sécher le linge dehors aujourd'hui."),
                Advice(symbol: "window.vertical.closed", text: "Aérez tôt le matin, quand l'air est le moins chargé."),
            ]
        case .none, .veryLow:
            // Outdoor tips would contradict the rain tip above.
            if day.weather != .rainy {
                tips.append(Advice(symbol: "figure.run", text: "Journée idéale pour une activité en plein air."))
            }
            tips.append(Advice(symbol: "sparkles", text: "Profitez-en pour aérer largement votre logement."))
            if day.weather != .rainy {
                tips.append(Advice(symbol: "tshirt.fill", text: "Vous pouvez faire sécher votre linge dehors sans crainte."))
            }
        }

        return Array(tips.prefix(3))
    }
}
