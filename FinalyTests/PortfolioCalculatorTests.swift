import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct PortfolioCalculatorTests {
    private let calculator = LivePortfolioCalculator()

    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func netWorthIsZeroWhenNoAssets() {
        let summary = calculator.summary(for: [], referenceCurrency: "EUR")
        #expect(summary == .empty)
    }

    @Test func netWorthFallsBackToCostBasisWhenNoSnapshot() throws {
        let context = try makeContext()
        let asset = Asset(name: "Action A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.netWorth == 1_000)
        #expect(summary.rows.first?.currentValue == 1_000)
    }

    @Test func netWorthUsesLatestSnapshotPrice() throws {
        let context = try makeContext()
        let asset = Asset(name: "ETF World", kind: .etf, quantity: 5, costBasis: 80)
        context.insert(asset)
        let now = Date.now
        context.insert(PriceSnapshot(date: now.addingTimeInterval(-86_400), unitPrice: 90, asset: asset))
        context.insert(PriceSnapshot(date: now, unitPrice: 120, asset: asset))

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.netWorth == 600)
    }

    @Test func allocationGroupsByKindAndSharesSumToOne() throws {
        let context = try makeContext()
        let stock = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        let etf = Asset(name: "B", kind: .etf, quantity: 10, costBasis: 50)
        let cash = Asset(name: "C", kind: .cash, quantity: 1, costBasis: 500)
        [stock, etf, cash].forEach(context.insert)

        let summary = calculator.summary(for: [stock, etf, cash], referenceCurrency: "EUR")

        #expect(summary.allocation.count == 3)
        let totalShare = summary.allocation.reduce(0) { $0 + $1.share }
        #expect(abs(totalShare - 1.0) < 0.001)
    }

    @Test func allocationExcludesZeroValueAssets() throws {
        let context = try makeContext()
        let real = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        let zero = Asset(name: "Empty", kind: .cash, quantity: 0, costBasis: 0)
        [real, zero].forEach(context.insert)

        let summary = calculator.summary(for: [real, zero], referenceCurrency: "EUR")

        #expect(summary.allocation.count == 1)
        #expect(summary.allocation.first?.kind == .stock)
    }

    @Test func rowsAreSortedByValueDescending() throws {
        let context = try makeContext()
        let small = Asset(name: "Small", kind: .stock, quantity: 1, costBasis: 10)
        let big = Asset(name: "Big", kind: .etf, quantity: 10, costBasis: 200)
        let mid = Asset(name: "Mid", kind: .cash, quantity: 1, costBasis: 500)
        [small, big, mid].forEach(context.insert)

        let summary = calculator.summary(for: [small, big, mid], referenceCurrency: "EUR")

        #expect(summary.rows.map(\.name) == ["Big", "Mid", "Small"])
    }

    @Test func foreignCurrencyAssetsAreExcludedFromNetWorthButListed() throws {
        let context = try makeContext()
        let eur = Asset(name: "EUR", kind: .stock, currencyCode: "EUR", quantity: 10, costBasis: 100)
        let usd = Asset(name: "USD", kind: .stock, currencyCode: "USD", quantity: 10, costBasis: 100)
        [eur, usd].forEach(context.insert)

        let summary = calculator.summary(for: [eur, usd], referenceCurrency: "EUR")

        #expect(summary.netWorth == 1_000)
        #expect(summary.rows.count == 2)
        #expect(summary.hasForeignCurrencyAssets == true)
        #expect(summary.rows.contains { $0.name == "USD" && $0.isInForeignCurrency })
        #expect(summary.allocation.allSatisfy { $0.kind == .stock && $0.value == 1_000 })
    }

    @Test func singleAssetAllocationIsOneHundredPercent() throws {
        let context = try makeContext()
        let only = Asset(name: "Only", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(only)

        let summary = calculator.summary(for: [only], referenceCurrency: "EUR")

        #expect(summary.allocation.count == 1)
        #expect(abs((summary.allocation.first?.share ?? 0) - 1.0) < 0.0001)
    }

    @Test func decimalPrecisionIsPreservedInNetWorth() throws {
        let context = try makeContext()
        let a = Asset(name: "A", kind: .stock, quantity: 3, costBasis: Decimal(string: "0.10")!)
        let b = Asset(name: "B", kind: .stock, quantity: 3, costBasis: Decimal(string: "0.20")!)
        [a, b].forEach(context.insert)

        let summary = calculator.summary(for: [a, b], referenceCurrency: "EUR")

        #expect(summary.netWorth == Decimal(string: "0.90")!)
    }

    // MARK: - PnL

    @Test func pnlIsZeroWhenNoSnapshots() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.totalPnL == 0)
        #expect(summary.totalPnLPercent == 0)
        #expect(summary.rows.first?.pnl == 0)
    }

    @Test func computesPositivePnLWhenCurrentPriceAboveCostBasis() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 120, asset: asset))

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.totalPnL == 200)
        #expect(summary.totalInvested == 1_000)
        #expect(abs(summary.totalPnLPercent - 0.2) < 0.0001)
        #expect(summary.rows.first?.pnl == 200)
    }

    @Test func computesNegativePnLWhenCurrentPriceBelowCostBasis() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 80, asset: asset))

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.totalPnL == -200)
        #expect(summary.rows.first?.pnl == -200)
    }

    @Test func pnlPercentIsZeroWhenInvestedIsZero() throws {
        let context = try makeContext()
        let asset = Asset(name: "Gift", kind: .other, quantity: 1, costBasis: 0)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 500, asset: asset))

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.rows.first?.pnl == 500)
        #expect(summary.rows.first?.pnlPercent == 0)
    }

    @Test func totalPnLExcludesForeignCurrencyAssets() throws {
        let context = try makeContext()
        let eur = Asset(name: "EUR", kind: .stock, currencyCode: "EUR", quantity: 10, costBasis: 100)
        let usd = Asset(name: "USD", kind: .stock, currencyCode: "USD", quantity: 10, costBasis: 100)
        [eur, usd].forEach(context.insert)
        context.insert(PriceSnapshot(date: .now, unitPrice: 150, asset: eur))
        context.insert(PriceSnapshot(date: .now, unitPrice: 200, asset: usd))

        let summary = calculator.summary(for: [eur, usd], referenceCurrency: "EUR")

        #expect(summary.totalPnL == 500)
        #expect(summary.totalInvested == 1_000)
    }

    // MARK: - Sparkline

    @Test func sparklineIsEmptyWithZeroOrOneSnapshot() throws {
        let context = try makeContext()
        let noneAsset = Asset(name: "None", kind: .stock, quantity: 1, costBasis: 10)
        let oneAsset = Asset(name: "One", kind: .stock, quantity: 1, costBasis: 10)
        [noneAsset, oneAsset].forEach(context.insert)
        context.insert(PriceSnapshot(date: .now, unitPrice: 12, asset: oneAsset))

        let summary = calculator.summary(for: [noneAsset, oneAsset], referenceCurrency: "EUR")

        for row in summary.rows {
            #expect(row.sparkline.isEmpty)
        }
        #expect(summary.hasPriceHistory == false)
    }

    @Test func sparklinePointsAreOrderedByDate() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(PriceSnapshot(date: base.addingTimeInterval(86_400), unitPrice: 110, asset: asset))
        context.insert(PriceSnapshot(date: base, unitPrice: 100, asset: asset))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(172_800), unitPrice: 120, asset: asset))

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")
        let dates = summary.rows.first?.sparkline.map(\.date) ?? []

        #expect(dates == dates.sorted())
    }

    @Test func sparklineIsDecimatedBeyondMaxPoints() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        for i in 0..<100 {
            context.insert(
                PriceSnapshot(
                    date: base.addingTimeInterval(TimeInterval(i) * 86_400),
                    unitPrice: Decimal(100 + i),
                    asset: asset
                )
            )
        }
        let calc = LivePortfolioCalculator(maxSparklinePoints: 30)

        let summary = calc.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.rows.first?.sparkline.count == 30)
        #expect(summary.hasPriceHistory)
    }

    // MARK: - Evolution

    @Test func evolutionIsEmptyWithoutSnapshots() throws {
        let context = try makeContext()
        let a = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(a)

        let points = calculator.evolution(for: [a], referenceCurrency: "EUR", since: nil)
        #expect(points.isEmpty)
    }

    @Test func evolutionAggregatesAcrossAssetsOnCommonTimeline() throws {
        let context = try makeContext()
        let a = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        let b = Asset(name: "B", kind: .etf, quantity: 5, costBasis: 50)
        [a, b].forEach(context.insert)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(PriceSnapshot(date: base, unitPrice: 100, asset: a))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(86_400), unitPrice: 120, asset: a))
        context.insert(PriceSnapshot(date: base, unitPrice: 50, asset: b))

        let points = calculator.evolution(for: [a, b], referenceCurrency: "EUR", since: nil)

        #expect(points.count == 2)
        #expect(points.first?.value == 1_250)
        #expect(points.last?.value == 1_450)
    }

    @Test func evolutionExcludesForeignCurrencyAssets() throws {
        let context = try makeContext()
        let eur = Asset(name: "EUR", kind: .stock, currencyCode: "EUR", quantity: 10, costBasis: 100)
        let usd = Asset(name: "USD", kind: .stock, currencyCode: "USD", quantity: 10, costBasis: 100)
        [eur, usd].forEach(context.insert)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(PriceSnapshot(date: base, unitPrice: 110, asset: eur))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(86_400), unitPrice: 120, asset: eur))
        context.insert(PriceSnapshot(date: base, unitPrice: 200, asset: usd))

        let points = calculator.evolution(for: [eur, usd], referenceCurrency: "EUR", since: nil)

        #expect(points.count == 2)
        #expect(points.first?.value == 1_100)
        #expect(points.last?.value == 1_200)
    }

    @Test func evolutionRespectsStartDate() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(PriceSnapshot(date: base, unitPrice: 80, asset: asset))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(30 * 86_400), unitPrice: 120, asset: asset))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(60 * 86_400), unitPrice: 150, asset: asset))

        let filtered = calculator.evolution(
            for: [asset],
            referenceCurrency: "EUR",
            since: base.addingTimeInterval(20 * 86_400)
        )

        #expect(filtered.count == 2)
    }

    @Test func evolutionUsesLastKnownPriceBeforeEachTimestamp() throws {
        let context = try makeContext()
        let a = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        let b = Asset(name: "B", kind: .etf, quantity: 1, costBasis: 200)
        [a, b].forEach(context.insert)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        context.insert(PriceSnapshot(date: base, unitPrice: 110, asset: a))
        context.insert(PriceSnapshot(date: base.addingTimeInterval(86_400), unitPrice: 210, asset: b))

        let points = calculator.evolution(for: [a, b], referenceCurrency: "EUR", since: nil)

        #expect(points.count == 2)
        // At base: A=110, B=costBasis(200) → 310
        // At +1d: A=110 (last known), B=210 → 320
        #expect(points.first?.value == 310)
        #expect(points.last?.value == 320)
    }

    @Test func exposesInvestedAmountPerRow() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)

        let summary = calculator.summary(for: [asset], referenceCurrency: "EUR")

        #expect(summary.rows.first?.invested == 1_000)
        #expect(summary.totalInvested == 1_000)
    }
}
