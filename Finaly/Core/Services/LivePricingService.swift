import Foundation

nonisolated struct LivePricingService: PricingService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchQuote(ticker: String, kind: AssetKind) async throws -> PriceQuote {
        let trimmed = ticker.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw PricingError.missingTicker }

        switch kind {
        case .stock, .etf:
            return try await fetchYahoo(ticker: trimmed)
        case .crypto:
            return try await fetchCoinGecko(ticker: trimmed)
        case .realEstate, .cash, .other:
            throw PricingError.unsupportedKind
        }
    }

    private func fetchYahoo(ticker: String) async throws -> PriceQuote {
        guard let url = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(ticker)?interval=1d&range=1d") else {
            throw PricingError.unknownTicker
        }
        let data = try await get(url)
        let decoded = try decode(YahooResponse.self, from: data)
        guard let result = decoded.chart.result?.first,
              let price = result.meta.regularMarketPrice else {
            throw PricingError.unknownTicker
        }
        let currency = result.meta.currency ?? "USD"
        let date = Date(timeIntervalSince1970: TimeInterval(result.meta.regularMarketTime ?? Int(Date.now.timeIntervalSince1970)))
        return PriceQuote(unitPrice: Decimal(price), currency: currency.uppercased(), date: date)
    }

    private func fetchCoinGecko(ticker: String) async throws -> PriceQuote {
        let normalized = LivePricingService.normalizeCryptoTicker(ticker)
        let coinID = CoinGeckoIDMap.id(for: normalized)
        guard let url = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=\(coinID)&vs_currencies=eur") else {
            throw PricingError.unknownTicker
        }
        let data = try await get(url)
        let decoded = try decode([String: [String: Double]].self, from: data)
        guard let price = decoded[coinID]?["eur"] else { throw PricingError.unknownTicker }
        return PriceQuote(unitPrice: Decimal(price), currency: "EUR", date: .now)
    }

    func fetchCryptoQuotes(tickers: [String]) async throws -> [String: PriceQuote] {
        let normalized = Dictionary(uniqueKeysWithValues: tickers.map {
            ($0.uppercased(), LivePricingService.normalizeCryptoTicker($0))
        })
        let ids = normalized.values.map { CoinGeckoIDMap.id(for: $0) }
        let idList = Array(Set(ids)).joined(separator: ",")
        guard !idList.isEmpty,
              let url = URL(string: "https://api.coingecko.com/api/v3/simple/price?ids=\(idList)&vs_currencies=eur") else {
            return [:]
        }
        let data = try await get(url)
        let decoded = try decode([String: [String: Double]].self, from: data)
        let now = Date.now

        var result: [String: PriceQuote] = [:]
        for (originalTicker, normalizedTicker) in normalized {
            let coinID = CoinGeckoIDMap.id(for: normalizedTicker)
            if let price = decoded[coinID]?["eur"] {
                result[originalTicker] = PriceQuote(unitPrice: Decimal(price), currency: "EUR", date: now)
            }
        }
        return result
    }

    private static func normalizeCryptoTicker(_ ticker: String) -> String {
        let upper = ticker.uppercased()
        for suffix in ["-USD", "-EUR", "-USDT", "-USDC", "-GBP"] where upper.hasSuffix(suffix) {
            return String(upper.dropLast(suffix.count))
        }
        return upper
    }

    private func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 4)
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw PricingError.network }
            switch http.statusCode {
            case 200..<300: return data
            case 429: throw PricingError.rateLimited
            case 404: throw PricingError.unknownTicker
            default: throw PricingError.network
            }
        } catch let error as PricingError {
            throw error
        } catch let urlError as URLError where urlError.code == .timedOut {
            throw PricingError.timeout
        } catch {
            throw PricingError.network
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw PricingError.decoding
        }
    }
}

private nonisolated struct YahooResponse: Decodable {
    let chart: YahooChart
}

private nonisolated struct YahooChart: Decodable {
    let result: [YahooResult]?
}

private nonisolated struct YahooResult: Decodable {
    let meta: YahooMeta
}

private nonisolated struct YahooMeta: Decodable {
    let regularMarketPrice: Double?
    let currency: String?
    let regularMarketTime: Int?
}

private nonisolated enum CoinGeckoIDMap {
    private static let table: [String: String] = [
        "BTC": "bitcoin", "ETH": "ethereum", "SOL": "solana",
        "ADA": "cardano", "DOT": "polkadot", "XRP": "ripple",
        "DOGE": "dogecoin", "AVAX": "avalanche-2",
        "MATIC": "matic-network", "POL": "matic-network",
        "LINK": "chainlink", "LTC": "litecoin", "BCH": "bitcoin-cash",
        "UNI": "uniswap", "ATOM": "cosmos", "NEAR": "near",
        "TAO": "bittensor", "SUI": "sui", "APT": "aptos",
        "ARB": "arbitrum", "OP": "optimism", "INJ": "injective-protocol",
        "RUNE": "thorchain", "TIA": "celestia", "SEI": "sei-network",
        "TON": "the-open-network", "TRX": "tron", "ALGO": "algorand",
        "XLM": "stellar", "BNB": "binancecoin", "HBAR": "hedera-hashgraph",
        "FIL": "filecoin", "AAVE": "aave", "CRO": "crypto-com-chain",
        "SHIB": "shiba-inu", "PEPE": "pepe", "ICP": "internet-computer",
        "VET": "vechain", "FTM": "fantom", "GRT": "the-graph"
    ]

    static func id(for ticker: String) -> String {
        table[ticker.uppercased()] ?? ticker.lowercased()
    }
}
