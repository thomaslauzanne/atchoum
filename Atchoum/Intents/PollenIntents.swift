import AppIntents
import SwiftUI

/// "Hey Siri, what's the pollen level in Atchoum?" — answers aloud and shows a small card.
struct PollenLevelIntent: AppIntent {
    static let title: LocalizedStringResource = "Niveau de pollen"
    static let description = IntentDescription("Donne le niveau de pollen du jour pour les allergies que vous suivez.")

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let forecast = await Self.forecast()
        let today = forecast.today
        let city = forecast.city.name
        let dialog: IntentDialog
        if let dominant = today.dominant, today.category > .none {
            let label = today.category.localizedLabel.lowercased()
            dialog = IntentDialog("À \(city), le pollen est \(label) aujourd'hui, \(today.category.rawValue) sur 5, surtout \(dominant.allergen.localizedName.lowercased()).")
        } else {
            dialog = IntentDialog("Aucun pollen allergisant à \(city) aujourd'hui.")
        }
        return .result(dialog: dialog, view: PollenSnippet(forecast: forecast))
    }

    /// Same source as the app; falls back to the simulation when offline.
    private static func forecast() async -> PollenForecast {
        let preferences = UserPreferences.load()
        let simulated = MockPollenProvider().makeForecast(
            for: preferences.city, tracking: preferences.trackedAllergens, season: preferences.simulatedSeason
        )
        guard preferences.dataSource == .openMeteo else { return simulated }
        return (try? await OpenMeteoPollenProvider().forecast(
            for: preferences.city, tracking: preferences.trackedAllergens,
            season: preferences.simulatedSeason, days: 4
        )) ?? simulated
    }
}

/// "Log my symptoms in Atchoum" — opens the journal on today's form.
struct LogSymptomsIntent: AppIntent {
    static let title: LocalizedStringResource = "Noter mes symptômes"
    static let description = IntentDescription("Ouvre le journal sur la saisie des symptômes du jour.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Navigator.shared.tab = .journal
        Navigator.shared.isLoggingSymptoms = true
        return .result()
    }
}

struct AtchoumShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PollenLevelIntent(),
            phrases: [
                "Quel est le niveau de pollen dans \(.applicationName)",
                "Pollen du jour dans \(.applicationName)",
                "Niveau de pollen \(.applicationName)",
            ],
            shortTitle: "Pollen du jour",
            systemImageName: "allergens"
        )
        AppShortcut(
            intent: LogSymptomsIntent(),
            phrases: [
                "Noter mes symptômes dans \(.applicationName)",
                "Ajouter des symptômes à \(.applicationName)",
            ],
            shortTitle: "Noter mes symptômes",
            systemImageName: "heart.text.square.fill"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .orange
}

/// Compact card shown under Siri's answer.
private struct PollenSnippet: View {
    let forecast: PollenForecast

    var body: some View {
        let today = forecast.today
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text(forecast.city.name).font(.headline)
                Text("\(today.category.rawValue)")
                    .font(.system(size: 48, weight: .light, design: .rounded))
                Text(today.category.label).font(.subheadline.weight(.semibold))
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(today.readings.prefix(3)) { reading in
                    VStack(alignment: .leading, spacing: 3) {
                        Label(reading.allergen.name, systemImage: reading.allergen.symbol)
                            .font(.caption.weight(.semibold))
                        LevelMeter(level: reading.level, spacing: 2, height: 4)
                    }
                }
            }
        }
        .foregroundStyle(.white)
        .padding()
        .background(LinearGradient(colors: today.category.skyColors, startPoint: .top, endPoint: .bottom))
    }
}
