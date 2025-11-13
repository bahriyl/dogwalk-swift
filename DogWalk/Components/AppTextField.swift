// Components/AppTextField.swift
import SwiftUI

struct AppTextField<Content: View>: View {
    var title: String
    var placeholder: String
    var keyboard: UIKeyboardType = .default
    @Binding var text: String
    var trailing: () -> Content

    @FocusState private var focused: Bool

    init(title: String,
         placeholder: String,
         keyboard: UIKeyboardType = .default,
         text: Binding<String>,
         @ViewBuilder trailing: @escaping () -> Content = { EmptyView() }) {
        self.title = title
        self.placeholder = placeholder
        self.keyboard = keyboard
        self._text = text
        self.trailing = trailing
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title).font(AppFont.label).foregroundStyle(Color.textPrimary)
            HStack(spacing: Spacing.sm) {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .focused($focused)
                    .font(AppFont.body)
                    .foregroundStyle(Color.textPrimary)
                trailing()
            }
            .padding(.horizontal, 15).frame(height: 56)
            .background(Color.surface)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(focused ? Color.appPrimary : Color.fieldBorder, lineWidth: 1)
            )
            .shadow(color: focused ? Color.appPrimary.opacity(0.25) : .clear,
                    radius: focused ? 6 : 0, y: 0)
        }
    }
}

