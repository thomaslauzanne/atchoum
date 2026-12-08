import SwiftUI

/// Weather-style card: small uppercase header, hairline divider, Liquid Glass background.
struct GlassCard<Content: View>: View {
    var title: LocalizedStringKey
    var symbol: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            Divider()
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 22) -> some View {
        glassEffect(.regular.tint(.black.opacity(0.08)), in: .rect(cornerRadius: cornerRadius))
    }
}

#Preview {
    ZStack {
        LevelBackground(level: .high)
        GlassCard(title: "Conseils du jour", symbol: "lightbulb.fill") {
            Text("Gardez les fenêtres fermées en journée.")
        }
        .padding()
    }
    .environment(\.colorScheme, .dark)
}
