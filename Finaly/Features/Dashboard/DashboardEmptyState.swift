import SwiftUI

struct DashboardEmptyState: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.xs) {
                Text("Plus-value")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                    .textCase(.uppercase)
                Text(Decimal(0).money(in: "EUR"))
                    .font(Typography.hero())
                    .foregroundStyle(.secondary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("investis et suivis")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Button(action: onAdd) {
                Label("Ajouter un actif", systemImage: "plus")
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .accessibilityHint("Ouvre l'écran pour ajouter un actif")
        }
        .padding(.horizontal, Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    DashboardEmptyState(onAdd: {})
}
