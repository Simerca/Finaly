import Charts
import OSLog
import SwiftData
import SwiftUI

struct AssetDetailView: View {
    let asset: Asset
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel: AssetDetailViewModel
    @State private var selectedDate: Date?
    @State private var isPresentingDelete = false

    init(asset: Asset, referenceCurrency: String = "EUR", rates: FXRates? = nil) {
        self.asset = asset
        _viewModel = State(
            wrappedValue: AssetDetailViewModel(
                asset: asset,
                referenceCurrency: referenceCurrency,
                rates: rates
            )
        )
    }

    var body: some View {
        let state = viewModel.state
        Form {
            Section {
                identity(state: state)
                hero(state: state)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            Section {
                chart(state: state)
                rangePicker
            }
            .listRowBackground(Color.clear)

            Section("Détail") {
                metadata(state: state)
            }

            Section {
                Button(role: .destructive) {
                    isPresentingDelete = true
                } label: {
                    Label("Supprimer cet actif", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .navigationTitle(state.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: shareText(for: state)) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .confirmationDialog(
            "Supprimer cet actif ?",
            isPresented: $isPresentingDelete,
            titleVisibility: .visible
        ) {
            Button("Supprimer", role: .destructive) { confirmDelete() }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("L'actif et son historique de prix seront effacés.")
        }
        .sensoryFeedback(.selection, trigger: viewModel.range)
        .sensoryFeedback(.selection, trigger: selectedDate)
    }

    private func identity(state: AssetDetailState) -> some View {
        HStack(spacing: Spacing.md) {
            AssetIcon(ticker: state.ticker, kind: state.kind, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(state.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                Text(subtitle(for: state))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private func hero(state: AssetDetailState) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(displayedValue(for: state).money(in: state.currencyCode))
                .font(.system(size: 40, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText(value: (displayedValue(for: state) as NSDecimalNumber).doubleValue))
            PnLChip(
                absolute: state.pnl,
                percent: state.pnlPercent,
                currencyCode: state.currencyCode,
                isKnown: state.hasHistory || state.pnl != 0
            )
            .font(.title3.weight(.medium))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func chart(state: AssetDetailState) -> some View {
        if state.points.count >= 2 {
            let sign = TrendSign(value: state.pnl)
            let investedTotal = state.invested
            let baseline = chartBaseline(points: state.points, invested: investedTotal)

            Chart {
                ForEach(state.points, id: \.date) { point in
                    let y = (point.value as NSDecimalNumber).doubleValue

                    AreaMark(
                        x: .value("Date", point.date),
                        yStart: .value("Min", baseline),
                        yEnd: .value("Valeur", y)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [sign.color.opacity(0.3), sign.color.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Valeur", y)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(sign.color)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }

                if investedTotal > 0 {
                    RuleMark(y: .value("Investi", (investedTotal as NSDecimalNumber).doubleValue))
                        .foregroundStyle(.secondary.opacity(0.4))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .annotation(position: .top, alignment: .leading) {
                            Text("Investi \(investedTotal.money(in: state.currencyCode))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                }

                if let selectedDate,
                   let selected = closestPoint(to: selectedDate, in: state.points) {
                    RuleMark(x: .value("Date", selected.date))
                        .foregroundStyle(.secondary.opacity(0.35))
                    PointMark(
                        x: .value("Date", selected.date),
                        y: .value("Valeur", (selected.value as NSDecimalNumber).doubleValue)
                    )
                    .foregroundStyle(sign.color)
                    .symbolSize(80)
                    .annotation(position: scrubAnnotationPosition(for: selected.date, in: state.points)) {
                        scrubBubble(for: selected, currencyCode: state.currencyCode)
                    }
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXSelection(value: $selectedDate)
            .frame(height: 240)
            .animation(.smooth(duration: 0.4), value: state.range)
            .animation(.smooth(duration: 0.4), value: state.points)
        } else {
            emptyChart(state: state)
        }
    }

    private func scrubBubble(for point: SparklinePoint, currencyCode: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(point.value.money(in: currencyCode))
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(.primary)
            Text(point.date.formatted(.dateTime.day().month(.abbreviated).year(.twoDigits)))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(.regularMaterial, in: .rect(cornerRadius: 8))
        .environment(\.colorScheme, colorScheme)
    }

    private func chartBaseline(points: [SparklinePoint], invested: Decimal) -> Double {
        let values = points.map { ($0.value as NSDecimalNumber).doubleValue }
        let investedValue = (invested as NSDecimalNumber).doubleValue
        let minValue = min(values.min() ?? 0, investedValue)
        let maxValue = max(values.max() ?? 0, investedValue)
        let padding = max((maxValue - minValue) * 0.1, 0.001)
        return minValue - padding
    }

    private func scrubAnnotationPosition(for date: Date, in points: [SparklinePoint]) -> AnnotationPosition {
        guard let first = points.first?.date, let last = points.last?.date, first != last else {
            return .top
        }
        let total = last.timeIntervalSince(first)
        let progress = date.timeIntervalSince(first) / total
        return progress > 0.7 ? .topLeading : .topTrailing
    }

    private func emptyChart(state: AssetDetailState) -> some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "chart.xyaxis.line")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text(state.points.count == 1
                 ? "Un seul point de mesure pour l'instant."
                 : "Les cours seront disponibles à la prochaine mise à jour.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(height: 240)
        .frame(maxWidth: .infinity)
    }

    private var rangePicker: some View {
        Picker("Période", selection: $viewModel.range) {
            ForEach(ChartRange.allCases) { range in
                Text(range.shortLabel)
                    .accessibilityLabel(range.accessibilityLabel)
                    .tag(range)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    private func metadata(state: AssetDetailState) -> some View {
        Group {
            if state.kind.showsQuantity {
                LabeledContent("Quantité") {
                    Text(state.quantity.formatted(.number.precision(.fractionLength(0...8))))
                        .monospacedDigit()
                }
                LabeledContent("Prix moyen d'achat") {
                    Text(state.costBasis.money(in: state.currencyCode))
                        .monospacedDigit()
                }
            }
            LabeledContent("Investi") {
                Text(state.invested.money(in: state.currencyCode))
                    .monospacedDigit()
            }
            LabeledContent("Valeur actuelle") {
                Text(state.currentValue.money(in: state.currencyCode))
                    .monospacedDigit()
            }
            LabeledContent("Devise", value: state.currencyCode)
            LabeledContent("Ajouté le", value: state.addedAt.formatted(date: .abbreviated, time: .omitted))
            if let ticker = state.ticker {
                LabeledContent("Ticker", value: ticker)
            }
        }
    }

    private func subtitle(for state: AssetDetailState) -> String {
        var parts: [String] = [state.kind.displayName]
        if let ticker = state.ticker, !ticker.isEmpty {
            parts.append(ticker)
        }
        return parts.joined(separator: " · ")
    }

    private func displayedValue(for state: AssetDetailState) -> Decimal {
        guard let selectedDate,
              let point = closestPoint(to: selectedDate, in: state.points) else {
            return state.currentValue
        }
        return point.value
    }

    private func closestPoint(to date: Date, in points: [SparklinePoint]) -> SparklinePoint? {
        points.min(by: {
            abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date))
        })
    }

    private func shareText(for state: AssetDetailState) -> String {
        let value = state.currentValue.money(in: state.currencyCode)
        guard state.hasHistory || state.pnl != 0 else {
            return "\(state.name) — \(value)"
        }
        let pnl = state.pnl.money(in: state.currencyCode)
        let pct = state.pnlPercent.formatted(.percent.precision(.fractionLength(0...1)))
        return "\(state.name) — \(value) — \(pnl) (\(pct))"
    }

    private func confirmDelete() {
        modelContext.delete(asset)
        do {
            try modelContext.save()
            dismiss()
        } catch {
            AppLogger.dashboard.error("Failed to delete asset: \(error.localizedDescription)")
        }
    }
}
