import Foundation

nonisolated struct PortfolioSummary: Sendable, Equatable {
    let netWorth: Decimal
    let totalInvested: Decimal
    let totalPnL: Decimal
    let totalPnLPercent: Double
    let currencyCode: String
    let allocation: [AllocationSlice]
    let rows: [PortfolioRow]
    let hasForeignCurrencyAssets: Bool
    let hasPriceHistory: Bool
    let latestSnapshotDate: Date?

    static let empty = PortfolioSummary(
        netWorth: 0,
        totalInvested: 0,
        totalPnL: 0,
        totalPnLPercent: 0,
        currencyCode: "EUR",
        allocation: [],
        rows: [],
        hasForeignCurrencyAssets: false,
        hasPriceHistory: false,
        latestSnapshotDate: nil
    )
}

nonisolated struct AllocationSlice: Sendable, Equatable, Identifiable {
    let kind: AssetKind
    let value: Decimal
    let share: Double

    var id: AssetKind { kind }
}

nonisolated struct PortfolioRow: Sendable, Equatable, Identifiable {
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
    let sparkline: [SparklinePoint]
    let currencyCode: String
    let nativeCurrencyCode: String
    let isInForeignCurrency: Bool
    let convertedToReference: Bool
}

nonisolated struct SparklinePoint: Sendable, Equatable {
    let date: Date
    let value: Decimal
}
