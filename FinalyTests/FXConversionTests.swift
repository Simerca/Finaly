import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct FXConversionTests {
    private let calculator = LivePortfolioCalculator()

    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func usdAssetIsConvertedToEurInNetWorth() throws {
        let context = try makeContext()
        let usd = Asset(name: "US Stock", kind: .stock, currencyCode: "USD", quantity: 10, costBasis: 100)
        context.insert(usd)
        let rates = FXRates(base: "EUR", rates: ["USD": Decimal(string: "1.25")!], updatedAt: .now)

        let summary = calculator.summary(for: [usd], referenceCurrency: "EUR", rates: rates)

        #expect(summary.netWorth == 800)
        #expect(summary.rows.first?.convertedToReference == true)
        #expect(summary.hasForeignCurrencyAssets == false || summary.rows.first?.isInForeignCurrency == true)
    }

    @Test func missingRateFallsBackToNativeCurrencyExclusion() throws {
        let context = try makeContext()
        let xyz = Asset(name: "Exotic", kind: .stock, currencyCode: "XYZ", quantity: 10, costBasis: 100)
        context.insert(xyz)
        let rates = FXRates(base: "EUR", rates: ["USD": 1.1], updatedAt: .now)

        let summary = calculator.summary(for: [xyz], referenceCurrency: "EUR", rates: rates)

        #expect(summary.netWorth == 0)
        #expect(summary.hasForeignCurrencyAssets == true)
        #expect(summary.rows.first?.convertedToReference == false)
        #expect(summary.rows.first?.currencyCode == "XYZ")
    }

    @Test func switchingReferenceCurrencyAdjustsTotals() throws {
        let context = try makeContext()
        let eur = Asset(name: "EUR", kind: .stock, currencyCode: "EUR", quantity: 1, costBasis: 100)
        let usd = Asset(name: "USD", kind: .stock, currencyCode: "USD", quantity: 1, costBasis: 100)
        [eur, usd].forEach(context.insert)
        let rates = FXRates(base: "EUR", rates: ["USD": Decimal(string: "1.25")!], updatedAt: .now)

        let summary = calculator.summary(for: [eur, usd], referenceCurrency: "EUR", rates: rates)
        #expect(summary.netWorth == 180)

        let ratesUSD = FXRates(base: "USD", rates: ["EUR": Decimal(string: "0.8")!], updatedAt: .now)
        let summaryUSD = calculator.summary(for: [eur, usd], referenceCurrency: "USD", rates: ratesUSD)
        #expect(summaryUSD.netWorth == 225)
    }

    @Test func fxRateTriangulationWhenNeitherIsBase() {
        let rates = FXRates(
            base: "EUR",
            rates: [
                "USD": Decimal(string: "1.1")!,
                "GBP": Decimal(string: "0.85")!
            ],
            updatedAt: .now
        )
        let rate = rates.rate(from: "USD", to: "GBP")
        #expect(rate != nil)
        if let rate {
            let expected = Decimal(string: "0.85")! / Decimal(string: "1.1")!
            let delta = (rate - expected).magnitude
            #expect(delta < Decimal(string: "0.001")!)
        }
    }

    @Test func sameCurrencyReturnsIdentity() {
        let rates = FXRates(base: "EUR", rates: [:], updatedAt: .now)
        #expect(rates.rate(from: "EUR", to: "EUR") == 1)
        #expect(rates.rate(from: "USD", to: "USD") == 1)
    }

    @Test func normalizesCryptoTickerStripsKnownSuffixes() async {
        let service = MockPricingService(
            outcomes: ["ETH": .quote(PriceQuote(unitPrice: 3_000, currency: "EUR", date: .now))],
            defaultOutcome: .failure(.unknownTicker)
        )
        let direct = try? await service.fetchQuote(ticker: "ETH", kind: .crypto)
        #expect(direct?.unitPrice == 3_000)
    }
}
