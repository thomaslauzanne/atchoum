import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var page = 0
    @State private var draft = UserPreferences()

    private let lastPage = 2

    var body: some View {
        ZStack {
            LevelBackground(level: [PollenLevel.none, .veryLow, .low][page])

            VStack(spacing: 20) {
                TabView(selection: $page) {
                    WelcomePage().tag(0)
                    AllergenPage(selection: $draft.trackedAllergens, cityID: $draft.cityID).tag(1)
                    AlertsPage(preferences: $draft).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button(action: next) {
                    Text(page < lastPage ? "Continuer" : "Commencer")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(.white.opacity(0.25))
                .controlSize(.extraLarge)
                .disabled(page == 1 && draft.trackedAllergens.isEmpty)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
        }
        .environment(\.colorScheme, .dark)
        .animation(.smooth, value: page)
        .sensoryFeedback(.impact(weight: .light), trigger: page)
        .onAppear { draft = model.preferences }
    }

    private func next() {
        guard page == lastPage else {
            page += 1
            return
        }
        Task {
            if draft.notificationsEnabled {
                draft.notificationsEnabled = await model.notifications.requestAuthorization()
            }
            if draft.cityID == City.currentLocationID {
                // Find the position before leaving onboarding; fall back to the first city if refused.
                var fallback = draft
                fallback.cityID = City.all[0].id
                model.preferences = fallback
                await model.useCurrentLocation()
                draft = model.preferences
            }
            draft.hasCompletedOnboarding = true
            model.preferences = draft
        }
    }
}

// MARK: - Pages

private struct WelcomePage: View {
    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "allergens")
                .font(.system(size: 72))
                .symbolEffect(.breathe)
                .frame(width: 150, height: 150)
                .glassEffect(.regular, in: .circle)

            VStack(spacing: 8) {
                Text("Atchoum")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                Text("Le pollen, prévu comme la météo.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 18) {
                FeatureRow(symbol: "sun.haze.fill", title: "Prévisions sur 7 jours",
                           text: "Le niveau de chaque pollen, heure par heure.")
                FeatureRow(symbol: "heart.text.square.fill", title: "Journal de symptômes",
                           text: "Comprenez ce qui déclenche vos allergies.")
                FeatureRow(symbol: "bell.badge.fill", title: "Alertes du matin",
                           text: "Prévenu avant de sortir, les jours qui comptent.")
            }
            .padding(.horizontal, 32)
            Spacer()
            Spacer()
        }
        .multilineTextAlignment(.center)
    }
}

private struct FeatureRow: View {
    var symbol: String
    var title: LocalizedStringKey
    var text: LocalizedStringKey

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(PollenLevel.moderate.color)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.leading)
    }
}

private struct AllergenPage: View {
    @Binding var selection: Set<Allergen>
    @Binding var cityID: String

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                PageTitle(title: "À quoi êtes-vous allergique ?",
                          subtitle: "Atchoum suivra ces pollens en priorité. Vous pourrez changer d'avis plus tard.")

                GlassEffectContainer(spacing: 12) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(Allergen.allCases) { allergen in
                            AllergenChoice(allergen: allergen, isSelected: selection.contains(allergen)) {
                                if selection.contains(allergen) { selection.remove(allergen) } else { selection.insert(allergen) }
                            }
                        }
                    }
                }

                HStack {
                    Label("Votre ville", systemImage: "location.fill")
                    Spacer()
                    Picker("Votre ville", selection: $cityID) {
                        Label("Ma position", systemImage: "location.fill").tag(City.currentLocationID)
                        ForEach(City.all) { Text($0.name).tag($0.id) }
                    }
                    .tint(.white)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .glassEffect(.regular, in: .capsule)
            }
            .padding(.horizontal, 24)
            .padding(.top, 40)
            .padding(.bottom, 60)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct AllergenChoice: View {
    var allergen: Allergen
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: allergen.symbol).font(.title2)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .contentTransition(.symbolEffect(.replace))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(allergen.name).font(.headline)
                    Text(allergen.season).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
            .contentShape(.rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .glassEffect(
            isSelected ? .regular.tint(PollenLevel.veryLow.color.opacity(0.55)).interactive() : .regular.interactive(),
            in: .rect(cornerRadius: 20)
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct AlertsPage: View {
    @Binding var preferences: UserPreferences

    var body: some View {
        VStack(spacing: 24) {
            PageTitle(title: "Soyez prévenu à temps",
                      subtitle: "Une notification le matin, uniquement les jours où vos pollens dépassent votre seuil.")

            VStack(spacing: 0) {
                Toggle(isOn: $preferences.notificationsEnabled) {
                    Label("Alerte du matin", systemImage: "bell.fill")
                }
                .padding(.vertical, 12)
                Divider()
                DatePicker(selection: notificationTime, displayedComponents: .hourAndMinute) {
                    Label("Heure", systemImage: "clock.fill")
                }
                .padding(.vertical, 8)
                Divider()
                HStack {
                    Label("À partir du niveau", systemImage: "slider.horizontal.3")
                    Spacer()
                    ThresholdPicker(selection: $preferences.alertThreshold)
                }
                .padding(.vertical, 8)
            }
            .disabled(!preferences.notificationsEnabled)
            .padding(.horizontal, 16)
            .glassCard()
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
    }

    private var notificationTime: Binding<Date> {
        $preferences.notificationTime
    }
}

private struct PageTitle: View {
    var title: LocalizedStringKey
    var subtitle: LocalizedStringKey

    var body: some View {
        VStack(spacing: 10) {
            Text(title)
                .font(.largeTitle.bold())
            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
    }
}

/// Menu listing the levels that can trigger an alert.
struct ThresholdPicker: View {
    @Binding var selection: PollenLevel

    var body: some View {
        Picker("À partir du niveau", selection: $selection) {
            ForEach(PollenLevel.allCases.filter { $0 >= .low }) { level in
                Text("\(level.rawValue) · \(level.localizedLabel)").tag(level)
            }
        }
        .labelsHidden()
        .tint(.primary)
    }
}

extension UserPreferences {
    /// Notification hour and minute as a `Date`, for `DatePicker`.
    var notificationTime: Date {
        get {
            Calendar.current.date(bySettingHour: notificationHour, minute: notificationMinute, second: 0, of: .now) ?? .now
        }
        set {
            let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            notificationHour = components.hour ?? 7
            notificationMinute = components.minute ?? 30
        }
    }
}

#Preview {
    OnboardingView()
        .environment(AppModel())
}
