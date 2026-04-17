import Foundation

nonisolated struct MockPricingService: PricingService {
    enum Outcome: Sendable {
        case quote(PriceQuote)
        case failure(PricingError)
    }

    private let outcomes: [String: Outcome]
    private let defaultOutcome: Outcome

    init(
        outcomes: [String: Outcome] = [:],
        defaultOutcome: Outcome = .failure(.unknownTicker)
    ) {
        self.outcomes = outcomes
        self.defaultOutcome = defaultOutcome
    }

    func fetchQuote(ticker: String, kind: AssetKind) async throws -> PriceQuote {
        switch kind {
        case .realEstate, .cash, .other:
            throw PricingError.unsupportedKind
        case .stock, .etf, .crypto:
            break
        }
        let outcome = outcomes[ticker.uppercased()] ?? defaultOutcome
        switch outcome {
        case .quote(let quote): return quote
        case .failure(let error): throw error
        }
    }
}
