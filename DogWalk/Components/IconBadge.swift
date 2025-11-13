// Components/IconBadge.swift
import SwiftUI

struct IconBadge: View {
    var systemName: String
    var tint: Color = .appPrimary

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 40, height: 40)
            .background(tint.opacity(0.12))
            .clipShape(Circle())
    }
}
