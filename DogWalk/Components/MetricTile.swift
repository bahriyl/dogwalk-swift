// Components/MetricTile.swift
import SwiftUI

struct MetricTile: View {
    var title: String
    var value: String
    var systemIcon: String

    var body: some View {
        DashboardCard {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: systemIcon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.dashAccent)
                    .frame(width: 36, height: 36)
                    .background(Color.dashAccentDim)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(AppFont.body).foregroundStyle(Color.dashSubText)
                    Text(value).font(.title2.weight(.semibold)).foregroundStyle(Color.dashText)
                }
                Spacer()
            }
        }
    }
}
