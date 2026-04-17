import Foundation

nonisolated struct AssetDetailState: Sendable, Equatable {
    let id: UUID
    let name: String
    let ticker: String?
    let kind: AssetKind
    let quantity: Decimal
    let costBasis: Decimal
    let invested: Decimal
    let currentValue: Decimal
    let pnl: Decimal
    let pnlPercent: Double
    let currencyCode: String
    let addedAt: Date
    let points: [SparklinePoint]
    let range: ChartRange
    let hasHistory: Bool
}
