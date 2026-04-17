import SwiftUI

struct PnLHero: View {
    let pnl: Decimal
    let pnlPercent: Double
    let invested: Decimal
    let currentValue: Decimal
    let currencyCode: String
    var hasPriceHistory: Bool = true
    var hasForeignCurrencyAssets: Bool = false

    private var sign: TrendSign {
        guard hasPriceHistory else { return .unknown }
        return TrendSign(value: pnl)
    }

    var body: some View {
        VStack(spacing: Spacing.xs) {
            caption
            heroNumber
            deltaLine
            supportLine
            if hasForeignCurrencyAssets {
                foreignNotice
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.md)
        .animation(.smooth(duration: 0.3), value: sign)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var caption: some View {
        Text("Plus-value")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .tracking(1.2)
            .textCase(.uppercase)
    }

    @ViewBuilder
    private var heroNumber: some View {
        if hasPriceHistory {
            Text(formattedPnL)
                .font(Typography.hero())
                .foregroundStyle(sign.color)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText(value: doublePnL))
        } else {
            Text("—")
                .font(Typography.hero())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private var deltaLine: some View {
        if hasPriceHistory {
            HStack(spacing: Spacing.xs) {
                Image(systemName: sign.symbolName)
                    .font(.callout.weight(.bold))
                    .symbolEffect(.bounce, options: .nonRepeating, value: sign)
                Text(formattedPercent)
                    .contentTransition(.numericText(value: pnlPercent))
                Text("·")
                    .foregroundStyle(.tertiary)
                Text("depuis l'achat")
                    .foregroundStyle(.secondary)
            }
            .font(.callout.monospacedDigit())
            .foregroundStyle(sign.color)
        } else {
            Text("Les cours seront suivis à la prochaine mise à jour.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var supportLine: some View {
        HStack(spacing: Spacing.xs) {
            Text(invested.money(in: currencyCode))
            Image(systemName: "arrow.right")
                .font(.caption.weight(.semibold))
            Text(currentValue.money(in: currencyCode))
        }
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(.secondary)
    }

    private var foreignNotice: some View {
        Label("Actifs en devise étrangère exclus", systemImage: "exclamationmark.triangle")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .accessibilityLabel("Les actifs en devise étrangère ne sont pas inclus dans la plus-value")
    }

    private var formattedPnL: String {
        pnl.money(in: currencyCode)
    }

    private var formattedPercent: String {
        pnlPercent.formatted(.percent.precision(.fractionLength(0...1)))
    }

    private var doublePnL: Double {
        (pnl as NSDecimalNumber).doubleValue
    }

    private var accessibilityLabel: String {
        guard hasPriceHistory else {
            return "Plus-value non disponible, \(invested.money(in: currencyCode)) investis"
        }
        let verb = sign == .up ? "plus" : sign == .down ? "moins" : "zéro"
        let absPnL = pnl.magnitude.money(in: currencyCode)
        let absPct = abs(pnlPercent).formatted(.percent.precision(.fractionLength(0...1)))
        let investedLabel = invested.money(in: currencyCode)
        let currentLabel = currentValue.money(in: currencyCode)
        return "Plus-value totale, \(verb) \(absPnL), \(verb) \(absPct), depuis l'achat. \(investedLabel) investis, valeur actuelle \(currentLabel)."
    }
}

#Preview("Gain") {
    PnLHero(
        pnl: 8_742,
        pnlPercent: 0.0756,
        invested: 124_358,
        currentValue: 133_100,
        currencyCode: "EUR"
    )
}

#Preview("Perte") {
    PnLHero(
        pnl: -2_400,
        pnlPercent: -0.0192,
        invested: 125_000,
        currentValue: 122_600,
        currencyCode: "EUR"
    )
}

#Preview("Neutre (pas d'historique)") {
    PnLHero(
        pnl: 0,
        pnlPercent: 0,
        invested: 10_000,
        currentValue: 10_000,
        currencyCode: "EUR",
        hasPriceHistory: false
    )
}
