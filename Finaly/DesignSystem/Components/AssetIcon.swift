import SwiftUI

struct AssetIcon: View {
    let ticker: String?
    let kind: AssetKind
    var size: CGFloat = 36

    var body: some View {
        if let resource = AssetIconCatalog.resource(for: ticker, kind: kind) {
            switch resource {
            case .systemSymbol(let name, let tint):
                symbolView(name: name, tint: tint)
            case .remote(let url, let fallback):
                RemoteAssetIcon(url: url, fallback: fallback, size: size)
            case .monogram(let text, let tint):
                monogramView(text: text, tint: tint)
            }
        } else {
            AssetKindBadge(kind: kind, size: size)
        }
    }

    private func symbolView(name: String, tint: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: size * 0.52, weight: .semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: .circle)
            .accessibilityHidden(true)
    }

    private func monogramView(text: String, tint: Color) -> some View {
        Text(text)
            .font(.system(size: size * 0.48, weight: .bold, design: .rounded))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.14), in: .circle)
            .accessibilityHidden(true)
    }
}

private struct RemoteAssetIcon: View {
    let url: URL
    let fallback: MonogramFallback
    let size: CGFloat

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .smooth(duration: 0.15))) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .clipShape(.circle)
            case .empty, .failure:
                monogram
            @unknown default:
                monogram
            }
        }
        .accessibilityHidden(true)
    }

    private var monogram: some View {
        Text(fallback.text)
            .font(.system(size: size * 0.48, weight: .bold, design: .rounded))
            .foregroundStyle(fallback.tint)
            .frame(width: size, height: size)
            .background(fallback.tint.opacity(0.14), in: .circle)
    }
}

#Preview("Brand logos via CDN") {
    ScrollView {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
            ForEach([
                ("AAPL", AssetKind.stock),
                ("MSFT", .stock),
                ("GOOGL", .stock),
                ("TSLA", .stock),
                ("META", .stock),
                ("NVDA", .stock),
                ("SPOT", .stock),
                ("ADBE", .stock),
                ("BTC", .crypto),
                ("ETH", .crypto),
                ("SOL", .crypto),
                ("DOGE", .crypto),
                ("DOT", .crypto),
                ("AVAX", .crypto),
                ("UNKNOWN", .stock),
                ("", .cash)
            ], id: \.0) { ticker, kind in
                VStack {
                    AssetIcon(ticker: ticker.isEmpty ? nil : ticker, kind: kind, size: 48)
                    Text(ticker.isEmpty ? kind.displayName : ticker).font(.caption2)
                }
            }
        }
        .padding()
    }
}
