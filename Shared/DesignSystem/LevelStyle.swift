import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255
        )
    }
}

extension PollenLevel {
    /// Bright accent used for dots, bars and gauges on top of the gradients.
    var color: Color {
        switch self {
        case .none: Color(hex: 0x9FD8E0)
        case .veryLow: Color(hex: 0x5EE08A)
        case .low: Color(hex: 0xC9E84F)
        case .moderate: Color(hex: 0xFFD23F)
        case .high: Color(hex: 0xFF8C2E)
        case .veryHigh: Color(hex: 0xFF4D6D)
        }
    }

    /// Deep, saturated sky colours (top to bottom) so white text always stays readable.
    var skyColors: [Color] {
        switch self {
        case .none: [Color(hex: 0x0E3B5C), Color(hex: 0x1F6E8C), Color(hex: 0x3A9AA6)]
        case .veryLow: [Color(hex: 0x0D4A3A), Color(hex: 0x1E7A55), Color(hex: 0x46A36C)]
        case .low: [Color(hex: 0x2D4A12), Color(hex: 0x557A1E), Color(hex: 0x8AA33A)]
        case .moderate: [Color(hex: 0x5A3A0A), Color(hex: 0x9A6614), Color(hex: 0xC99430)]
        case .high: [Color(hex: 0x5C1A0C), Color(hex: 0xA2401C), Color(hex: 0xD46A2E)]
        case .veryHigh: [Color(hex: 0x3E0A2E), Color(hex: 0x7E1A42), Color(hex: 0xBE3354)]
        }
    }

    /// The whole 0–5 scale from calm to red, used for the 7-day range bars.
    static let scale = LinearGradient(colors: allCases.map(\.color), startPoint: .leading, endPoint: .trailing)
}

/// Full-screen sky that follows the pollen level, like the Weather app.
struct LevelBackground: View {
    var level: PollenLevel

    var body: some View {
        LinearGradient(colors: level.skyColors, startPoint: .top, endPoint: .bottom)
            .overlay(alignment: .topTrailing) {
                // Soft "sun" glow that warms up with the level.
                Circle()
                    .fill(level.color.opacity(0.35))
                    .frame(width: 420, height: 420)
                    .blur(radius: 120)
                    .offset(x: 140, y: -160)
            }
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.8), value: level)
    }
}

#Preview {
    TabView {
        ForEach(PollenLevel.allCases) { level in
            LevelBackground(level: level)
                .overlay { Text(level.label).font(.largeTitle.bold()).foregroundStyle(.white) }
        }
    }
    .tabViewStyle(.page)
}
