import SwiftUI

extension AssetKind {
    var accentColor: Color {
        switch self {
        case .stock: .blue
        case .etf: .indigo
        case .crypto: .orange
        case .realEstate: .brown
        case .cash: .green
        case .other: .gray
        }
    }
}
