import SwiftUI

struct PnLChip: View {
    let absolute: Decimal
    let percent: Double
    let currencyCode: String
    var isKnown: Bool = true
    var style: Style = .full

    enum Style {
        case full
        case compact
        case percentOnly
    }

    private var sign: TrendSign {
        guard isKnown else { return .unknown }
        return TrendSign(value: absolute)
    }

    var body: some View {
        if !isKnown {
            Text("—")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel("Plus-value non disponible")
        } else {
            HStack(spacing: Spacing.xs) {
                Image(systemName: sign.symbolName)
                    .font(.caption2.weight(.bold))
                    .symbolEffect(.bounce, options: .nonRepeating, value: sign)
                if style != .percentOnly {
                    Text(formattedAbsolute)
                        .contentTransition(.numericText(value: doubleAbsolute))
                }
                Text(formattedPercent)
                    .contentTransition(.numericText(value: percent))
            }
            .font(.subheadline.monospacedDigit().weight(.medium))
            .foregroundStyle(sign.color)
            .animation(.smooth(duration: 0.3), value: sign)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(accessibilityLabel)
        }
    }

    private var formattedAbsolute: String {
        let magnitude = absolute.magnitude
        switch style {
        case .full:
            return magnitude.money(in: currencyCode)
        case .compact, .percentOnly:
            return magnitude >= 1_000
                ? magnitude.formattedAsCurrency(code: currencyCode, compact: true)
                : magnitude.money(in: currencyCode)
        }
    }

    private var formattedPercent: String {
        percent.formatted(.percent.precision(.fractionLength(0...1)))
    }

    private var doubleAbsolute: Double {
        (absolute as NSDecimalNumber).doubleValue
    }

    private var accessibilityLabel: String {
        let verb = sign == .up ? "plus" : sign == .down ? "moins" : "zéro"
        let absValue = absolute.magnitude.money(in: currencyCode)
        let absPercent = Swift.abs(percent).formatted(.percent.precision(.fractionLength(0...1)))
        return "\(verb) \(absValue), \(verb) \(absPercent)"
    }
}

#Preview {
    VStack(alignment: .trailing, spacing: 8) {
        PnLChip(absolute: 13_635, percent: 0.273, currencyCode: "EUR", style: .full)
        PnLChip(absolute: 13_635, percent: 0.273, currencyCode: "USD", style: .compact)
        PnLChip(absolute: 423.59, percent: 0.048, currencyCode: "USD", style: .percentOnly)
        PnLChip(absolute: -102.40, percent: -0.005, currencyCode: "EUR", style: .percentOnly)
        PnLChip(absolute: 0, percent: 0, currencyCode: "EUR", isKnown: false)
    }
    .padding()
}
