import Foundation

enum TimeScope: String, CaseIterable, Identifiable {
    case week, month, all
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week:  return "This Week"
        case .month: return "This Month"
        case .all:   return "All Time"
        }
    }
}

struct WalkerStats {
    var earnings: Decimal
    var totalWalks: Int
    var minutesWalked: Int
    var avgRating: Double
    /// ratingBreakdown: star → share (0.0…1.0). Example: [5:0.70, 4:0.22, …]
    var ratingBreakdown: [Int: Double]
    /// series for the chart (length depends on scope)
    var series: [Double]
}
