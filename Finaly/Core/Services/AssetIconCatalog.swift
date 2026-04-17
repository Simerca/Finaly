import SwiftUI

nonisolated struct MonogramFallback: Sendable, Equatable {
    let text: String
    let tint: Color
}

nonisolated enum AssetIconResource: Sendable, Equatable {
    case systemSymbol(name: String, tint: Color)
    case remote(url: URL, fallback: MonogramFallback)
    case monogram(text: String, tint: Color)
}

nonisolated enum AssetIconCatalog {
    static func resource(for ticker: String?, kind: AssetKind) -> AssetIconResource? {
        guard let trimmed = ticker?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
              !trimmed.isEmpty else { return nil }

        if let stock = stockResource(for: trimmed) { return stock }
        if kind == .crypto, let crypto = cryptoResource(for: trimmed) { return crypto }
        return nil
    }

    private static func stockResource(for ticker: String) -> AssetIconResource? {
        if ticker == "AAPL" {
            return .systemSymbol(name: "apple.logo", tint: BrandColor.apple)
        }
        guard let entry = stockDomains[ticker] else { return nil }
        let escaped = ticker.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? ticker
        guard let url = URL(string: "https://financialmodelingprep.com/image-stock/\(escaped).png") else { return nil }
        return .remote(
            url: url,
            fallback: MonogramFallback(text: String(ticker.prefix(1)), tint: entry.tint)
        )
    }

    private static func cryptoResource(for ticker: String) -> AssetIconResource? {
        guard let entry = cryptoSlugs[ticker] else { return nil }
        let slug = entry.slug
        let url = URL(string: "https://cdn.jsdelivr.net/gh/atomiclabs/cryptocurrency-icons@1.0.0/128/color/\(slug).png")!
        return .remote(
            url: url,
            fallback: MonogramFallback(text: entry.monogram, tint: entry.tint)
        )
    }

    nonisolated struct StockEntry: Sendable, Equatable {
        let domain: String
        let tint: Color
    }

    nonisolated struct CryptoEntry: Sendable, Equatable {
        let slug: String
        let monogram: String
        let tint: Color
    }

    static let stockDomains: [String: StockEntry] = [
        "MSFT": StockEntry(domain: "microsoft.com", tint: BrandColor.microsoft),
        "GOOGL": StockEntry(domain: "google.com", tint: BrandColor.google),
        "GOOG": StockEntry(domain: "google.com", tint: BrandColor.google),
        "AMZN": StockEntry(domain: "amazon.com", tint: BrandColor.amazon),
        "TSLA": StockEntry(domain: "tesla.com", tint: BrandColor.tesla),
        "META": StockEntry(domain: "meta.com", tint: BrandColor.meta),
        "NVDA": StockEntry(domain: "nvidia.com", tint: BrandColor.nvidia),
        "NFLX": StockEntry(domain: "netflix.com", tint: BrandColor.netflix),
        "V": StockEntry(domain: "visa.com", tint: BrandColor.visa),
        "MA": StockEntry(domain: "mastercard.com", tint: BrandColor.mastercard),
        "BRK.A": StockEntry(domain: "berkshirehathaway.com", tint: BrandColor.berkshire),
        "BRK.B": StockEntry(domain: "berkshirehathaway.com", tint: BrandColor.berkshire),
        "JPM": StockEntry(domain: "jpmorganchase.com", tint: BrandColor.jpmorgan),
        "DIS": StockEntry(domain: "disney.com", tint: BrandColor.disney),
        "SPOT": StockEntry(domain: "spotify.com", tint: BrandColor.spotify),
        "ADBE": StockEntry(domain: "adobe.com", tint: BrandColor.adobe),
        "CRM": StockEntry(domain: "salesforce.com", tint: BrandColor.salesforce),
        "ORCL": StockEntry(domain: "oracle.com", tint: BrandColor.oracle),
        "INTC": StockEntry(domain: "intel.com", tint: BrandColor.intel),
        "AMD": StockEntry(domain: "amd.com", tint: BrandColor.amd),
        "PYPL": StockEntry(domain: "paypal.com", tint: BrandColor.microsoft),
        "SHOP": StockEntry(domain: "shopify.com", tint: BrandColor.spotify),
        "SQ": StockEntry(domain: "block.xyz", tint: BrandColor.apple),
        "UBER": StockEntry(domain: "uber.com", tint: BrandColor.apple),
        "ABNB": StockEntry(domain: "airbnb.com", tint: BrandColor.netflix),
        "LVMH.PA": StockEntry(domain: "lvmh.com", tint: BrandColor.apple),
        "MC.PA": StockEntry(domain: "lvmh.com", tint: BrandColor.apple),
        "OR.PA": StockEntry(domain: "loreal.com", tint: BrandColor.netflix),
        "SAN.PA": StockEntry(domain: "sanofi.com", tint: BrandColor.microsoft),
        "AIR.PA": StockEntry(domain: "airbus.com", tint: BrandColor.microsoft),
        "BNP.PA": StockEntry(domain: "bnpparibas.com", tint: BrandColor.jpmorgan)
    ]

    static let cryptoSlugs: [String: CryptoEntry] = [
        "BTC": CryptoEntry(slug: "btc", monogram: "₿", tint: BrandColor.bitcoin),
        "ETH": CryptoEntry(slug: "eth", monogram: "Ξ", tint: BrandColor.ethereum),
        "SOL": CryptoEntry(slug: "sol", monogram: "◎", tint: BrandColor.solana),
        "ADA": CryptoEntry(slug: "ada", monogram: "A", tint: BrandColor.cardano),
        "DOGE": CryptoEntry(slug: "doge", monogram: "Ð", tint: BrandColor.dogecoin),
        "DOT": CryptoEntry(slug: "dot", monogram: "●", tint: BrandColor.polkadot),
        "LINK": CryptoEntry(slug: "link", monogram: "L", tint: BrandColor.chainlink),
        "XRP": CryptoEntry(slug: "xrp", monogram: "X", tint: BrandColor.ripple),
        "AVAX": CryptoEntry(slug: "avax", monogram: "A", tint: BrandColor.avalanche),
        "MATIC": CryptoEntry(slug: "matic", monogram: "M", tint: BrandColor.polygon),
        "POL": CryptoEntry(slug: "matic", monogram: "M", tint: BrandColor.polygon),
        "LTC": CryptoEntry(slug: "ltc", monogram: "Ł", tint: BrandColor.litecoin),
        "UNI": CryptoEntry(slug: "uni", monogram: "U", tint: BrandColor.uniswap),
        "NEAR": CryptoEntry(slug: "near", monogram: "N", tint: BrandColor.near),
        "BCH": CryptoEntry(slug: "bch", monogram: "B", tint: BrandColor.bitcoin),
        "ATOM": CryptoEntry(slug: "atom", monogram: "A", tint: BrandColor.ethereum),
        "XLM": CryptoEntry(slug: "xlm", monogram: "X", tint: BrandColor.chainlink),
        "ALGO": CryptoEntry(slug: "algo", monogram: "A", tint: BrandColor.ripple)
    ]
}
