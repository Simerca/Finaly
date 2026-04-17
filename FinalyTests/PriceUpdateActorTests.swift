import Foundation
import SwiftData
import Testing
@testable import Finaly

struct PriceUpdateActorTests {
    @MainActor
    private func makeContainer() throws -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
    }

    @Test func insertsSnapshotForEachSuccessfulFetch() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let apple = await MainActor.run {
            let context = ModelContext(container)
            let asset = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
            context.insert(asset)
            try? context.save()
            return asset.persistentModelID
        }

        let service = MockPricingService(outcomes: [
            "AAPL": .quote(PriceQuote(unitPrice: 180, currency: "USD", date: .now))
        ])
        let actor = PriceUpdateActor(modelContainer: container)
        let report = await actor.refreshPrices(for: [apple], using: service)

        #expect(report.successes == 1)
        #expect(report.failures == 0)
        #expect(report.skipped == 0)

        let snapshotPrices: [Decimal] = try await MainActor.run {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PriceSnapshot>()).map(\.unitPrice)
        }
        #expect(snapshotPrices.count == 1)
        #expect(snapshotPrices.first == 180)
    }

    @Test func skipsRealEstateAndCashAndOther() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let ids = await MainActor.run { () -> [PersistentIdentifier] in
            let context = ModelContext(container)
            let house = Asset(name: "Maison", kind: .realEstate, quantity: 1, costBasis: 300_000)
            let cash = Asset(name: "Livret", kind: .cash, quantity: 1, costBasis: 5_000)
            let other = Asset(name: "Divers", kind: .other, quantity: 1, costBasis: 100)
            [house, cash, other].forEach(context.insert)
            try? context.save()
            return [house.persistentModelID, cash.persistentModelID, other.persistentModelID]
        }

        let actor = PriceUpdateActor(modelContainer: container)
        let report = await actor.refreshPrices(for: ids, using: MockPricingService())

        #expect(report.successes == 0)
        #expect(report.failures == 0)
        #expect(report.skipped == 3)

        let count: Int = try await MainActor.run {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PriceSnapshot>()).count
        }
        #expect(count == 0)
    }

    @Test func skipsAssetsWithoutTicker() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let id = await MainActor.run { () -> PersistentIdentifier in
            let context = ModelContext(container)
            let asset = Asset(name: "Private company", ticker: nil, kind: .stock, quantity: 10, costBasis: 50)
            context.insert(asset)
            try? context.save()
            return asset.persistentModelID
        }

        let actor = PriceUpdateActor(modelContainer: container)
        let report = await actor.refreshPrices(for: [id], using: MockPricingService())

        #expect(report.skipped == 1)
        #expect(report.successes == 0)
    }

    @Test func failureOnOneAssetDoesNotBlockOthers() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let ids = await MainActor.run { () -> [PersistentIdentifier] in
            let context = ModelContext(container)
            let good = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
            let bad = Asset(name: "Unknown", ticker: "XXXX", kind: .stock, quantity: 5, costBasis: 50)
            [good, bad].forEach(context.insert)
            try? context.save()
            return [good.persistentModelID, bad.persistentModelID]
        }

        let service = MockPricingService(
            outcomes: ["AAPL": .quote(PriceQuote(unitPrice: 180, currency: "USD", date: .now))],
            defaultOutcome: .failure(.unknownTicker)
        )
        let actor = PriceUpdateActor(modelContainer: container)
        let report = await actor.refreshPrices(for: ids, using: service)

        #expect(report.successes == 1)
        #expect(report.failures == 1)

        let count: Int = try await MainActor.run {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PriceSnapshot>()).count
        }
        #expect(count == 1)
    }

    @Test func handlesRateLimitErrorGracefully() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let id = await MainActor.run { () -> PersistentIdentifier in
            let context = ModelContext(container)
            let asset = Asset(name: "ETF", ticker: "VWRL", kind: .etf, quantity: 1, costBasis: 100)
            context.insert(asset)
            try? context.save()
            return asset.persistentModelID
        }

        let service = MockPricingService(defaultOutcome: .failure(.rateLimited))
        let actor = PriceUpdateActor(modelContainer: container)
        let report = await actor.refreshPrices(for: [id], using: service)

        #expect(report.failures == 1)
        #expect(report.successes == 0)
    }

    @Test func snapshotsAreVisibleFromMainActorAfterRefresh() async throws {
        let container = try await MainActor.run { try self.makeContainer() }
        let id = await MainActor.run { () -> PersistentIdentifier in
            let context = ModelContext(container)
            let asset = Asset(name: "ETF", ticker: "VWRL", kind: .etf, quantity: 5, costBasis: 80)
            context.insert(asset)
            try? context.save()
            return asset.persistentModelID
        }

        let service = MockPricingService(outcomes: [
            "VWRL": .quote(PriceQuote(unitPrice: 110, currency: "EUR", date: .now))
        ])
        let actor = PriceUpdateActor(modelContainer: container)
        _ = await actor.refreshPrices(for: [id], using: service)

        let prices: [Decimal] = try await MainActor.run {
            let context = ModelContext(container)
            return try context.fetch(FetchDescriptor<PriceSnapshot>()).map(\.unitPrice)
        }
        #expect(prices.count == 1)
        #expect(prices.first == 110)
    }
}

struct MockPricingServiceTests {
    @Test func returnsRegisteredQuote() async throws {
        let quote = PriceQuote(unitPrice: 100, currency: "EUR", date: .now)
        let service = MockPricingService(outcomes: ["AAPL": .quote(quote)])
        let fetched = try await service.fetchQuote(ticker: "AAPL", kind: .stock)
        #expect(fetched == quote)
    }

    @Test func throwsForUnregisteredTicker() async {
        let service = MockPricingService()
        await #expect(throws: PricingError.unknownTicker) {
            try await service.fetchQuote(ticker: "ZZZZ", kind: .stock)
        }
    }

    @Test func throwsUnsupportedKindForCash() async {
        let service = MockPricingService()
        await #expect(throws: PricingError.unsupportedKind) {
            try await service.fetchQuote(ticker: "EUR", kind: .cash)
        }
    }
}
