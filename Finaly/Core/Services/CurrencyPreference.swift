import Foundation

nonisolated enum CurrencyPreference {
    static let userDefaultsKey = "finaly.referenceCurrency"
    static let defaultValue = "EUR"

    static var stored: String {
        UserDefaults.standard.string(forKey: userDefaultsKey) ?? Self.autoDefault
    }

    static var autoDefault: String {
        if let code = Locale.current.currency?.identifier, isSupported(code) {
            return code
        }
        return defaultValue
    }

    static let supported: [String] = [
        "EUR", "USD", "GBP", "CHF", "JPY", "CAD", "AUD", "CNY", "HKD",
        "SGD", "NZD", "SEK", "NOK", "DKK", "PLN", "CZK", "HUF",
        "INR", "MXN", "BRL", "ZAR", "ILS", "KRW"
    ]

    static func isSupported(_ code: String) -> Bool {
        supported.contains(code.uppercased())
    }

    static func displayName(for code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }
}
