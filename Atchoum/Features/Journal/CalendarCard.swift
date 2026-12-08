import SwiftUI

/// Month grid where each day is coloured by how bad the symptoms were.
struct CalendarCard: View {
    var entries: [SymptomEntry]
    var onSelect: (Date) -> Void

    @State private var month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        GlassCard(title: "Historique", symbol: "calendar") {
            HStack {
                Text(month, format: .dateTime.month(.wide).year())
                    .font(.headline)
                Spacer()
                Button("Mois précédent", systemImage: "chevron.left") { shiftMonth(-1) }
                Button("Mois suivant", systemImage: "chevron.right") { shiftMonth(1) }
                    .disabled(calendar.isDate(month, equalTo: .now, toGranularity: .month))
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)

            LazyVGrid(columns: columns, spacing: 6) {
                // Indexed: Tuesday and Wednesday share the same initial in French.
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                ForEach(0..<leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 38) }
                ForEach(days, id: \.self) { day in
                    DayCell(date: day, entry: entry(on: day))
                        .onTapGesture { if day <= .now { onSelect(day) } }
                }
            }
            .animation(.smooth, value: month)

            HStack(spacing: 6) {
                Text("Aucun symptôme")
                ForEach([0.0, 1.5, 3, 4.2, 5], id: \.self) { level in
                    Circle().fill(PollenLevel(level).color).frame(width: 8, height: 8)
                }
                Text("Forts")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .sensoryFeedback(.selection, trigger: month)
    }

    private var days: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    private var leadingBlanks: Int {
        (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }

    private func entry(on day: Date) -> SymptomEntry? {
        entries.first { calendar.isDate($0.date, inSameDayAs: day) }
    }

    private func shiftMonth(_ value: Int) {
        if let date = calendar.date(byAdding: .month, value: value, to: month) { month = date }
    }
}

private struct DayCell: View {
    var date: Date
    var entry: SymptomEntry?

    var body: some View {
        let isToday = Calendar.current.isDateInToday(date)
        let isFuture = date > .now
        Text(date, format: .dateTime.day())
            .font(.callout.weight(isToday ? .bold : .regular))
            .monospacedDigit()
            .frame(maxWidth: .infinity, minHeight: 38)
            .background {
                if let entry {
                    Circle().fill(PollenLevel(entry.level).color.opacity(0.85))
                } else if isToday {
                    Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5)
                }
            }
            .foregroundStyle(entry != nil ? Color.black.opacity(0.8) : isFuture ? Color.white.opacity(0.3) : .white)
            .contentShape(.circle)
            .accessibilityAddTraits(.isButton)
    }
}
