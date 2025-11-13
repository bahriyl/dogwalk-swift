// Screens/WalkerDashboardView.swift
import SwiftUI

struct WalkerDashboardView: View {
    @State private var scope: TimeScope = .week
    @State private var stats: WalkerStats = Mock.week

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Top bar
                HStack {
                    Color.clear.frame(width: 24, height: 24)
                    Spacer()
                    Text("Dashboard").font(AppFont.h1)
                    Spacer()
                    Color.clear.frame(width: 24, height: 24)
                }
                .padding(.horizontal, 4)

                DarkSegmented(selection: $scope)
                    .onChange(of: scope) { _, new in
                        switch new {
                        case .week:  stats = Mock.week
                        case .month: stats = Mock.month
                        case .all:   stats = Mock.all
                        }
                    }

                // Tiles
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    MetricTile(title: "Earnings",    value: currency(stats.earnings), systemIcon: "banknote")
                    MetricTile(title: "Total Walks", value: "\(stats.totalWalks)",     systemIcon: "figure.walk")
                    MetricTile(title: "Time Walked", value: minutesToH(stats.minutesWalked), systemIcon: "clock")
                    MetricTile(title: "Avg Rating",  value: String(format: "%.1f", stats.avgRating), systemIcon: "star.fill")
                }

                // Walks over time
                DashboardCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Walks Over Time").font(.title3.weight(.semibold)).foregroundStyle(Color.dashText)
                        Text(scope.title).font(AppFont.body).foregroundStyle(Color.dashSubText)
                        Rectangle()
                            .fill(.clear)
                            .frame(height: 160)
                            .overlay(
                                DashLineChart(values: stats.series,
                                              labels: xLabels(for: scope))
                            )
                            .padding(.top, 6)

                        // x-axis labels
                        HStack {
                            ForEach(xLabels(for: scope), id: \.self) { l in
                                Text(l).font(AppFont.body).foregroundStyle(Color.dashSubText)
                                Spacer(minLength: 0)
                            }
                        }
                        .padding(.top, 6)
                    }
                }

                // Ratings
                RatingDistributionView(avg: stats.avgRating, breakdown: stats.ratingBreakdown)
            }
            .padding(16)
        }
        .background(Color.dashBG.ignoresSafeArea())
        .preferredColorScheme(.dark) // force dark to match mock
    }

    // MARK: helpers
    private func currency(_ amount: Decimal) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.currencyCode = "USD"
        return nf.string(from: amount as NSDecimalNumber) ?? "$0.00"
    }

    private func minutesToH(_ m: Int) -> String {
        "\(m/60)h \(m%60)m"
    }

    private func xLabels(for scope: TimeScope) -> [String] {
        switch scope {
        case .week:  return ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
        case .month: return ["W1","W2","W3","W4"]
        case .all:   return ["2023","2024","2025"]
        }
    }
}

private enum Mock {
    static let week = WalkerStats(
        earnings: 245.50, totalWalks: 12, minutesWalked: 510,
        avgRating: 4.8, ratingBreakdown: [5:0.70, 4:0.22, 3:0.05, 2:0.01, 1:0.02],
        series: [10,8,9,6,3,11,12]
    )
    static let month = WalkerStats(
        earnings: 910.10, totalWalks: 42, minutesWalked: 1940,
        avgRating: 4.7, ratingBreakdown: [5:0.68, 4:0.23, 3:0.06, 2:0.02, 1:0.01],
        series: [8,11,9,10,12,14,13,16,12,11,10,15,17,18]
    )
    static let all = WalkerStats(
        earnings: 12840.00, totalWalks: 710, minutesWalked: 30210,
        avgRating: 4.8, ratingBreakdown: [5:0.72, 4:0.20, 3:0.05, 2:0.02, 1:0.01],
        series: [120,140,180]
    )
}

#Preview {
    WalkerDashboardView()
        .appTheme()
}
