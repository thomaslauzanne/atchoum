import Foundation
import Observation

enum AppTab: String {
    case today, journal, settings

    /// `-demoTab journal` opens a given tab in debug builds, for screenshots.
    static var initial: AppTab {
        #if DEBUG
        UserDefaults.standard.string(forKey: "demoTab").flatMap(AppTab.init(rawValue:)) ?? .today
        #else
        .today
        #endif
    }
}

/// Where the app should go, settable from outside the views (Siri, Shortcuts).
@MainActor
@Observable
final class Navigator {
    static let shared = Navigator()

    var tab = AppTab.initial
    /// Set to open the symptom form as soon as the journal is visible.
    var isLoggingSymptoms = false

    #if DEBUG
    /// `-demoLogSymptoms YES` behaves like the "Log my symptoms" shortcut.
    private init() {
        if UserDefaults.standard.bool(forKey: "demoLogSymptoms") {
            tab = .journal
            isLoggingSymptoms = true
        }
    }
    #else
    private init() {}
    #endif
}
