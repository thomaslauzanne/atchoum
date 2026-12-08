import SwiftUI

/// Five segments that light up with the level, from calm green to red.
struct LevelMeter: View {
    var level: Double
    var spacing: CGFloat = 3
    var height: CGFloat = 5

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(1...5, id: \.self) { step in
                Capsule()
                    .fill(fill(for: step))
                    .frame(height: height)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(PollenLevel(level).label))
    }

    private func fill(for step: Int) -> Color {
        guard level >= Double(step) - 0.5 else { return .white.opacity(0.18) }
        return PollenLevel(rawValue: step)?.color ?? .white
    }
}

#Preview {
    VStack(spacing: 12) {
        ForEach(0...5, id: \.self) { LevelMeter(level: Double($0)) }
    }
    .padding()
    .background(.black)
}
