import Foundation
import SwiftUI

nonisolated enum AssetKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case stock
    case etf
    case crypto
    case realEstate
    case cash
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stock: "Actions"
        case .etf: "ETF"
        case .crypto: "Crypto"
        case .realEstate: "Immobilier"
        case .cash: "Liquidités"
        case .other: "Autre"
        }
    }

    var symbolName: String {
        switch self {
        case .stock: "chart.line.uptrend.xyaxis"
        case .etf: "chart.bar.fill"
        case .crypto: "bitcoinsign.circle.fill"
        case .realEstate: "house.fill"
        case .cash: "banknote.fill"
        case .other: "square.grid.2x2.fill"
        }
    }

    var supportsTicker: Bool {
        switch self {
        case .stock, .etf, .crypto: true
        case .realEstate, .cash, .other: false
        }
    }

    var forcesSingleQuantity: Bool {
        switch self {
        case .cash, .realEstate: true
        case .stock, .etf, .crypto, .other: false
        }
    }

    var showsQuantity: Bool { !forcesSingleQuantity }

    var costBasisLabel: LocalizedStringKey {
        switch self {
        case .stock, .etf: "Prix de revient par part"
        case .crypto: "Prix de revient unitaire"
        case .realEstate: "Valeur d'acquisition"
        case .cash: "Montant"
        case .other: "Prix de revient unitaire"
        }
    }

    var identitySectionTitle: LocalizedStringKey {
        switch self {
        case .realEstate: "Bien"
        case .cash: "Compte"
        case .stock, .etf, .crypto, .other: "Identité"
        }
    }

    var tickerPlaceholder: String {
        switch self {
        case .crypto: "BTC"
        default: "AAPL"
        }
    }
}
