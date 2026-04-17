import Foundation

nonisolated struct MockTickerSearchService: TickerSearchService {
    private let catalog: [TickerSearchResult]
    private let delay: Duration?
    private let error: PricingError?

    init(
        catalog: [TickerSearchResult] = MockTickerSearchService.defaultCatalog,
        delay: Duration? = nil,
        error: PricingError? = nil
    ) {
        self.catalog = catalog
        self.delay = delay
        self.error = error
    }

    func search(query: String, kinds: Set<AssetKind>) async throws -> [TickerSearchResult] {
        if let delay { try? await Task.sleep(for: delay) }
        if let error { throw error }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        let lower = trimmed.lowercased()
        return catalog
            .filter { kinds.contains($0.kind) }
            .filter {
                $0.ticker.lowercased().contains(lower) ||
                $0.name.lowercased().contains(lower)
            }
            .prefix(8)
            .map { $0 }
    }

    static let defaultCatalog: [TickerSearchResult] = [
        TickerSearchResult(ticker: "AAPL", name: "Apple Inc.", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "MSFT", name: "Microsoft Corporation", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "GOOGL", name: "Alphabet Inc. Class A", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "AMZN", name: "Amazon.com Inc.", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "TSLA", name: "Tesla Inc.", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "META", name: "Meta Platforms Inc.", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "NVDA", name: "NVIDIA Corporation", kind: .stock, currencyCode: "USD"),
        TickerSearchResult(ticker: "VWRL.L", name: "Vanguard FTSE All-World UCITS ETF", kind: .etf, currencyCode: "GBP"),
        TickerSearchResult(ticker: "BTC", name: "Bitcoin", kind: .crypto, currencyCode: nil),
        TickerSearchResult(ticker: "ETH", name: "Ethereum", kind: .crypto, currencyCode: nil),
        TickerSearchResult(ticker: "SOL", name: "Solana", kind: .crypto, currencyCode: nil),
        TickerSearchResult(ticker: "DOGE", name: "Dogecoin", kind: .crypto, currencyCode: nil)
    ]
}
