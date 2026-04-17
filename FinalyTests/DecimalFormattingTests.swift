import Foundation
import Testing
@testable import Finaly

struct DecimalFormattingTests {
    private let frenchLocale = Locale(identifier: "fr_FR")

    @Test func formatsEuroInFrenchLocale() {
        let value: Decimal = 1234.56
        let formatted = value.formattedAsCurrency(code: "EUR", locale: frenchLocale)
        #expect(formatted.contains("1"))
        #expect(formatted.contains("234"))
        #expect(formatted.contains("€"))
    }

    @Test func formatsCompactAboveOneMillion() {
        let value: Decimal = 1_500_000
        let formatted = value.formattedAsCurrency(code: "EUR", locale: frenchLocale, compact: true)
        #expect(formatted.contains("M"))
        #expect(formatted.contains("€"))
        #expect(!formatted.contains("000"))
    }

    @Test func formatsCompactAboveOneBillion() {
        let value: Decimal = 2_300_000_000
        let formatted = value.formattedAsCurrency(code: "EUR", locale: frenchLocale, compact: true)
        #expect(formatted.contains("Md"))
    }

    @Test func compactFallsBackToFullBelowOneThousand() {
        let value: Decimal = 999
        let formatted = value.formattedAsCurrency(code: "EUR", locale: frenchLocale, compact: true)
        #expect(!formatted.contains("k"))
        #expect(!formatted.contains("M"))
    }

    @Test func roundsCompactToOneDecimal() {
        let value: Decimal = 1_234_567
        let formatted = value.formattedAsCurrency(code: "EUR", locale: frenchLocale, compact: true)
        #expect(formatted.contains("1,2") || formatted.contains("1.2"))
    }
}
