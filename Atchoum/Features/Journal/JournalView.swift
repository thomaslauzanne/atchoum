import SwiftData
import SwiftUI

struct JournalView: View {
    @Environment(AppModel.self) private var model
    @Query(sort: \SymptomEntry.date, order: .reverse) private var entries: [SymptomEntry]
    @State private var editing: EditTarget?

    private var todayEntry: SymptomEntry? {
        entries.first { Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    TodayEntryCard(entry: todayEntry, accent: accent) {
                        editing = EditTarget(date: .now)
                    }
                    InsightCard(entries: entries)
                    CalendarCard(entries: entries) { date in
                        editing = EditTarget(date: date)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background { LevelBackground(level: model.forecast?.today.category ?? .none) }
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(
                        item: JournalReport(entries: entries, model: model),
                        preview: SharePreview("Journal des symptômes", image: Image(systemName: "doc.richtext"))
                    ) {
                        Label("Exporter en PDF", systemImage: "square.and.arrow.up")
                    }
                    .disabled(entries.isEmpty)
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .primaryAction) {
                    Button("Noter mes symptômes", systemImage: "plus") {
                        editing = EditTarget(date: .now)
                    }
                }
            }
            .sheet(item: $editing) { target in
                SymptomLogSheet(date: target.date, entry: entries.first {
                    Calendar.current.isDate($0.date, inSameDayAs: target.date)
                })
            }
        }
        .environment(\.colorScheme, .dark)
        .onChange(of: Navigator.shared.isLoggingSymptoms, initial: true) { _, isLogging in
            // Opened from Siri or Shortcuts: go straight to today's form.
            guard isLogging else { return }
            editing = EditTarget(date: .now)
            Navigator.shared.isLoggingSymptoms = false
        }
        #if DEBUG
        .task {
            // `-demoExportPDF YES` writes the report to the app's Documents folder, to check it without the share sheet.
            guard UserDefaults.standard.bool(forKey: "demoExportPDF"), !entries.isEmpty,
                  let pdf = try? JournalReport(entries: entries, model: model).writePDF(),
                  let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
            let destination = documents.appendingPathComponent(pdf.lastPathComponent)
            try? FileManager.default.removeItem(at: destination)
            try? FileManager.default.copyItem(at: pdf, to: destination)
        }
        #endif
    }

    private var accent: Color { (model.forecast?.today.category ?? .low).color }
}

struct EditTarget: Identifiable {
    let date: Date
    var id: Date { date }
}

// MARK: - Today

private struct TodayEntryCard: View {
    var entry: SymptomEntry?
    var accent: Color
    var onEdit: () -> Void

    var body: some View {
        GlassCard(title: "Aujourd'hui", symbol: "heart.text.square.fill") {
            if let entry {
                HStack(spacing: 16) {
                    Gauge(value: Double(entry.score), in: 0...12) {
                        EmptyView()
                    } currentValueLabel: {
                        Text("\(entry.score)").font(.title2.weight(.semibold))
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                    .tint(PollenLevel(entry.level).color)
                    .scaleEffect(1.15)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Symptom.allCases) { symptom in
                            HStack {
                                Label(symptom.name, systemImage: symptom.symbol)
                                Spacer()
                                Text(Symptom.intensities[entry[symptom]])
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }
                }
                Button("Modifier", systemImage: "pencil", action: onEdit)
                    .buttonStyle(.glass)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                Text("Comment vous sentez-vous ?")
                    .font(.title3.weight(.semibold))
                Text("Notez vos symptômes en quelques secondes pour voir leur lien avec le pollen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button(action: onEdit) {
                    Label("Noter mes symptômes", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(accent.opacity(0.8))
                .controlSize(.large)
                .padding(.top, 4)
            }
        }
    }
}

#Preview {
    JournalView()
        .environment(AppModel.preview)
        .modelContainer(for: SymptomEntry.self, inMemory: true)
}
