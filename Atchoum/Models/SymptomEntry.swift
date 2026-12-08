import Foundation
import SwiftData

enum Symptom: String, CaseIterable, Identifiable {
    case nose, eyes, sneezing, breathing

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .nose: "Nez"
        case .eyes: "Yeux"
        case .sneezing: "Éternuements"
        case .breathing: "Respiration"
        }
    }

    var symbol: String {
        switch self {
        case .nose: "nose.fill"
        case .eyes: "eye.fill"
        case .sneezing: "wind"
        case .breathing: "lungs.fill"
        }
    }

    /// Labels for the 0–3 intensity scale.
    static let intensities: [LocalizedStringResource] = ["Aucun", "Léger", "Modéré", "Fort"]
}

enum Medication: String, CaseIterable, Codable, Identifiable {
    case antihistamine, nasalSpray, eyeDrops, inhaler

    var id: String { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .antihistamine: "Antihistaminique"
        case .nasalSpray: "Spray nasal"
        case .eyeDrops: "Collyre"
        case .inhaler: "Inhalateur"
        }
    }

    var symbol: String {
        switch self {
        case .antihistamine: "pills.fill"
        case .nasalSpray: "nose"
        case .eyeDrops: "eyedropper"
        case .inhaler: "inhaler"
        }
    }
}

@Model
final class SymptomEntry {
    /// Start of the day the entry describes (one entry per day).
    var date: Date
    var nose: Int
    var eyes: Int
    var sneezing: Int
    var breathing: Int
    var medicationIDs: [String]
    var note: String

    init(date: Date, nose: Int = 0, eyes: Int = 0, sneezing: Int = 0, breathing: Int = 0,
         medications: Set<Medication> = [], note: String = "") {
        self.date = Calendar.current.startOfDay(for: date)
        self.nose = nose
        self.eyes = eyes
        self.sneezing = sneezing
        self.breathing = breathing
        self.medicationIDs = medications.map(\.rawValue)
        self.note = note
    }

    subscript(symptom: Symptom) -> Int {
        get {
            switch symptom {
            case .nose: nose
            case .eyes: eyes
            case .sneezing: sneezing
            case .breathing: breathing
            }
        }
        set {
            switch symptom {
            case .nose: nose = newValue
            case .eyes: eyes = newValue
            case .sneezing: sneezing = newValue
            case .breathing: breathing = newValue
            }
        }
    }

    var medications: Set<Medication> {
        get { Set(medicationIDs.compactMap(Medication.init(rawValue:))) }
        set { medicationIDs = newValue.map(\.rawValue).sorted() }
    }

    /// Total of the four symptoms, from 0 to 12.
    var score: Int { nose + eyes + sneezing + breathing }

    /// Score on the same 0–5 scale as pollen, so both can share a chart.
    var level: Double { Double(score) / 12 * 5 }
}
