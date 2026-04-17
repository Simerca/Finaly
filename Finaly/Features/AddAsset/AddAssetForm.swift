import Foundation

nonisolated struct AddAssetForm: Equatable, Sendable {
    var kind: AssetKind = .stock
    var name: String = ""
    var ticker: String = ""
    var quantity: Decimal = 0
    var costBasis: Decimal = 0
    var currencyCode: String

    init(defaultCurrency: String = "EUR") {
        self.currencyCode = Self.isValid(currencyCode: defaultCurrency) ? defaultCurrency : "EUR"
    }

    enum ValidationError: Error, Equatable {
        case nameEmpty
        case quantityNonPositive
        case costBasisNegative
        case currencyInvalid
    }

    func validated() -> Result<ValidatedAsset, ValidationError> {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return .failure(.nameEmpty) }
        let effectiveQuantity = kind.forcesSingleQuantity ? 1 : quantity
        guard effectiveQuantity > 0 else { return .failure(.quantityNonPositive) }
        guard costBasis >= 0 else { return .failure(.costBasisNegative) }
        guard Self.isValid(currencyCode: currencyCode) else { return .failure(.currencyInvalid) }

        return .success(
            ValidatedAsset(
                name: trimmedName,
                kind: kind,
                ticker: sanitizedTicker,
                quantity: effectiveQuantity,
                costBasis: costBasis,
                currencyCode: currencyCode
            )
        )
    }

    var isSubmittable: Bool {
        if case .success = validated() { return true }
        return false
    }

    private var sanitizedTicker: String? {
        guard kind.supportsTicker else { return nil }
        let cleaned = ticker
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        return cleaned.isEmpty ? nil : cleaned
    }

    private static let validCurrencies: Set<String> = Set(
        Locale.Currency.isoCurrencies.map(\.identifier)
    )

    static func isValid(currencyCode code: String) -> Bool {
        validCurrencies.contains(code)
    }
}

nonisolated struct ValidatedAsset: Equatable, Sendable {
    let name: String
    let kind: AssetKind
    let ticker: String?
    let quantity: Decimal
    let costBasis: Decimal
    let currencyCode: String
}
