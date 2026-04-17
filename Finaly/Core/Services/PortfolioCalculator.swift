import Foundation

nonisolated protocol PortfolioCalculating {
    func summary(for assets: [Asset], referenceCurrency: String, rates: FXRates?) -> PortfolioSummary
    func evolution(
        for assets: [Asset],
        referenceCurrency: String,
        rates: FXRates?,
        since startDate: Date?
    ) -> [SparklinePoint]
}

nonisolated struct LivePortfolioCalculator: PortfolioCalculating {
    private let maxSparklinePoints: Int

    init(maxSparklinePoints: Int = 30) {
        self.maxSparklinePoints = maxSparklinePoints
    }

    func summary(
        for assets: [Asset],
        referenceCurrency: String = "EUR",
        rates: FXRates? = nil
    ) -> PortfolioSummary {
        guard !assets.isEmpty else { return .empty }

        let rows = assets
            .map { row(for: $0, referenceCurrency: referenceCurrency, rates: rates) }
            .sorted { $0.currentValue > $1.currentValue }

        let convertible = rows.filter { $0.convertedToReference }
        let netWorth = convertible.reduce(Decimal.zero) { $0 + $1.currentValue }
        let invested = convertible.reduce(Decimal.zero) { $0 + $1.invested }
        let pnl = netWorth - invested
        let pnlPercent = Self.share(of: pnl, over: invested)
        let allocation = Self.allocation(from: convertible, total: netWorth)

        let latestSnapshotDate = assets
            .flatMap { $0.snapshots.map(\.date) }
            .max()

        return PortfolioSummary(
            netWorth: netWorth,
            totalInvested: invested,
            totalPnL: pnl,
            totalPnLPercent: pnlPercent,
            currencyCode: referenceCurrency,
            allocation: allocation,
            rows: rows,
            hasForeignCurrencyAssets: rows.contains(where: { !$0.convertedToReference }),
            hasPriceHistory: rows.contains { !$0.sparkline.isEmpty },
            latestSnapshotDate: latestSnapshotDate
        )
    }

    func evolution(
        for assets: [Asset],
        referenceCurrency: String = "EUR",
        rates: FXRates? = nil,
        since startDate: Date? = nil
    ) -> [SparklinePoint] {
        struct PreparedAsset {
            let quantity: Decimal
            let costBasis: Decimal
            let nativeCurrency: String
            let investedConversion: Decimal
            let snapshots: [PriceSnapshot]
        }

        let convertible: [PreparedAsset] = assets.compactMap { asset in
            guard let investedConversion = Self.conversion(
                for: asset.currencyCode,
                to: referenceCurrency,
                rates: rates
            ) else { return nil }
            return PreparedAsset(
                quantity: asset.quantity,
                costBasis: asset.costBasis,
                nativeCurrency: asset.currencyCode,
                investedConversion: investedConversion,
                snapshots: asset.snapshots.sorted { $0.date < $1.date }
            )
        }

        guard !convertible.isEmpty else { return [] }

        let allDates = convertible.flatMap { $0.snapshots.map(\.date) }
        let filteredDates = Set(allDates.filter { date in
            if let startDate { return date >= startDate }
            return true
        })

        guard filteredDates.count >= 2 else { return [] }
        let sortedDates = filteredDates.sorted()

        let raw = sortedDates.map { date in
            let total = convertible.reduce(Decimal.zero) { acc, prepared in
                let snapshot = prepared.snapshots.last { $0.date <= date }
                let price = snapshot?.unitPrice ?? prepared.costBasis
                let priceCurrency = snapshot?.currencyCode ?? prepared.nativeCurrency
                let priceConversion = Self.conversion(
                    for: priceCurrency,
                    to: referenceCurrency,
                    rates: rates
                ) ?? prepared.investedConversion
                return acc + prepared.quantity * price * priceConversion
            }
            return SparklinePoint(date: date, value: total)
        }
        return decimate(raw, maxCount: maxSparklinePoints)
    }

    private func row(for asset: Asset, referenceCurrency: String, rates: FXRates?) -> PortfolioRow {
        let sortedSnapshots = asset.snapshots.sorted { $0.date < $1.date }
        let latestSnapshot = sortedSnapshots.last
        let latestPrice = latestSnapshot?.unitPrice ?? asset.costBasis
        let priceCurrency = latestSnapshot?.currencyCode ?? asset.currencyCode

        let investedConversion = Self.conversion(
            for: asset.currencyCode,
            to: referenceCurrency,
            rates: rates
        )
        let priceConversion = Self.conversion(
            for: priceCurrency,
            to: referenceCurrency,
            rates: rates
        )

        let converted = investedConversion != nil && priceConversion != nil
        let investedMultiplier = investedConversion ?? 1
        let priceMultiplier = priceConversion ?? 1

        let invested = asset.quantity * asset.costBasis * investedMultiplier
        let currentValue = asset.quantity * latestPrice * priceMultiplier
        let pnl = currentValue - invested
        let pnlPercent = Self.share(of: pnl, over: invested)
        let sparkline = sparklinePoints(
            for: asset,
            snapshots: sortedSnapshots,
            referenceCurrency: referenceCurrency,
            rates: rates
        )
        let displayCurrency = converted ? referenceCurrency : asset.currencyCode

        return PortfolioRow(
            id: asset.id,
            name: asset.name,
            ticker: asset.ticker,
            kind: asset.kind,
            quantity: asset.quantity,
            costBasis: asset.costBasis,
            invested: invested,
            currentValue: currentValue,
            pnl: pnl,
            pnlPercent: pnlPercent,
            sparkline: sparkline,
            currencyCode: displayCurrency,
            nativeCurrencyCode: asset.currencyCode,
            isInForeignCurrency: asset.currencyCode != referenceCurrency,
            convertedToReference: converted
        )
    }

    private func sparklinePoints(
        for asset: Asset,
        snapshots: [PriceSnapshot],
        referenceCurrency: String,
        rates: FXRates?
    ) -> [SparklinePoint] {
        guard snapshots.count >= 2 else { return [] }
        let all: [SparklinePoint] = snapshots.map { snapshot in
            let pointCurrency = snapshot.currencyCode ?? asset.currencyCode
            let conversion = Self.conversion(
                for: pointCurrency,
                to: referenceCurrency,
                rates: rates
            ) ?? 1
            return SparklinePoint(date: snapshot.date, value: asset.quantity * snapshot.unitPrice * conversion)
        }
        return decimate(all, maxCount: maxSparklinePoints)
    }

    private func decimate(
        _ points: [SparklinePoint],
        maxCount: Int
    ) -> [SparklinePoint] {
        guard points.count > maxCount, maxCount >= 2 else { return points }
        let stride = Double(points.count - 1) / Double(maxCount - 1)
        var result: [SparklinePoint] = []
        result.reserveCapacity(maxCount)
        for i in 0..<maxCount {
            let idx = min(points.count - 1, Int((Double(i) * stride).rounded()))
            result.append(points[idx])
        }
        return result
    }

    private static func conversion(
        for sourceCurrency: String,
        to targetCurrency: String,
        rates: FXRates?
    ) -> Decimal? {
        let source = sourceCurrency.uppercased()
        let target = targetCurrency.uppercased()
        if source == target { return 1 }
        return rates?.rate(from: source, to: target)
    }

    private static func allocation(
        from rows: [PortfolioRow],
        total: Decimal
    ) -> [AllocationSlice] {
        guard total > 0 else { return [] }
        let grouped = Dictionary(grouping: rows.filter { $0.currentValue > 0 }, by: \.kind)
        return grouped
            .map { kind, rows in
                let value = rows.reduce(Decimal.zero) { $0 + $1.currentValue }
                return AllocationSlice(
                    kind: kind,
                    value: value,
                    share: share(of: value, over: total)
                )
            }
            .sorted { $0.value > $1.value }
    }

    private static func share(of value: Decimal, over total: Decimal) -> Double {
        guard total != 0 else { return 0 }
        let ratio = (value as NSDecimalNumber).doubleValue / (total as NSDecimalNumber).doubleValue
        return ratio
    }
}
