import Foundation

nonisolated struct TickerSearchResult: Sendable, Equatable, Identifiable {
    let id: String
    let ticker: String
    let name: String
    let kind: AssetKind
    let currencyCode: String?

    init(ticker: String, name: String, kind: AssetKind, currencyCode: String? = nil) {
        self.id = "\(kind.rawValue):\(ticker)"
        self.ticker = ticker
        self.name = name
        self.kind = kind
        self.currencyCode = currencyCode
    }
}

nonisolated protocol TickerSearchService: Sendable {
    func search(query: String, kinds: Set<AssetKind>) async throws -> [TickerSearchResult]
}
