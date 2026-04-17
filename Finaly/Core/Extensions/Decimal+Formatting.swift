import Foundation

extension Decimal {
    /// Currency with narrow symbol (`$`, `€`, `£`) and no country-prefix noise.
    func money(in code: String, locale: Locale = .current) -> String {
        formatted(.currency(code: code).locale(locale).presentation(.narrow))
    }

    func formattedAsCurrency(
        code: String,
        locale: Locale = .current,
        compact: Bool = false
    ) -> String {
        if compact, let short = compactCurrencyFormat(code: code, locale: locale) {
            return short
        }
        return money(in: code, locale: locale)
    }

    private func compactCurrencyFormat(code: String, locale: Locale) -> String? {
        let abs = magnitude
        let thresholds: [(Decimal, String)] = [
            (1_000_000_000, " Md"),
            (1_000_000, " M"),
            (1_000, " k")
        ]
        for (threshold, suffix) in thresholds where abs >= threshold {
            let scaled = rounded(self / threshold, scale: 1)
            let number = scaled.formatted(
                .number.locale(locale).precision(.fractionLength(0...1))
            )
            let symbol = Self.narrowSymbol(for: code, locale: locale)
            return "\(number)\(suffix) \(symbol)"
        }
        return nil
    }

    private func rounded(_ value: Decimal, scale: Int) -> Decimal {
        var input = value
        var output = Decimal()
        NSDecimalRound(&output, &input, scale, .bankers)
        return output
    }

    private static func narrowSymbol(for code: String, locale: Locale) -> String {
        // Try via FormatStyle narrow presentation on a zero value, then strip the number.
        let probe = Decimal(0).formatted(.currency(code: code).locale(locale).presentation(.narrow))
        let filtered = probe.filter { !$0.isNumber && $0 != "," && $0 != "." && !$0.isWhitespace && $0 != "\u{00A0}" }
        if !filtered.isEmpty { return filtered }
        return code
    }
}
