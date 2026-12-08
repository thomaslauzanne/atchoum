import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @State private var confirmReset = false
    @State private var testSent = false
    @State private var isLocating = false
    @State private var locationFailed = false

    /// Picking "My location" asks for the position first; the choice only sticks once it is found.
    private var citySelection: Binding<String> {
        Binding {
            model.preferences.cityID
        } set: { id in
            guard id == City.currentLocationID else {
                model.preferences.cityID = id
                return
            }
            Task {
                isLocating = true
                locationFailed = !(await model.useCurrentLocation())
                isLocating = false
            }
        }
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section {
                    ForEach(Allergen.allCases) { allergen in
                        Toggle(isOn: tracking(allergen)) {
                            Label {
                                VStack(alignment: .leading) {
                                    Text(allergen.name)
                                    Text(allergen.season).font(.caption).foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: allergen.symbol)
                            }
                        }
                    }
                } header: {
                    Text("Mes allergies")
                } footer: {
                    Text("L'indice du jour correspond au pollen le plus élevé parmi ceux que vous suivez.")
                }

                Section("Lieu") {
                    Picker(selection: citySelection) {
                        Label("Ma position", systemImage: "location.fill").tag(City.currentLocationID)
                        ForEach(City.all) { Text($0.name).tag($0.id) }
                    } label: {
                        Label("Ville", systemImage: "mappin.and.ellipse")
                    }
                    .pickerStyle(.navigationLink)
                    if isLocating {
                        HStack {
                            Text("Recherche de votre position…")
                            Spacer()
                            ProgressView()
                        }
                        .foregroundStyle(.secondary)
                    } else if model.preferences.city.isCurrentLocation {
                        LabeledContent("Position actuelle", value: model.preferences.city.name)
                    }
                }
                .alert("Position indisponible", isPresented: $locationFailed) {
                    Button("Ouvrir les Réglages") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("Autorisez Atchoum à utiliser votre position, ou choisissez une ville dans la liste.")
                }

                Section {
                    Picker(selection: $model.preferences.dataSource) {
                        ForEach(DataSource.allCases) { Text($0.label).tag($0) }
                    } label: {
                        Label("Source", systemImage: "antenna.radiowaves.left.and.right")
                    }
                } header: {
                    Text("Données")
                } footer: {
                    if model.preferences.dataSource == .openMeteo {
                        Text("Prévisions européennes du service Copernicus (CAMS) sur 4 jours, fournies gratuitement par Open-Meteo. Le cyprès n'y figure pas.")
                    } else {
                        Text("Des niveaux réalistes qui suivent les saisons, utiles pour une démonstration toute l'année.")
                    }
                }

                Section {
                    Toggle(isOn: $model.preferences.notificationsEnabled) {
                        Label("Alerte du matin", systemImage: "bell.fill")
                    }
                    if model.preferences.notificationsEnabled {
                        DatePicker(selection: $model.preferences.notificationTime, displayedComponents: .hourAndMinute) {
                            Label("Heure", systemImage: "clock.fill")
                        }
                        HStack {
                            Label("À partir du niveau", systemImage: "slider.horizontal.3")
                            Spacer()
                            ThresholdPicker(selection: $model.preferences.alertThreshold)
                        }
                        Button {
                            Task {
                                if let forecast = model.forecast { await model.notifications.sendTest(forecast: forecast) }
                                testSent = true
                            }
                        } label: {
                            Label(testSent ? "Notification envoyée dans 5 s" : "Envoyer une notification test",
                                  systemImage: testSent ? "checkmark" : "bell.badge.fill")
                        }
                        .disabled(testSent)
                    }
                } header: {
                    Text("Alertes")
                } footer: {
                    Text("Atchoum vous prévient le matin si l'un de vos pollens atteint ce niveau.")
                }
                .onChange(of: model.preferences.notificationsEnabled) { _, isOn in
                    guard isOn else { return }
                    Task { _ = await model.notifications.requestAuthorization(); await model.refresh() }
                }

                Section {
                    if model.preferences.dataSource == .simulated {
                        Picker(selection: $model.preferences.simulatedSeason) {
                            ForEach(SimulatedSeason.allCases) { Text($0.label).tag($0) }
                        } label: {
                            Label("Saison simulée", systemImage: "calendar")
                        }
                    }
                    Button {
                        confirmReset = true
                    } label: {
                        Label("Régénérer le journal de démo", systemImage: "arrow.counterclockwise")
                    }
                    Button {
                        model.preferences.hasCompletedOnboarding = false
                    } label: {
                        Label("Revoir l'introduction", systemImage: "hand.wave.fill")
                    }
                } header: {
                    Text("Démo")
                } footer: {
                    Text("Les niveaux de pollen sont simulés. Choisissez une saison pour voir l'app en pleine période allergique.")
                }

                Section {
                    LabeledContent("Version", value: Bundle.main.version)
                } footer: {
                    Text("Atchoum ne remplace pas l'avis d'un médecin ou d'un allergologue.")
                }
            }
            .navigationTitle("Réglages")
            .confirmationDialog("Remplacer le journal par des données de démo ?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Remplacer", role: .destructive) { DemoJournal.reset(in: context, model: model) }
            } message: {
                Text("Vos entrées actuelles seront supprimées.")
            }
        }
    }

    private func tracking(_ allergen: Allergen) -> Binding<Bool> {
        Binding {
            model.preferences.trackedAllergens.contains(allergen)
        } set: { isOn in
            if isOn {
                model.preferences.trackedAllergens.insert(allergen)
            } else if model.preferences.trackedAllergens.count > 1 {
                model.preferences.trackedAllergens.remove(allergen)
            }
        }
    }
}

private extension Bundle {
    var version: String {
        (infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
    }
}

#Preview {
    SettingsView()
        .environment(AppModel.preview)
        .modelContainer(for: SymptomEntry.self, inMemory: true)
}
