import Foundation

nonisolated struct ExportableAsset: Codable, Sendable, Equatable {
    let id: UUID
    let name: String
    let ticker: String?
    let kind: String
    let currencyCode: String
    let quantity: Decimal
    let costBasis: Decimal
    let tags: [String]
    let createdAt: Date
    let updatedAt: Date
    let snapshots: [ExportableSnapshot]

    nonisolated struct ExportableSnapshot: Codable, Sendable, Equatable {
        let date: Date
        let unitPrice: Decimal
    }

    init(asset: Asset) {
        self.id = asset.id
        self.name = asset.name
        self.ticker = asset.ticker
        self.kind = asset.kind.rawValue
        self.currencyCode = asset.currencyCode
        self.quantity = asset.quantity
        self.costBasis = asset.costBasis
        self.tags = asset.tags
        self.createdAt = asset.createdAt
        self.updatedAt = asset.updatedAt
        self.snapshots = asset.snapshots
            .sorted { $0.date < $1.date }
            .map { ExportableSnapshot(date: $0.date, unitPrice: $0.unitPrice) }
    }
}
