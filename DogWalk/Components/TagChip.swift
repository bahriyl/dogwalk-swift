// Components/TagChip.swift
import SwiftUI

struct TagChip: View {
    var title: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.body.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(isSelected ? Color.peachCTA.opacity(0.22) : Color.white)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }
}
