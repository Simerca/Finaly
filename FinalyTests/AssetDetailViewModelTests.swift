import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct AssetDetailViewModelTests {
    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func stateMapsAssetFieldsWhenNoSnapshots() throws {
        let context = try makeContext()
        let asset = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
        context.insert(asset)

        let vm = AssetDetailViewModel(asset: asset)
        let state = vm.state

        #expect(state.name == "Apple")
        #expect(state.ticker == "AAPL")
        #expect(state.currentValue == 1_500)
        #expect(state.pnl == 0)
        #expect(state.hasHistory == false)
        #expect(state.points.isEmpty)
    }

    @Test func stateContainsSinglePointWhenOneSnapshot() throws {
        let context = try makeContext()
        let asset = Asset(name: "Apple", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 120, asset: asset))

        let vm = AssetDetailViewModel(asset: asset)
        let state = vm.state

        #expect(state.hasHistory == false)
        #expect(state.currentValue == 120)
        #expect(state.pnl == 20)
    }

    @Test func stateExposesFullCurveWithMultipleSnapshots() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        for i in 0..<5 {
            context.insert(PriceSnapshot(date: base.addingTimeInterval(Double(i) * 86_400),
                                         unitPrice: Decimal(100 + i * 5),
                                         asset: asset))
        }

        let vm = AssetDetailViewModel(asset: asset)
        vm.range = .max

        #expect(vm.state.points.count == 5)
        #expect(vm.state.hasHistory == true)
    }

    @Test func rangeFilterKeepsRecentSnapshotsOnly() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let now = Date.now
        context.insert(PriceSnapshot(date: now.addingTimeInterval(-400 * 86_400), unitPrice: 80, asset: asset))
        context.insert(PriceSnapshot(date: now.addingTimeInterval(-20 * 86_400), unitPrice: 110, asset: asset))
        context.insert(PriceSnapshot(date: now, unitPrice: 120, asset: asset))

        let vm = AssetDetailViewModel(asset: asset)
        vm.range = .month

        #expect(vm.state.points.count == 2)
    }

    @Test func rangeFallsBackWhenFilterEmpty() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 100)
        context.insert(asset)
        let ancient = Date.now.addingTimeInterval(-400 * 86_400)
        context.insert(PriceSnapshot(date: ancient, unitPrice: 80, asset: asset))
        context.insert(PriceSnapshot(date: ancient.addingTimeInterval(86_400), unitPrice: 85, asset: asset))

        let vm = AssetDetailViewModel(asset: asset)
        vm.range = .day

        #expect(vm.state.points.count == 2)
    }

    @Test func pnlIsConsistentWithPortfolioCalculator() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 140, asset: asset))

        let calc = LivePortfolioCalculator()
        let summary = calc.summary(for: [asset], referenceCurrency: "EUR")
        let vm = AssetDetailViewModel(asset: asset)

        #expect(summary.rows.first?.pnl == vm.state.pnl)
        #expect(summary.rows.first?.currentValue == vm.state.currentValue)
    }

    @Test func pnlMatchesPortfolioCalculatorWithFXConversion() throws {
        let context = try makeContext()
        let asset = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
        asset.currencyCode = "USD"
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 180, currencyCode: "USD", asset: asset))

        let rates = FXRates(base: "EUR", rates: ["USD": Decimal(string: "1.08")!], updatedAt: .now)
        let calc = LivePortfolioCalculator()
        let summary = calc.summary(for: [asset], referenceCurrency: "EUR", rates: rates)
        let vm = AssetDetailViewModel(asset: asset, referenceCurrency: "EUR", rates: rates)

        #expect(summary.rows.first?.pnl == vm.state.pnl)
        #expect(summary.rows.first?.currentValue == vm.state.currentValue)
        #expect(vm.state.currencyCode == "EUR")
    }
}
