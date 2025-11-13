// Components/SelectableChip.swift
import SwiftUI

struct SelectableChip: View {
    var title: String
    var isSelected: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(title)
                .font(AppFont.body.weight(.semibold))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(isSelected ? Color.mintChip : .white)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }
}
