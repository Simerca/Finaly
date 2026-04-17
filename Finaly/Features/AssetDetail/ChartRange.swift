import Foundation

nonisolated enum ChartRange: String, CaseIterable, Identifiable, Sendable {
    case day = "J"
    case week = "1S"
    case month = "1M"
    case sixMonths = "6M"
    case year = "1A"
    case max = "MAX"

    var id: String { rawValue }
    var shortLabel: String { rawValue }

    var duration: TimeInterval? {
        switch self {
        case .day: 86_400
        case .week: 7 * 86_400
        case .month: 30 * 86_400
        case .sixMonths: 182 * 86_400
        case .year: 365 * 86_400
        case .max: nil
        }
    }

    func startDate(relativeTo now: Date = .now) -> Date? {
        duration.map { now.addingTimeInterval(-$0) }
    }

    var accessibilityLabel: String {
        switch self {
        case .day: "Un jour"
        case .week: "Une semaine"
        case .month: "Un mois"
        case .sixMonths: "Six mois"
        case .year: "Un an"
        case .max: "Historique complet"
        }
    }
}
