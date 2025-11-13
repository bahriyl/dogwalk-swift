// Components/RatingStar.swift
import SwiftUI

struct RatingStar: View {
    var filled: Bool
    var size: CGFloat = 44
    var body: some View {
        Image(systemName: filled ? "star.fill" : "star")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(filled ? Color.orange : Color.orange.opacity(0.35))
            .shadow(color: .black.opacity(filled ? 0.08 : 0), radius: 4, y: 2)
            .accessibilityHidden(true)
    }
}
