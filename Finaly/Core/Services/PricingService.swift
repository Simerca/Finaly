import Foundation

nonisolated struct PriceQuote: Sendable, Equatable {
    let unitPrice: Decimal
    let currency: String
    let date: Date
}

nonisolated enum PricingError: Error, Sendable, Equatable {
    case unsupportedKind
    case missingTicker
    case unknownTicker
    case network
    case decoding
    case rateLimited
    case timeout
}

nonisolated protocol PricingService: Sendable {
    func fetchQuote(ticker: String, kind: AssetKind) async throws -> PriceQuote
    func fetchCryptoQuotes(tickers: [String]) async throws -> [String: PriceQuote]
}

extension PricingService {
    func fetchCryptoQuotes(tickers: [String]) async throws -> [String: PriceQuote] {
        var result: [String: PriceQuote] = [:]
        for ticker in tickers {
            if let quote = try? await fetchQuote(ticker: ticker, kind: .crypto) {
                result[ticker.uppercased()] = quote
            }
        }
        return result
    }
}
