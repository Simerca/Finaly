import Foundation

nonisolated struct FXRates: Sendable, Equatable {
    let base: String
    let rates: [String: Decimal]
    let updatedAt: Date

    /// Multiplier to convert from `from` to `to` currency.
    /// Uses the triangulation through base when neither is the base.
    func rate(from: String, to: String) -> Decimal? {
        let from = from.uppercased()
        let to = to.uppercased()
        if from == to { return 1 }
        if from == base, let direct = rates[to] { return direct }
        if to == base, let inverse = rates[from] { return Decimal(1) / inverse }
        guard let fromRate = rates[from], let toRate = rates[to], fromRate != 0 else { return nil }
        return toRate / fromRate
    }
}

nonisolated enum FXError: Error, Sendable, Equatable {
    case network
    case decoding
    case unsupported
}

nonisolated protocol FXService: Sendable {
    func fetchRates(base: String) async throws -> FXRates
}
