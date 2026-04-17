import Foundation
import Observation
import OSLog
import SwiftData

@Observable
final class AddAssetViewModel {
    var form: AddAssetForm
    private(set) var saveError: SaveError?
    private(set) var didSaveAt: Date?
    private(set) var suggestions: [TickerSearchResult] = []
    private(set) var isSearching: Bool = false
    private(set) var suggestionPrices: [String: PriceQuote] = [:]

    private let searchService: TickerSearchService
    private let pricingService: PricingService
    private var currentSearchTask: Task<Void, Never>?
    private var currentEnrichTask: Task<Void, Never>?
    private var lastFiredQuery: String = ""

    enum SaveError: Equatable, Sendable {
        case validation(AddAssetForm.ValidationError)
        case persistence(String)
    }

    init(
        defaultCurrency: String = AddAssetViewModel.localeCurrency(),
        searchService: TickerSearchService = LiveTickerSearchService(),
        pricingService: PricingService = LivePricingService()
    ) {
        self.form = AddAssetForm(defaultCurrency: defaultCurrency)
        self.searchService = searchService
        self.pricingService = pricingService
    }

    var isSubmittable: Bool { form.isSubmittable }

    func onNameChanged() {
        let normalized = form.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized == lastFiredQuery { return }
        lastFiredQuery = normalized

        currentSearchTask?.cancel()
        currentEnrichTask?.cancel()
        let kinds = kindsToSearch(for: form.kind)

        currentSearchTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled, let self else { return }
            await self.performSearch(query: normalized, kinds: kinds)
        }
    }

    func applySuggestion(_ suggestion: TickerSearchResult) {
        currentSearchTask?.cancel()
        currentEnrichTask?.cancel()
        lastFiredQuery = suggestion.name.trimmingCharacters(in: .whitespacesAndNewlines)

        form.name = suggestion.name
        form.ticker = suggestion.ticker
        form.kind = suggestion.kind
        if let code = suggestion.currencyCode, AddAssetForm.isValid(currencyCode: code) {
            form.currencyCode = code
        }
        suggestions = []
        suggestionPrices = [:]
        isSearching = false
    }

    func dismissSuggestions() {
        currentSearchTask?.cancel()
        currentEnrichTask?.cancel()
        suggestions = []
        suggestionPrices = [:]
        isSearching = false
    }

    private func performSearch(query: String, kinds: Set<AssetKind>) async {
        guard query.count >= 2 else {
            suggestions = []
            suggestionPrices = [:]
            isSearching = false
            return
        }
        isSearching = true
        do {
            let results = try await searchService.search(query: query, kinds: kinds)
            guard !Task.isCancelled else { return }
            suggestions = results
            suggestionPrices = [:]
            isSearching = false
            enrichSuggestionsWithPrices(results)
        } catch {
            AppLogger.pricing.debug("Ticker search failed: \(error.localizedDescription, privacy: .public)")
            suggestions = []
            suggestionPrices = [:]
            isSearching = false
        }
    }

    private func enrichSuggestionsWithPrices(_ results: [TickerSearchResult]) {
        let pricing = pricingService
        currentEnrichTask = Task { [weak self] in
            let cryptos = results.filter { $0.kind == .crypto }
            let others = results.filter { $0.kind != .crypto }

            if !cryptos.isEmpty {
                let tickers = cryptos.map(\.ticker)
                if let quotes = try? await pricing.fetchCryptoQuotes(tickers: tickers),
                   !Task.isCancelled,
                   let self {
                    for suggestion in cryptos {
                        if let quote = quotes[suggestion.ticker.uppercased()] {
                            self.suggestionPrices[suggestion.id] = quote
                        }
                    }
                }
            }

            for suggestion in others {
                if Task.isCancelled { break }
                if let quote = try? await pricing.fetchQuote(ticker: suggestion.ticker, kind: suggestion.kind),
                   !Task.isCancelled,
                   let self {
                    self.suggestionPrices[suggestion.id] = quote
                }
            }
        }
    }

    private func kindsToSearch(for kind: AssetKind) -> Set<AssetKind> {
        switch kind {
        case .stock, .etf: [.stock, .etf]
        case .crypto: [.crypto]
        case .realEstate, .cash, .other: []
        }
    }

    func submit(using context: ModelContext) {
        saveError = nil
        switch form.validated() {
        case .failure(let error):
            saveError = .validation(error)
        case .success(let validated):
            persist(validated, using: context)
        }
    }

    private func persist(_ validated: ValidatedAsset, using context: ModelContext) {
        let asset = Asset(
            name: validated.name,
            ticker: validated.ticker,
            kind: validated.kind,
            currencyCode: validated.currencyCode,
            quantity: validated.quantity,
            costBasis: validated.costBasis
        )
        context.insert(asset)
        do {
            try context.save()
            didSaveAt = .now
            scheduleInitialPriceFetch(for: asset, container: context.container)
        } catch {
            AppLogger.persistence.error("Failed to save asset: \(error.localizedDescription)")
            saveError = .persistence(error.localizedDescription)
        }
    }

    private func scheduleInitialPriceFetch(for asset: Asset, container: ModelContainer) {
        guard asset.kind.supportsTicker,
              let ticker = asset.ticker, !ticker.isEmpty else { return }
        let id = asset.persistentModelID
        let service = pricingService
        Task.detached(priority: .userInitiated) {
            let actor = PriceUpdateActor(modelContainer: container)
            _ = await actor.refreshPrices(for: [id], using: service)
        }
    }

    private static func localeCurrency() -> String {
        Locale.current.currency?.identifier ?? "EUR"
    }
}
