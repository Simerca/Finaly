import Foundation
import Testing
@testable import Finaly

struct AssetIconCatalogTests {
    @Test func returnsNilForNilTicker() {
        #expect(AssetIconCatalog.resource(for: nil, kind: .stock) == nil)
    }

    @Test func returnsNilForEmptyTicker() {
        #expect(AssetIconCatalog.resource(for: "", kind: .stock) == nil)
        #expect(AssetIconCatalog.resource(for: "   ", kind: .stock) == nil)
    }

    @Test func matchesCaseInsensitive() {
        let lower = AssetIconCatalog.resource(for: "msft", kind: .stock)
        let upper = AssetIconCatalog.resource(for: "MSFT", kind: .stock)
        #expect(lower != nil)
        #expect(lower == upper)
    }

    @Test func returnsSystemSymbolForAppleStock() {
        let resource = AssetIconCatalog.resource(for: "AAPL", kind: .stock)
        guard case .systemSymbol(let name, _) = resource else {
            Issue.record("Expected system symbol for Apple")
            return
        }
        #expect(name == "apple.logo")
    }

    @Test func returnsRemoteResourceForKnownStock() {
        let resource = AssetIconCatalog.resource(for: "MSFT", kind: .stock)
        guard case .remote(let url, let fallback) = resource else {
            Issue.record("Expected remote resource")
            return
        }
        #expect(url.absoluteString.contains("MSFT"))
        #expect(fallback.text == "M")
    }

    @Test func returnsRemoteResourceForBitcoin() {
        let resource = AssetIconCatalog.resource(for: "BTC", kind: .crypto)
        guard case .remote(let url, let fallback) = resource else {
            Issue.record("Expected remote resource for Bitcoin")
            return
        }
        #expect(url.absoluteString.contains("btc.png"))
        #expect(fallback.text == "₿")
    }

    @Test func returnsRemoteResourceForEthereum() {
        let resource = AssetIconCatalog.resource(for: "ETH", kind: .crypto)
        guard case .remote(_, let fallback) = resource else {
            Issue.record("Expected remote resource for Ethereum")
            return
        }
        #expect(fallback.text == "Ξ")
    }

    @Test func returnsNilForUnknownTicker() {
        #expect(AssetIconCatalog.resource(for: "ZZZZ", kind: .stock) == nil)
    }

    @Test func ignoresCryptoEntryWhenKindIsStock() {
        let resource = AssetIconCatalog.resource(for: "BTC", kind: .stock)
        #expect(resource == nil)
    }

    @Test func stockTickerMatchesRegardlessOfKind() {
        let resource = AssetIconCatalog.resource(for: "MSFT", kind: .other)
        #expect(resource != nil)
    }

    @Test func trimsAndMatchesWhitespacePaddedTicker() {
        let resource = AssetIconCatalog.resource(for: "  MSFT  ", kind: .stock)
        #expect(resource != nil)
    }

    @Test func urlSchemeIsHttpsForAllRemoteResources() {
        for ticker in ["MSFT", "TSLA", "META", "BTC", "ETH", "SOL"] {
            let kind: AssetKind = ["BTC", "ETH", "SOL"].contains(ticker) ? .crypto : .stock
            guard case .remote(let url, _) = AssetIconCatalog.resource(for: ticker, kind: kind) else {
                Issue.record("Expected remote for \(ticker)")
                continue
            }
            #expect(url.scheme == "https", "Expected HTTPS for \(ticker), got \(url.scheme ?? "nil")")
        }
    }
}
