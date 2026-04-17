import OSLog
import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Asset.createdAt, order: .reverse) private var assets: [Asset]
    @State private var viewModel = DashboardViewModel()
    @State private var isPresentingAddAsset = false
    @State private var isPresentingSettings = false
    @AppStorage(CurrencyPreference.userDefaultsKey) private var preferredCurrency: String = CurrencyPreference.stored
    @Namespace private var glassNamespace
    @Namespace private var transitionNamespace

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Actifs")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    settingsButton
                    addButton
                }
                .sheet(isPresented: $isPresentingAddAsset) {
                    AddAssetView()
                }
                .sheet(isPresented: $isPresentingSettings) {
                    SettingsView()
                }
                .navigationDestination(for: UUID.self) { assetID in
                    if let asset = assets.first(where: { $0.id == assetID }) {
                        AssetDetailView(
                            asset: asset,
                            referenceCurrency: viewModel.referenceCurrency,
                            rates: viewModel.fxRates
                        )
                        .navigationTransition(.zoom(sourceID: assetID, in: transitionNamespace))
                    }
                }
                .task {
                    await viewModel.reloadFXRates()
                    viewModel.refresh(from: assets)
                }
                .onChange(of: assets) { _, newAssets in
                    withAnimation(.smooth(duration: 0.3)) {
                        viewModel.refresh(from: newAssets)
                    }
                }
                .onChange(of: preferredCurrency) { _, newCurrency in
                    Task { await viewModel.updateReferenceCurrency(newCurrency, assets: assets) }
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            DashboardEmptyState { isPresentingAddAsset = true }
        } else {
            filledContent
        }
    }

    private var filledContent: some View {
        List {
            Section {
                PnLHero(
                    pnl: viewModel.summary.totalPnL,
                    pnlPercent: viewModel.summary.totalPnLPercent,
                    invested: viewModel.summary.totalInvested,
                    currentValue: viewModel.summary.netWorth,
                    currencyCode: viewModel.summary.currencyCode,
                    hasPriceHistory: viewModel.summary.hasPriceHistory,
                    hasForeignCurrencyAssets: viewModel.summary.hasForeignCurrencyAssets
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }

            Section {
                VStack(alignment: .trailing, spacing: Spacing.xs) {
                    PortfolioEvolutionChart(
                        points: viewModel.evolutionPoints,
                        invested: viewModel.summary.totalInvested,
                        currencyCode: viewModel.summary.currencyCode,
                        range: Binding(
                            get: { viewModel.evolutionRange },
                            set: { viewModel.updateRange($0, assets: assets) }
                        )
                    )
                    if let date = viewModel.summary.latestSnapshotDate {
                        LastUpdatedLabel(date: date)
                    }
                }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .padding(.top, Spacing.xs)
            }

            Section {
                ForEach(viewModel.summary.rows) { row in
                    NavigationLink(value: row.id) {
                        AssetRowView(row: row, hasPriceHistory: viewModel.summary.hasPriceHistory)
                    }
                    .matchedTransitionSource(id: row.id, in: transitionNamespace)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            delete(rowID: row.id)
                        } label: {
                            Label("Supprimer", systemImage: "trash")
                        }
                    }
                }
            } header: {
                Text("Actifs")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                    .textCase(.uppercase)
            }

            if !viewModel.summary.allocation.isEmpty {
                Section {
                    AllocationDonut(slices: viewModel.summary.allocation)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .padding(.vertical, Spacing.md)
                } header: {
                    Text("Répartition")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .tracking(1.2)
                        .textCase(.uppercase)
                }
            }

            if !viewModel.summary.hasPriceHistory {
                Section {
                    Text("Les cours seront suivis automatiquement dans une version ultérieure.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.plain)
        .refreshable { await refreshPrices() }
        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.lastRefreshAt)
    }

    private func refreshPrices() async {
        let ids = assets.map(\.persistentModelID)
        await viewModel.refreshPrices(assetIDs: ids, container: modelContext.container)
    }

    @ToolbarContentBuilder
    private var settingsButton: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                isPresentingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .fontWeight(.semibold)
            }
            .accessibilityLabel("Réglages")
        }
    }

    @ToolbarContentBuilder
    private var addButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Group {
                if viewModel.isEmpty {
                    Button {
                        isPresentingAddAsset = true
                    } label: {
                        Image(systemName: "plus").fontWeight(.semibold)
                    }
                    .buttonStyle(.glass)
                } else {
                    Button {
                        isPresentingAddAsset = true
                    } label: {
                        Image(systemName: "plus").fontWeight(.semibold)
                    }
                    .buttonStyle(.glassProminent)
                }
            }
            .glassEffectID("add-asset", in: glassNamespace)
            .accessibilityLabel("Ajouter un actif")
        }
    }

    private func delete(rowID: UUID) {
        guard let asset = assets.first(where: { $0.id == rowID }) else { return }
        modelContext.delete(asset)
        do {
            try modelContext.save()
        } catch {
            AppLogger.dashboard.error("Failed to delete asset: \(error.localizedDescription)")
        }
    }
}
