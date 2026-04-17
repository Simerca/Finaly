import Foundation
import SwiftData

@Model
final class PriceSnapshot {
    #Unique<PriceSnapshot>([\.id])

    var id: UUID
    var date: Date
    var unitPrice: Decimal
    var currencyCode: String?
    var asset: Asset?

    init(
        id: UUID = UUID(),
        date: Date = .now,
        unitPrice: Decimal,
        currencyCode: String? = nil,
        asset: Asset? = nil
    ) {
        self.id = id
        self.date = date
        self.unitPrice = unitPrice
        self.currencyCode = currencyCode
        self.asset = asset
    }
}
