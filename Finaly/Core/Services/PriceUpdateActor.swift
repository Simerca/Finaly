import Foundation
import OSLog
import SwiftData

@ModelActor
actor PriceUpdateActor {
    nonisolated struct RefreshReport: Sendable, Equatable {
        let successes: Int
        let failures: Int
        let skipped: Int

        var total: Int { successes + failures + skipped }
    }

    func refreshPrices(
        for identifiers: [PersistentIdentifier],
        using service: PricingService
    ) async -> RefreshReport {
        var successes = 0
        var failures = 0
        var skipped = 0

        var cryptoAssets: [(id: PersistentIdentifier, asset: Asset, ticker: String)] = []
        var otherAssets: [(id: PersistentIdentifier, asset: Asset, ticker: String)] = []

        for id in identifiers {
            guard let asset = self[id, as: Asset.self] else {
                skipped += 1
                continue
            }
            guard asset.kind.supportsTicker,
                  let ticker = asset.ticker,
                  !ticker.isEmpty else {
                skipped += 1
                continue
            }
            if asset.kind == .crypto {
                cryptoAssets.append((id, asset, ticker))
            } else {
                otherAssets.append((id, asset, ticker))
            }
        }

        if !cryptoAssets.isEmpty {
            do {
                let tickers = cryptoAssets.map(\.ticker)
                let quotes = try await service.fetchCryptoQuotes(tickers: tickers)
                for entry in cryptoAssets {
                    if let quote = quotes[entry.ticker.uppercased()] {
                        let snapshot = PriceSnapshot(
                            date: quote.date,
                            unitPrice: quote.unitPrice,
                            currencyCode: quote.currency
                        )
                        snapshot.asset = entry.asset
                        modelContext.insert(snapshot)
                        successes += 1
                    } else {
                        AppLogger.pricing.debug("No quote for crypto ticker \(entry.ticker, privacy: .public)")
                        failures += 1
                    }
                }
            } catch {
                AppLogger.pricing.error("Batch crypto fetch failed: \(error.localizedDescription, privacy: .public)")
                failures += cryptoAssets.count
            }
        }

        for entry in otherAssets {
            do {
                let quote = try await service.fetchQuote(ticker: entry.ticker, kind: entry.asset.kind)
                let snapshot = PriceSnapshot(
                    date: quote.date,
                    unitPrice: quote.unitPrice,
                    currencyCode: quote.currency
                )
                snapshot.asset = entry.asset
                modelContext.insert(snapshot)
                successes += 1
            } catch {
                AppLogger.pricing.error("Fetch failed for \(entry.ticker, privacy: .public): \(error.localizedDescription, privacy: .public)")
                failures += 1
            }
        }

        if successes > 0 {
            do {
                try modelContext.save()
            } catch {
                AppLogger.pricing.error("Save failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        return RefreshReport(successes: successes, failures: failures, skipped: skipped)
    }
}
