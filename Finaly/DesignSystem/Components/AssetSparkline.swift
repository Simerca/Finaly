import Charts
import SwiftUI

struct AssetSparkline: View {
    let points: [SparklinePoint]
    var sign: TrendSign = .flat
    var height: CGFloat = 40

    var body: some View {
        if points.count < 2 {
            Color.clear.frame(height: height)
        } else {
            Chart(points, id: \.date) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Valeur", (point.value as NSDecimalNumber).doubleValue)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(sign.color.opacity(0.85))
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartYScale(domain: .automatic(includesZero: false))
            .chartPlotStyle { $0.background(Color.clear) }
            .frame(height: height)
            .animation(.smooth(duration: 0.4), value: points)
            .accessibilityHidden(true)
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        AssetSparkline(
            points: (0..<20).map {
                SparklinePoint(
                    date: Date(timeIntervalSince1970: 1_700_000_000 + Double($0) * 86_400),
                    value: Decimal(100 + Int.random(in: -10...20) * $0)
                )
            },
            sign: .up
        )
        AssetSparkline(
            points: (0..<10).map {
                SparklinePoint(
                    date: Date(timeIntervalSince1970: 1_700_000_000 + Double($0) * 86_400),
                    value: Decimal(200 - $0 * 5)
                )
            },
            sign: .down
        )
    }
    .padding()
}
