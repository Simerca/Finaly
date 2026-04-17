import Foundation

nonisolated struct LiveTickerSearchService: TickerSearchService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func search(query: String, kinds: Set<AssetKind>) async throws -> [TickerSearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        async let yahoo = kinds.contains(where: { $0 == .stock || $0 == .etf })
            ? (try? yahooSearch(query: trimmed)) ?? []
            : []
        async let coingecko = kinds.contains(.crypto)
            ? (try? coinGeckoSearch(query: trimmed)) ?? []
            : []

        let results = await yahoo + coingecko
        return Array(results.prefix(8))
    }

    private func yahooSearch(query: String) async throws -> [TickerSearchResult] {
        var components = URLComponents(string: "https://query2.finance.yahoo.com/v1/finance/search")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "quotesCount", value: "10"),
            URLQueryItem(name: "newsCount", value: "0")
        ]
        guard let url = components.url else { return [] }
        let data = try await fetch(url)
        let decoded = try JSONDecoder().decode(YahooSearchResponse.self, from: data)
        return (decoded.quotes ?? []).compactMap(Self.mapYahoo)
    }

    private func coinGeckoSearch(query: String) async throws -> [TickerSearchResult] {
        var components = URLComponents(string: "https://api.coingecko.com/api/v3/search")!
        components.queryItems = [URLQueryItem(name: "query", value: query)]
        guard let url = components.url else { return [] }
        let data = try await fetch(url)
        let decoded = try JSONDecoder().decode(CoinGeckoSearchResponse.self, from: data)
        return decoded.coins.prefix(5).compactMap { coin in
            TickerSearchResult(
                ticker: coin.symbol.uppercased(),
                name: coin.name,
                kind: .crypto,
                currencyCode: nil
            )
        }
    }

    private func fetch(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 4)
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw PricingError.network
        }
        return data
    }

    private static func mapYahoo(_ quote: YahooQuote) -> TickerSearchResult? {
        guard let symbol = quote.symbol, !symbol.isEmpty else { return nil }
        let kind: AssetKind
        switch quote.quoteType?.uppercased() {
        case "EQUITY", "STOCK": kind = .stock
        case "ETF", "MUTUALFUND": kind = .etf
        case "CRYPTOCURRENCY":
            // CoinGecko handles crypto with clean tickers. Yahoo returns "ETH-USD"
            // which is incompatible with our CoinGecko lookup.
            return nil
        default: return nil
        }
        let displayName = quote.longname ?? quote.shortname ?? symbol
        return TickerSearchResult(
            ticker: symbol,
            name: displayName,
            kind: kind,
            currencyCode: nil
        )
    }
}

private nonisolated struct YahooSearchResponse: Decodable {
    let quotes: [YahooQuote]?
}

private nonisolated struct YahooQuote: Decodable {
    let symbol: String?
    let shortname: String?
    let longname: String?
    let quoteType: String?
}

private nonisolated struct CoinGeckoSearchResponse: Decodable {
    let coins: [CoinGeckoCoin]
}

private nonisolated struct CoinGeckoCoin: Decodable {
    let id: String
    let name: String
    let symbol: String
}
