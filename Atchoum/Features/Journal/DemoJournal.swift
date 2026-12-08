import Foundation
import SwiftData

/// Fills the journal with three weeks of plausible entries so the charts have something to show.
@MainActor
enum DemoJournal {
    static func seed(in context: ModelContext, model: AppModel, days: Int = 21) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        var rng = SeededGenerator(seed: "journal-\(model.preferences.cityID)")

        for offset in 1...days {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today),
                  rng.next(in: 0...1) < 0.85 else { continue }
            let pollen = model.pollen(on: date).level / 5

            func intensity(_ sensitivity: Double) -> Int {
                Int((pollen * 3 * sensitivity + rng.next(in: -0.6...0.6)).rounded()).clamped(to: 0...3)
            }

            let entry = SymptomEntry(
                date: date,
                nose: intensity(1.1),
                eyes: intensity(1),
                sneezing: intensity(0.9),
                breathing: intensity(0.45)
            )
            var medications: Set<Medication> = []
            if entry.score >= 5 { medications.insert(.antihistamine) }
            if entry.eyes >= 2 { medications.insert(.eyeDrops) }
            if entry.nose >= 3 { medications.insert(.nasalSpray) }
            entry.medications = medications
            context.insert(entry)
        }
    }

    static func reset(in context: ModelContext, model: AppModel) {
        try? context.delete(model: SymptomEntry.self)
        seed(in: context, model: model)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
