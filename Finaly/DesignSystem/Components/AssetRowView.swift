import SwiftUI

struct AssetRowView: View {
    let row: PortfolioRow
    var hasPriceHistory: Bool = true

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            AssetIcon(ticker: row.ticker, kind: row.kind)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: Spacing.sm)
            if !row.sparkline.isEmpty {
                AssetSparkline(points: row.sparkline, sign: TrendSign(value: row.pnl), height: 28)
                    .frame(width: 58)
                    .allowsHitTesting(false)
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(row.currentValue.money(in: row.currencyCode))
                    .font(Typography.rowAmount)
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText(value: (row.currentValue as NSDecimalNumber).doubleValue))
                PnLChip(
                    absolute: row.pnl,
                    percent: row.pnlPercent,
                    currencyCode: row.currencyCode,
                    isKnown: hasPriceHistory && !row.sparkline.isEmpty || row.pnl != 0,
                    style: .percentOnly
                )
                if !row.convertedToReference && row.nativeCurrencyCode != row.currencyCode {
                    Label("Taux indispo", systemImage: "exclamationmark.triangle.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                        .accessibilityLabel("Taux de change indisponible pour \(row.nativeCurrencyCode)")
                }
            }
        }
        .padding(.vertical, Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var subtitle: String {
        var parts: [String] = []
        if let ticker = row.ticker, !ticker.isEmpty {
            parts.append(ticker)
        } else {
            parts.append(row.kind.displayName)
        }
        if row.kind.showsQuantity {
            let quantityText = row.quantity.formatted(.number.precision(.fractionLength(0...8)))
            let unit = row.quantity == 1 ? "part" : "parts"
            parts.append("\(quantityText) \(unit)")
        }
        return parts.joined(separator: " · ")
    }

    private var accessibilityLabel: String {
        let value = row.currentValue.money(in: row.currencyCode)
        let foreign = row.isInForeignCurrency ? ", en \(row.currencyCode), non inclus dans le total" : ""
        if !hasPriceHistory || row.pnl == 0 {
            return "\(row.name), \(row.kind.displayName), \(value), plus-value non disponible\(foreign)"
        }
        let sign = TrendSign(value: row.pnl)
        let verb = sign == .up ? "plus" : sign == .down ? "moins" : "zéro"
        let absPnl = row.pnl.magnitude.money(in: row.currencyCode)
        let absPct = abs(row.pnlPercent).formatted(.percent.precision(.fractionLength(0...1)))
        return "\(row.name), \(row.kind.displayName), \(value), \(verb) \(absPnl), \(verb) \(absPct)\(foreign)"
    }
}

#Preview {
    List {
        AssetRowView(row: PortfolioRow(
            id: UUID(), name: "Apple", ticker: "AAPL", kind: .stock,
            quantity: 10, costBasis: 153.80, invested: 1_538,
            currentValue: 1_850, pnl: 312, pnlPercent: 0.202,
            sparkline: (0..<20).map {
                SparklinePoint(
                    date: Date(timeIntervalSince1970: 1_700_000_000 + Double($0) * 86_400),
                    value: Decimal(1_500 + $0 * 18)
                )
            },
            currencyCode: "EUR", nativeCurrencyCode: "EUR",
            isInForeignCurrency: false, convertedToReference: true
        ))
        AssetRowView(row: PortfolioRow(
            id: UUID(), name: "Tesla", ticker: "TSLA", kind: .stock,
            quantity: 5, costBasis: 270, invested: 1_350,
            currentValue: 1_200, pnl: -150, pnlPercent: -0.11,
            sparkline: (0..<20).map {
                SparklinePoint(
                    date: Date(timeIntervalSince1970: 1_700_000_000 + Double($0) * 86_400),
                    value: Decimal(1_350 - $0 * 8)
                )
            },
            currencyCode: "USD", nativeCurrencyCode: "USD",
            isInForeignCurrency: true, convertedToReference: false
        ))
        AssetRowView(
            row: PortfolioRow(
                id: UUID(), name: "Livret A", ticker: nil, kind: .cash,
                quantity: 1, costBasis: 5_000, invested: 5_000,
                currentValue: 5_000, pnl: 0, pnlPercent: 0,
                sparkline: [],
                currencyCode: "EUR", nativeCurrencyCode: "EUR",
                isInForeignCurrency: false, convertedToReference: true
            ),
            hasPriceHistory: false
        )
    }
    .listStyle(.plain)
}
