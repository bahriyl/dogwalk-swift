// DesignSystem/Theme.swift
import SwiftUI

struct AppTheme: ViewModifier {
    func body(content: Content) -> some View {
        content
            .tint(.appPrimary)
            .foregroundStyle(Color.textPrimary)
            .background(Color.appBG)
    }
}
extension View { func appTheme() -> some View { modifier(AppTheme()) } }
