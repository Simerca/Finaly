import Charts
import SwiftUI

struct PortfolioEvolutionChart: View {
    let points: [SparklinePoint]
    let invested: Decimal
    let currencyCode: String
    @Binding var range: ChartRange

    @State private var selectedDate: Date?

    private var sign: TrendSign {
        guard let last = points.last?.value else { return .flat }
        return TrendSign(value: last - invested)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if points.count >= 2 {
                chart
            } else {
                placeholder
            }
            picker
        }
    }

    private var chart: some View {
        let baseline = areaBaseline
        return Chart {
            ForEach(points, id: \.date) { point in
                let y = (point.value as NSDecimalNumber).doubleValue

                AreaMark(
                    x: .value("Date", point.date),
                    yStart: .value("Min", baseline),
                    yEnd: .value("Valeur", y)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(
                    LinearGradient(
                        colors: [sign.color.opacity(0.25), sign.color.opacity(0.02)],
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
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }

            if invested > 0 {
                RuleMark(y: .value("Investi", (invested as NSDecimalNumber).doubleValue))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }

            if let selectedDate, let selected = closestPoint(to: selectedDate) {
                RuleMark(x: .value("Scrub", selected.date))
                    .foregroundStyle(.secondary.opacity(0.3))
                PointMark(
                    x: .value("Scrub", selected.date),
                    y: .value("Valeur", (selected.value as NSDecimalNumber).doubleValue)
                )
                .foregroundStyle(sign.color)
                .symbolSize(60)
                .annotation(position: scrubAnnotationPosition(for: selected.date)) {
                    scrubAnnotation(for: selected)
                }
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXSelection(value: $selectedDate)
        .frame(height: 180)
        .animation(.smooth(duration: 0.4), value: range)
        .animation(.smooth(duration: 0.4), value: points)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .sensoryFeedback(.selection, trigger: selectedDate)
    }

    private var placeholder: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "chart.xyaxis.line")
                .font(.title2)
                .foregroundStyle(.tertiary)
            Text("Courbe d'évolution disponible dès qu'un cours aura été actualisé.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
    }

    private var picker: some View {
        Picker("Période", selection: $range) {
            ForEach(ChartRange.allCases) { range in
                Text(range.shortLabel)
                    .accessibilityLabel(range.accessibilityLabel)
                    .tag(range)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .disabled(points.count < 2)
    }

    private func scrubAnnotation(for point: SparklinePoint) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(point.value.money(in: currencyCode))
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(.primary)
            Text(point.date.formatted(.dateTime.day().month(.abbreviated)))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(.regularMaterial, in: .rect(cornerRadius: 8))
    }

    private func scrubAnnotationPosition(for date: Date) -> AnnotationPosition {
        guard let first = points.first?.date, let last = points.last?.date, first != last else {
            return .top
        }
        let total = last.timeIntervalSince(first)
        let progress = date.timeIntervalSince(first) / total
        return progress > 0.7 ? .topLeading : .topTrailing
    }

    private func closestPoint(to date: Date) -> SparklinePoint? {
        points.min(by: {
            abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date))
        })
    }

    private var areaBaseline: Double {
        let values = points.map { ($0.value as NSDecimalNumber).doubleValue }
        let minValue = values.min() ?? 0
        let maxValue = values.max() ?? minValue
        let padding = max((maxValue - minValue) * 0.1, 0.001)
        return minValue - padding
    }
}

#Preview("Avec historique") {
    let base = Date.now.addingTimeInterval(-30 * 86_400)
    return PortfolioEvolutionChart(
        points: (0..<20).map {
            SparklinePoint(
                date: base.addingTimeInterval(Double($0) * 86_400 * 1.5),
                value: Decimal(100_000 + $0 * 2_500 + Int.random(in: -3_000...3_000))
            )
        },
        invested: 100_000,
        currencyCode: "EUR",
        range: .constant(.month)
    )
    .padding()
}

#Preview("Vide") {
    PortfolioEvolutionChart(
        points: [],
        invested: 0,
        currencyCode: "EUR",
        range: .constant(.max)
    )
    .padding()
}
