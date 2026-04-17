import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct AddAssetViewModelTests {
    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func submitWithValidFormInsertsAsset() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = "Apple"
        vm.form.kind = .stock
        vm.form.ticker = "aapl"
        vm.form.quantity = 10
        vm.form.costBasis = 150

        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.count == 1)
        #expect(fetched.first?.name == "Apple")
        #expect(fetched.first?.ticker == "AAPL")
        #expect(fetched.first?.kind == .stock)
        #expect(vm.saveError == nil)
        #expect(vm.didSaveAt != nil)
    }

    @Test func submitWithInvalidFormDoesNotInsert() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = ""

        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.isEmpty)
        #expect(vm.didSaveAt == nil)
        #expect(vm.saveError == .validation(.nameEmpty))
    }

    @Test func submittingTwoAssetsProducesDistinctIds() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = "A"
        vm.form.quantity = 1
        vm.form.costBasis = 10
        vm.submit(using: context)

        vm.form.name = "B"
        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.count == 2)
        #expect(Set(fetched.map(\.id)).count == 2)
    }

    @Test func persistsCustomCurrencyCode() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "USD")
        vm.form.name = "Tesla"
        vm.form.kind = .stock
        vm.form.quantity = 5
        vm.form.costBasis = 200
        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.first?.currencyCode == "USD")
    }

    @Test func cashAssetIsStoredWithQuantityOne() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = "Livret"
        vm.form.kind = .cash
        vm.form.costBasis = 5_000
        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.first?.quantity == 1)
        #expect(fetched.first?.costBasis == 5_000)
    }

    @Test func kindWithoutTickerSupportStoresNilTicker() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = "Maison"
        vm.form.kind = .realEstate
        vm.form.ticker = "ABC"
        vm.form.costBasis = 300_000
        vm.submit(using: context)

        let fetched = try context.fetch(FetchDescriptor<Asset>())
        #expect(fetched.first?.ticker == nil)
    }

    @Test func failedValidationClearsPreviousError() throws {
        let context = try makeContext()
        let vm = AddAssetViewModel(defaultCurrency: "EUR")
        vm.form.name = ""
        vm.submit(using: context)
        #expect(vm.saveError != nil)

        vm.form.name = "A"
        vm.form.quantity = 1
        vm.form.costBasis = 10
        vm.submit(using: context)
        #expect(vm.saveError == nil)
    }
}
