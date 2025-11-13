// Components/DetailRow.swift
import SwiftUI

struct DetailRow: View {
    var icon: String
    var title: String
    var value: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(systemName: icon, tint: .appPrimary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(AppFont.body).foregroundStyle(.primary.opacity(0.7))
                Text(value).font(.title3.weight(.semibold))
            }
            Spacer()
        }
    }
}
