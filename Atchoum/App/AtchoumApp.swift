import SwiftData
import SwiftUI
import UserNotifications

@main
struct AtchoumApp: App {
    @State private var model = AppModel()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .task {
                    await model.refresh()
                    await model.refreshLocationIfNeeded()
                }
        }
        .modelContainer(for: SymptomEntry.self)
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.preferences.hasCompletedOnboarding {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.5), value: model.preferences.hasCompletedOnboarding)
    }
}

struct MainTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @AppStorage("didSeedDemoJournal") private var didSeedDemoJournal = false
    @Bindable private var navigator = Navigator.shared

    var body: some View {
        TabView(selection: $navigator.tab) {
            Tab("Aujourd'hui", systemImage: "allergens", value: .today) {
                TodayView()
            }
            Tab("Journal", systemImage: "book.pages.fill", value: .journal) {
                JournalView()
            }
            Tab("Réglages", systemImage: "gearshape.fill", value: AppTab.settings) {
                SettingsView()
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tint(PollenLevel.veryLow.color)
        .task {
            guard !didSeedDemoJournal else { return }
            DemoJournal.seed(in: context, model: model)
            didSeedDemoJournal = true
        }
    }
}
