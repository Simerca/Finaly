import Charts
import SwiftUI

struct AllocationDonut: View {
    let slices: [AllocationSlice]

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.lg) {
            chart
            legend
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var chart: some View {
        Chart(slices) { slice in
            SectorMark(
                angle: .value("Part", slice.share),
                innerRadius: .ratio(0.72),
                angularInset: 1.5
            )
            .cornerRadius(3)
            .foregroundStyle(slice.kind.accentColor)
        }
        .chartLegend(.hidden)
        .frame(width: 96, height: 96)
        .fixedSize()
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(slices) { slice in
                HStack(spacing: Spacing.sm) {
                    Circle()
                        .fill(slice.kind.accentColor)
                        .frame(width: 8, height: 8)
                    Text(slice.kind.displayName)
                        .font(.footnote)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 0)
                    Text(slice.share, format: .percent.precision(.fractionLength(0)))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var accessibilityLabel: String {
        let parts = slices.map {
            "\($0.kind.displayName) \($0.share.formatted(.percent.precision(.fractionLength(0))))"
        }
        return "Répartition : " + parts.joined(separator: ", ")
    }
}

#Preview {
    AllocationDonut(slices: [
        AllocationSlice(kind: .stock, value: 50_000, share: 0.45),
        AllocationSlice(kind: .etf, value: 35_000, share: 0.30),
        AllocationSlice(kind: .crypto, value: 15_000, share: 0.15),
        AllocationSlice(kind: .cash, value: 10_000, share: 0.10)
    ])
    .padding()
}
