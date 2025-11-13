// Components/AppButton.swift
import SwiftUI

struct AppButton: View {
    var title: String
    var action: () -> Void
    var disabled: Bool = false
    var foregroundColor: Color? = nil
    var backgroundColor: Color? = nil

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.button)
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(foregroundColor ?? Color.textPrimary)
                .background(backgroundColor ?? Color.appPrimary)
                .clipShape(Capsule())
        }
        .disabled(disabled)
        .opacity(disabled ? 0.6 : 1.0)
    }
}
