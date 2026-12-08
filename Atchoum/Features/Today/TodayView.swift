import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var scrollOffset: CGFloat = 0
    @State private var selectedAllergen: Allergen?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// 0 when the big header is fully visible, 1 once it has scrolled away.
    private var collapse: CGFloat { min(max(scrollOffset / 160, 0), 1) }

    /// Two tiles per row, one with accessibility text sizes.
    private var tileColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ZStack {
            LevelBackground(level: model.forecast?.today.category ?? .none)

            if let forecast = model.forecast {
                content(forecast)
            } else {
                ProgressView().controlSize(.large)
            }
        }
        .sheet(item: $selectedAllergen) { allergen in
            if let forecast = model.forecast {
                AllergenDetailView(allergen: allergen, forecast: forecast)
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func content(_ forecast: PollenForecast) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                TodayHeader(forecast: forecast)
                    .opacity(1 - collapse * 1.4)
                    .scaleEffect(1 - collapse * 0.08, anchor: .top)
                    .padding(.bottom, 18)

                HourlyCard(forecast: forecast)

                LazyVGrid(columns: tileColumns, spacing: 14) {
                    ForEach(forecast.today.readings) { reading in
                        Button {
                            selectedAllergen = reading.allergen
                        } label: {
                            AllergenTile(reading: reading, trend: forecast.trend(for: reading.allergen))
                        }
                        .buttonStyle(.plain)
                    }
                }

                WeekCard(forecast: forecast)
                AdviceCard(day: forecast.today)

                SourceFootnote(source: model.preferences.dataSource, isShowingFallback: model.isShowingFallback)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, offset in
            scrollOffset = offset
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            CompactHeader(forecast: forecast)
                .opacity(collapse > 0.85 ? 1 : 0)
                .animation(.easeOut(duration: 0.2), value: collapse > 0.85)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .refreshable { await model.refresh() }
    }
}

private struct TodayHeader: View {
    var forecast: PollenForecast

    var body: some View {
        let today = forecast.today
        VStack(spacing: 0) {
            (forecast.city.isCurrentLocation ? Text("Ma position") : Text("Ma ville"))
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            Text(forecast.city.name)
                .font(.largeTitle)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(today.category.rawValue)")
                    .font(.system(size: 112, weight: .thin, design: .rounded))
                    .contentTransition(.numericText(value: Double(today.category.rawValue)))
                Text("/5")
                    .font(.title.weight(.light))
                    .foregroundStyle(.secondary)
            }
            .padding(.leading, 28)

            Text(today.category.label)
                .font(.title3.weight(.semibold))
            Group {
                if let dominant = today.dominant, dominant.concentration >= 1 {
                    Text("\(dominant.allergen.localizedName) dominant · \(Int(dominant.concentration)) grains/m³")
                } else {
                    Text(PollenLevel.none.summary)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.top, 2)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
        .animation(.smooth, value: today.category)
    }
}

/// Where the numbers come from. Open-Meteo data is CC BY 4.0 and must be credited.
private struct SourceFootnote: View {
    var source: DataSource
    var isShowingFallback: Bool

    var body: some View {
        Group {
            if isShowingFallback {
                Label("Données réelles indisponibles : affichage des données simulées.", systemImage: "wifi.exclamationmark")
            } else if source == .openMeteo {
                Label("Pollen : Copernicus (CAMS) via Open-Meteo.com", systemImage: "info.circle")
            } else {
                Label("Données simulées à des fins de démonstration", systemImage: "info.circle")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }
}

/// Pinned one-line summary that replaces the big header once it scrolls away.
private struct CompactHeader: View {
    var forecast: PollenForecast

    var body: some View {
        VStack(spacing: 0) {
            Text(forecast.city.name)
                .font(.title3.weight(.semibold))
            Text("\(forecast.today.category.rawValue)/5 · \(forecast.today.category.localizedLabel)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 14)
        .background {
            // Same colour as the top of the sky, fading out, so cards slide under the title.
            forecast.today.category.skyColors[0]
                .mask(LinearGradient(stops: [.init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                     startPoint: .top, endPoint: .bottom))
                .padding(.bottom, -32)
                .ignoresSafeArea(edges: [.top, .horizontal])
        }
    }
}

#Preview {
    TodayView()
        .environment(AppModel.preview)
}
