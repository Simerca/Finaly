import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct AssetModelTests {
    private func makeContainer() throws -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
    }

    @Test func persistsAndFetchesAssetRoundTrip() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let asset = Asset(
            name: "Apple",
            ticker: "AAPL",
            kind: .stock,
            quantity: 10,
            costBasis: 150
        )
        context.insert(asset)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.count == 1)
        #expect(fetched.first?.ticker == "AAPL")
        #expect(fetched.first?.kind == .stock)
    }

    @Test func deletingAssetCascadesToSnapshots() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let asset = Asset(name: "Apple", kind: .stock, quantity: 10, costBasis: 150)
        context.insert(asset)
        let snapshot = PriceSnapshot(unitPrice: 180, asset: asset)
        context.insert(snapshot)
        try context.save()

        context.delete(asset)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<PriceSnapshot>())
        #expect(remaining.isEmpty)
    }

    @Test func assetIdIsStableAcrossFetches() throws {
        let container = try makeContainer()
        let context = ModelContext(container)
        let id = UUID()
        context.insert(Asset(id: id, name: "A", kind: .other, quantity: 1, costBasis: 1))
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.first?.id == id)
    }

    @Test func kindAccessorRoundTrips() {
        let asset = Asset(name: "A", kind: .crypto, quantity: 1, costBasis: 1)
        #expect(asset.kind == .crypto)
        asset.kind = .etf
        #expect(asset.kindRaw == "etf")
    }
}
