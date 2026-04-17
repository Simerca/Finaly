import Foundation
import SwiftData

@Model
final class Asset {
    #Unique<Asset>([\.id])

    var id: UUID
    var name: String
    var ticker: String?
    var kindRaw: String
    var currencyCode: String
    var quantity: Decimal
    var costBasis: Decimal
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \PriceSnapshot.asset)
    var snapshots: [PriceSnapshot] = []

    var kind: AssetKind {
        get { AssetKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        name: String,
        ticker: String? = nil,
        kind: AssetKind,
        currencyCode: String = "EUR",
        quantity: Decimal,
        costBasis: Decimal,
        tags: [String] = [],
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.ticker = ticker
        self.kindRaw = kind.rawValue
        self.currencyCode = currencyCode
        self.quantity = quantity
        self.costBasis = costBasis
        self.tags = tags
        self.createdAt = createdAt
        self.updatedAt = createdAt
    }
}
