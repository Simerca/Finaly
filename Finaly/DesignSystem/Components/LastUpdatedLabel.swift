import Combine
import SwiftUI

struct LastUpdatedLabel: View {
    let date: Date
    @State private var now: Date = .now

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Mis à jour \(formattedRelative)")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .onReceive(timer) { now = $0 }
            .accessibilityLabel("Mis à jour \(formattedRelative)")
    }

    private var formattedRelative: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.localizedString(for: date, relativeTo: now)
    }
}

#Preview {
    VStack(spacing: 12) {
        LastUpdatedLabel(date: .now.addingTimeInterval(-60))
        LastUpdatedLabel(date: .now.addingTimeInterval(-3_600))
        LastUpdatedLabel(date: .now.addingTimeInterval(-86_400))
    }
    .padding()
}
