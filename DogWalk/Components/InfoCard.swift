// Components/InfoCard.swift
import SwiftUI

struct InfoCard<Content: View>: View {
    var title: String?
    var trailing: AnyView? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if title != nil || trailing != nil {
                HStack {
                    if let title { Text(title).font(.title3.weight(.semibold)) }
                    Spacer()
                    if let trailing { trailing }
                }
            }
            content()
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.xl).stroke(Color.cardStroke, lineWidth: 1) }
        .shadow(color: .black.opacity(0.05), radius: 10, y: 5)
    }
}
