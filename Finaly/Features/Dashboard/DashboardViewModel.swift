import Foundation
import Observation
import SwiftData

@Observable
final class DashboardViewModel {
    private(set) var summary: PortfolioSummary = .empty
    private(set) var evolutionPoints: [SparklinePoint] = []
    var evolutionRange: ChartRange = .max
    private(set) var lastRefreshAt: Date?
    private(set) var fxRates: FXRates?

    private let calculator: PortfolioCalculating
    private let fxService: FXService
    var referenceCurrency: String

    init(
        calculator: PortfolioCalculating = LivePortfolioCalculator(),
        fxService: FXService = LiveFXService(),
        referenceCurrency: String = CurrencyPreference.stored
    ) {
        self.calculator = calculator
        self.fxService = fxService
        self.referenceCurrency = referenceCurrency
    }

    func refresh(from assets: [Asset]) {
        summary = calculator.summary(
            for: assets,
            referenceCurrency: referenceCurrency,
            rates: fxRates
        )
        recomputeEvolution(from: assets)
    }

    func updateRange(_ range: ChartRange, assets: [Asset]) {
        evolutionRange = range
        recomputeEvolution(from: assets)
    }

    func updateReferenceCurrency(_ code: String, assets: [Asset]) async {
        let normalized = code.uppercased()
        guard normalized != referenceCurrency else { return }
        referenceCurrency = normalized
        await reloadFXRates()
        refresh(from: assets)
    }

    func reloadFXRates() async {
        do {
            fxRates = try await fxService.fetchRates(base: referenceCurrency)
        } catch {
            fxRates = nil
        }
    }

    private func recomputeEvolution(from assets: [Asset]) {
        evolutionPoints = calculator.evolution(
            for: assets,
            referenceCurrency: referenceCurrency,
            rates: fxRates,
            since: evolutionRange.startDate()
        )
    }

    func refreshPrices(
        assetIDs: [PersistentIdentifier],
        container: ModelContainer,
        service: PricingService = LivePricingService()
    ) async {
        await reloadFXRates()
        let actor = PriceUpdateActor(modelContainer: container)
        _ = await actor.refreshPrices(for: assetIDs, using: service)
        lastRefreshAt = .now
    }

    var isEmpty: Bool { summary.rows.isEmpty }
}
