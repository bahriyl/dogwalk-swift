// Components/AppTextArea.swift
import SwiftUI

struct AppTextArea: View {
    var title: String
    var placeholder: String
    @Binding var text: String
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title).font(AppFont.label)
            TextEditor(text: $text)
                .focused($focused)
                .frame(minHeight: 120)
                .padding(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                .background(Color.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md)
                        .stroke(focused ? Color.appPrimary : Color.fieldBorder, lineWidth: 1)
                )
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .foregroundStyle(Color.textSecondary)
                            .padding(.top, 20).padding(.leading, 16)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}
