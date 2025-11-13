// Components/PillButton.swift
import SwiftUI

struct PillButton: View {
    var title: String
    var isSelected: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.body.weight(.semibold))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(isSelected ? Color.tealPill : Color.white)
                .foregroundStyle(isSelected ? Color.textPrimary : Color.textPrimary)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                .shadow(color: Color.black.opacity(isSelected ? 0.05 : 0), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}
