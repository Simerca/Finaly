import SwiftUI

nonisolated enum TrendSign: Sendable, Equatable {
    case up
    case down
    case flat
    case unknown

    init(value: Decimal) {
        if value > 0 { self = .up }
        else if value < 0 { self = .down }
        else { self = .flat }
    }

    var color: Color {
        switch self {
        case .up: .green
        case .down: .red
        case .flat, .unknown: .secondary
        }
    }

    var symbolName: String {
        switch self {
        case .up: "arrowtriangle.up.fill"
        case .down: "arrowtriangle.down.fill"
        case .flat, .unknown: "minus"
        }
    }

    var isKnown: Bool {
        self != .unknown
    }
}
