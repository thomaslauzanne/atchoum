import SwiftData
import SwiftUI

struct SymptomLogSheet: View {
    var date: Date
    var entry: SymptomEntry?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var values: [Symptom: Int] = [:]
    @State private var medications: Set<Medication> = []
    @State private var note = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Symptômes") {
                    ForEach(Symptom.allCases) { symptom in
                        VStack(alignment: .leading, spacing: 10) {
                            Label(symptom.name, systemImage: symptom.symbol)
                                .font(.headline)
                            Picker(selection: binding(for: symptom)) {
                                ForEach(Symptom.intensities.indices, id: \.self) { index in
                                    Text(Symptom.intensities[index]).tag(index)
                                }
                            } label: {
                                Text(symptom.name)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Médicaments pris") {
                    ForEach(Medication.allCases) { medication in
                        Toggle(isOn: binding(for: medication)) {
                            Label(medication.name, systemImage: medication.symbol)
                        }
                    }
                }

                Section("Note") {
                    TextField("Ajouter une note…", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }

                if entry != nil {
                    Section {
                        Button("Supprimer l'entrée", role: .destructive) { confirmDelete = true }
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save)
                }
            }
            .confirmationDialog("Supprimer cette entrée ?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Supprimer", role: .destructive, action: delete)
            }
            .sensoryFeedback(.selection, trigger: values)
            .sensoryFeedback(.selection, trigger: medications)
        }
        .onAppear(perform: load)
    }

    private var title: Text {
        Calendar.current.isDateInToday(date)
            ? Text("Aujourd'hui")
            : Text(date, format: .dateTime.weekday(.wide).day().month(.wide))
    }

    private func binding(for symptom: Symptom) -> Binding<Int> {
        Binding { values[symptom] ?? 0 } set: { values[symptom] = $0 }
    }

    private func binding(for medication: Medication) -> Binding<Bool> {
        Binding { medications.contains(medication) } set: { isOn in
            if isOn { medications.insert(medication) } else { medications.remove(medication) }
        }
    }

    private func load() {
        guard let entry else { return }
        for symptom in Symptom.allCases { values[symptom] = entry[symptom] }
        medications = entry.medications
        note = entry.note
    }

    private func save() {
        let target = entry ?? SymptomEntry(date: date)
        for symptom in Symptom.allCases { target[symptom] = values[symptom] ?? 0 }
        target.medications = medications
        target.note = note
        if entry == nil { context.insert(target) }
        dismiss()
    }

    private func delete() {
        if let entry { context.delete(entry) }
        dismiss()
    }
}

#Preview {
    Color.black.sheet(isPresented: .constant(true)) {
        SymptomLogSheet(date: .now, entry: nil)
    }
    .modelContainer(for: SymptomEntry.self, inMemory: true)
}
