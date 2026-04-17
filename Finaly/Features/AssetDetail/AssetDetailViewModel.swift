import Foundation
import Observation

@Observable
final class AssetDetailViewModel {
    private let asset: Asset
    private let referenceCurrency: String
    private let rates: FXRates?
    var range: ChartRange = .max

    init(asset: Asset, referenceCurrency: String = "EUR", rates: FXRates? = nil) {
        self.asset = asset
        self.referenceCurrency = referenceCurrency
        self.rates = rates
    }

    var state: AssetDetailState {
        let sorted = asset.snapshots.sorted { $0.date < $1.date }
        let filtered = Self.filter(snapshots: sorted, range: range)
        let latestSnapshot = sorted.last
        let latestPrice = latestSnapshot?.unitPrice ?? asset.costBasis
        let priceCurrencyCode = latestSnapshot?.currencyCode ?? asset.currencyCode

        let investedConversion = Self.conversion(for: asset.currencyCode, to: referenceCurrency, rates: rates)
        let priceConversion = Self.conversion(for: priceCurrencyCode, to: referenceCurrency, rates: rates)
        let converted = investedConversion != nil && priceConversion != nil

        let invested = asset.quantity * asset.costBasis * (investedConversion ?? 1)
        let currentValue = asset.quantity * latestPrice * (priceConversion ?? 1)
        let pnl = currentValue - invested
        let pnlPercent = Self.share(of: pnl, over: invested)
        let displayCurrency = converted ? referenceCurrency : asset.currencyCode
        let costBasisPerUnit = asset.quantity != 0 ? invested / asset.quantity : 0

        let points: [SparklinePoint] = filtered.map { snapshot in
            let pointCurrency = snapshot.currencyCode ?? asset.currencyCode
            let conv = Self.conversion(for: pointCurrency, to: referenceCurrency, rates: rates) ?? 1
            return SparklinePoint(date: snapshot.date, value: asset.quantity * snapshot.unitPrice * conv)
        }

        return AssetDetailState(
            id: asset.id,
            name: asset.name,
            ticker: asset.ticker,
            kind: asset.kind,
            quantity: asset.quantity,
            costBasis: costBasisPerUnit,
            invested: invested,
            currentValue: currentValue,
            pnl: pnl,
            pnlPercent: pnlPercent,
            currencyCode: displayCurrency,
            addedAt: asset.createdAt,
            points: points,
            range: range,
            hasHistory: sorted.count >= 2
        )
    }

    nonisolated static func conversion(
        for source: String,
        to target: String,
        rates: FXRates?
    ) -> Decimal? {
        let src = source.uppercased()
        let tgt = target.uppercased()
        if src == tgt { return 1 }
        return rates?.rate(from: src, to: tgt)
    }

    private static func filter(snapshots: [PriceSnapshot], range: ChartRange) -> [PriceSnapshot] {
        guard let startDate = range.startDate() else { return snapshots }
        let filtered = snapshots.filter { $0.date >= startDate }
        if filtered.count >= 2 { return filtered }
        return snapshots
    }

    private static func share(of value: Decimal, over total: Decimal) -> Double {
        guard total != 0 else { return 0 }
        let ratio = (value as NSDecimalNumber).doubleValue / (total as NSDecimalNumber).doubleValue
        return ratio
    }
}
