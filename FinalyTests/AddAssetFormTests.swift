import Foundation
import Testing
@testable import Finaly

struct AddAssetFormTests {
    @Test func rejectsEmptyName() {
        var form = AddAssetForm()
        form.quantity = 1
        form.costBasis = 10
        let result = form.validated()
        #expect(result == .failure(.nameEmpty))
    }

    @Test func rejectsWhitespaceOnlyName() {
        var form = AddAssetForm()
        form.name = "   "
        form.quantity = 1
        form.costBasis = 10
        #expect(form.validated() == .failure(.nameEmpty))
    }

    @Test func rejectsZeroQuantityForQuantityKinds() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.kind = .stock
        form.quantity = 0
        form.costBasis = 150
        #expect(form.validated() == .failure(.quantityNonPositive))
    }

    @Test func rejectsNegativeQuantity() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.quantity = -1
        form.costBasis = 100
        #expect(form.validated() == .failure(.quantityNonPositive))
    }

    @Test func acceptsZeroCostBasis() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.quantity = 1
        form.costBasis = 0
        #expect(form.isSubmittable)
    }

    @Test func rejectsNegativeCostBasis() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.quantity = 1
        form.costBasis = -5
        #expect(form.validated() == .failure(.costBasisNegative))
    }

    @Test func rejectsUnknownCurrency() {
        var form = AddAssetForm(defaultCurrency: "EUR")
        form.name = "A"
        form.quantity = 1
        form.costBasis = 10
        form.currencyCode = "XYZ"
        #expect(form.validated() == .failure(.currencyInvalid))
    }

    @Test func acceptsCommonCurrencies() {
        for code in ["EUR", "USD", "GBP", "JPY", "CHF"] {
            var form = AddAssetForm(defaultCurrency: code)
            form.name = "A"
            form.quantity = 1
            form.costBasis = 10
            #expect(form.isSubmittable, "Expected \(code) to be accepted")
        }
    }

    @Test func stripsTickerWhenKindDoesNotSupport() {
        var form = AddAssetForm()
        form.name = "Appartement"
        form.kind = .realEstate
        form.ticker = "XYZ"
        form.costBasis = 300_000
        guard case .success(let v) = form.validated() else {
            Issue.record("expected success")
            return
        }
        #expect(v.ticker == nil)
    }

    @Test func uppercasesAndTrimsTicker() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.kind = .stock
        form.ticker = "  aapl  "
        form.quantity = 1
        form.costBasis = 100
        guard case .success(let v) = form.validated() else {
            Issue.record("expected success")
            return
        }
        #expect(v.ticker == "AAPL")
    }

    @Test func emptyTickerStaysNil() {
        var form = AddAssetForm()
        form.name = "Apple"
        form.kind = .stock
        form.ticker = "   "
        form.quantity = 1
        form.costBasis = 100
        guard case .success(let v) = form.validated() else {
            Issue.record("expected success")
            return
        }
        #expect(v.ticker == nil)
    }

    @Test func forcesQuantityToOneForCash() {
        var form = AddAssetForm()
        form.name = "Livret A"
        form.kind = .cash
        form.quantity = 0
        form.costBasis = 10_000
        guard case .success(let v) = form.validated() else {
            Issue.record("expected success for cash")
            return
        }
        #expect(v.quantity == 1)
    }

    @Test func forcesQuantityToOneForRealEstate() {
        var form = AddAssetForm()
        form.name = "Maison Paris"
        form.kind = .realEstate
        form.quantity = 0
        form.costBasis = 500_000
        guard case .success(let v) = form.validated() else {
            Issue.record("expected success for real estate")
            return
        }
        #expect(v.quantity == 1)
    }

    @Test func isSubmittableBecomesTrueOnceNameAndQuantityAreFilled() {
        var form = AddAssetForm()
        #expect(!form.isSubmittable)
        form.name = "A"
        #expect(!form.isSubmittable)
        form.quantity = 1
        #expect(form.isSubmittable)
    }
}
