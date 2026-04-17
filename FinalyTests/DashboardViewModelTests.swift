import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct DashboardViewModelTests {
    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func reportsEmptyStateWhenNoAssets() {
        let vm = DashboardViewModel()
        vm.refresh(from: [])
        #expect(vm.isEmpty)
        #expect(vm.summary.netWorth == 0)
    }

    @Test func projectsHeroAndAllocationFromAssets() throws {
        let context = try makeContext()
        let stock = Asset(name: "A", kind: .stock, quantity: 10, costBasis: 100)
        let cash = Asset(name: "Cash", kind: .cash, quantity: 1, costBasis: 500)
        [stock, cash].forEach(context.insert)

        let vm = DashboardViewModel()
        vm.refresh(from: [stock, cash])

        #expect(!vm.isEmpty)
        #expect(vm.summary.netWorth == 1_500)
        #expect(vm.summary.allocation.count == 2)
        #expect(vm.summary.rows.count == 2)
    }

    @Test func sortsRowsByValueDescending() throws {
        let context = try makeContext()
        let small = Asset(name: "Small", kind: .stock, quantity: 1, costBasis: 10)
        let big = Asset(name: "Big", kind: .etf, quantity: 10, costBasis: 200)
        [small, big].forEach(context.insert)

        let vm = DashboardViewModel()
        vm.refresh(from: [small, big])

        #expect(vm.summary.rows.map(\.name) == ["Big", "Small"])
    }
}
