import Testing
@testable import Finaly

struct TickerSearchTests {
    @Test func mockSearchFiltersByQuery() async throws {
        let service = MockTickerSearchService()
        let results = try await service.search(query: "apple", kinds: [.stock, .etf])
        #expect(results.contains { $0.ticker == "AAPL" })
        #expect(results.allSatisfy { $0.kind == .stock || $0.kind == .etf })
    }

    @Test func mockSearchIsCaseInsensitive() async throws {
        let service = MockTickerSearchService()
        let lower = try await service.search(query: "tesla", kinds: [.stock])
        let upper = try await service.search(query: "TESLA", kinds: [.stock])
        #expect(lower.map(\.ticker) == upper.map(\.ticker))
    }

    @Test func mockSearchRespectsKindFilter() async throws {
        let service = MockTickerSearchService()
        let onlyCrypto = try await service.search(query: "e", kinds: [.crypto])
        #expect(onlyCrypto.allSatisfy { $0.kind == .crypto })
    }

    @Test func mockSearchReturnsEmptyBelowMinLength() async throws {
        let service = MockTickerSearchService()
        let one = try await service.search(query: "a", kinds: [.stock])
        let empty = try await service.search(query: "", kinds: [.stock])
        let space = try await service.search(query: "  ", kinds: [.stock])
        #expect(one.isEmpty)
        #expect(empty.isEmpty)
        #expect(space.isEmpty)
    }

    @Test func mockSearchCapsResultsAtEight() async throws {
        let many = (0..<20).map {
            TickerSearchResult(ticker: "SYM\($0)", name: "Sample \($0)", kind: .stock)
        }
        let service = MockTickerSearchService(catalog: many)
        let results = try await service.search(query: "sam", kinds: [.stock])
        #expect(results.count <= 8)
    }

    @Test func mockSearchThrowsWhenConfigured() async {
        let service = MockTickerSearchService(error: .rateLimited)
        await #expect(throws: PricingError.rateLimited) {
            try await service.search(query: "apple", kinds: [.stock])
        }
    }

    @Test func resultIdIsStable() {
        let first = TickerSearchResult(ticker: "AAPL", name: "Apple", kind: .stock)
        let second = TickerSearchResult(ticker: "AAPL", name: "Apple", kind: .stock)
        #expect(first.id == second.id)
    }

    @Test func resultIdDistinguishesKinds() {
        let stock = TickerSearchResult(ticker: "XYZ", name: "X", kind: .stock)
        let crypto = TickerSearchResult(ticker: "XYZ", name: "X", kind: .crypto)
        #expect(stock.id != crypto.id)
    }
}

@MainActor
struct AddAssetSearchTests {
    @Test func applyingSuggestionFillsForm() async {
        let service = MockTickerSearchService()
        let vm = AddAssetViewModel(defaultCurrency: "EUR", searchService: service)
        let suggestion = TickerSearchResult(ticker: "AAPL", name: "Apple Inc.", kind: .stock, currencyCode: "USD")
        vm.applySuggestion(suggestion)
        #expect(vm.form.name == "Apple Inc.")
        #expect(vm.form.ticker == "AAPL")
        #expect(vm.form.kind == .stock)
        #expect(vm.form.currencyCode == "USD")
        #expect(vm.suggestions.isEmpty)
    }

    @Test func suggestionsEmptyWhenKindDoesNotSupportSearch() {
        let service = MockTickerSearchService()
        let vm = AddAssetViewModel(defaultCurrency: "EUR", searchService: service)
        vm.form.kind = .cash
        vm.form.name = "Livret A"
        vm.onNameChanged()
        // cash maps to empty kinds set → no search fired
        #expect(vm.suggestions.isEmpty)
    }
}
