// Components/RatingDistributionView.swift
import SwiftUI

struct RatingDistributionView: View {
    var avg: Double
    var breakdown: [Int: Double] // 5→%,...
    var body: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your Average Rating")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.dashText)
                Text(String(format: "%.1f", avg))
                    .font(.system(size: 52, weight: .heavy))
                    .foregroundStyle(Color.dashText)

                // stars row
                HStack(spacing: 6) {
                    Group {
                        let roundedAvg = Int(round(avg))
                        ForEach(0..<5, id: \.self) { i in
                            Image(systemName: i < roundedAvg ? "star.fill" : "star")
                                .foregroundStyle(Color.dashAccent)
                        }
                    }
                    Spacer()
                    Text("\(totalReviews) reviews")
                        .font(AppFont.body).foregroundStyle(Color.dashSubText)
                }

                VStack(spacing: 10) {
                    ForEach(Array(stride(from: 5, through: 1, by: -1)), id: \.self) { star in
                        HStack {
                            Text("\(star)")
                                .font(AppFont.body).foregroundStyle(Color.dashSubText).frame(width: 18)
                            GeometryReader { geo in
                                let pctValue: Double = breakdown[Int(star)] ?? 0
                                let width = geo.size.width
                                let barWidth = width * CGFloat(pctValue)
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.dashAccent)
                                            .frame(width: barWidth)
                                    )
                            }
                            .frame(height: 10)
                            let percent = Int(round((breakdown[Int(star)] ?? 0) * 100))
                            Text("\(percent)%")
                                .font(AppFont.body).foregroundStyle(Color.dashSubText).frame(width: 44, alignment: .trailing)
                        }
                        .frame(height: 14)
                    }
                }
            }
        }
    }

    private var totalReviews: Int {
        Int(breakdown.values.reduce(0) { $0 + $1 } * 100) // purely cosmetic for mock
    }
}

