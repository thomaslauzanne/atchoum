import Foundation
import UserNotifications

/// Local morning alerts: no server, the next week is scheduled whenever data or settings change.
@MainActor
final class NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private static let identifiers = (0..<7).map { "atchoum.alert.\($0)" }

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func reschedule(preferences: UserPreferences, forecast: PollenForecast?) async {
        center.removePendingNotificationRequests(withIdentifiers: Self.identifiers)
        guard preferences.notificationsEnabled, preferences.hasCompletedOnboarding, let forecast,
              await center.notificationSettings().authorizationStatus == .authorized else { return }

        let calendar = Calendar.current
        for (index, day) in forecast.days.enumerated() {
            guard day.category >= preferences.alertThreshold,
                  let fireDate = calendar.date(
                      bySettingHour: preferences.notificationHour,
                      minute: preferences.notificationMinute, second: 0, of: day.date),
                  fireDate > .now else { continue }

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let request = UNNotificationRequest(
                identifier: Self.identifiers[index],
                content: content(for: day, city: forecast.city),
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )
            try? await center.add(request)
        }
    }

    /// Fires the alert for today in a few seconds, for demos.
    func sendTest(forecast: PollenForecast) async {
        guard await requestAuthorization() else { return }
        let request = UNNotificationRequest(
            identifier: "atchoum.test",
            content: content(for: forecast.today, city: forecast.city),
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        )
        try? await center.add(request)
    }

    private func content(for day: DayForecast, city: City) -> UNNotificationContent {
        let content = UNMutableNotificationContent()
        let label = day.category.localizedLabel.lowercased()
        content.title = String(localized: "Pollen \(label) à \(city.name)")
        if let dominant = day.dominant {
            content.body = String(localized: "\(dominant.allergen.localizedName) : niveau \(dominant.category.rawValue)/5 aujourd'hui. Pensez à votre traitement avant de sortir.")
        }
        content.sound = .default
        return content
    }
}

/// Shows alerts as banners even while the app is open.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
