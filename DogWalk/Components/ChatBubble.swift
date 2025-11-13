// Components/ChatBubble.swift
import SwiftUI
import MapKit

struct ChatBubble: View {
    var message: ChatMessage

    var body: some View {
        HStack {
            if message.isMe { Spacer(minLength: 48) }
            content
            if !message.isMe { Spacer(minLength: 48) }
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private var content: some View {
        switch message.kind {
        case .text(let text):
            Text(text)
                .font(AppFont.body)
                .padding(Spacing.md)
                .background(message.isMe ? Color.appPrimary : Color.white)
                .foregroundStyle(message.isMe ? .white : .textPrimary)
                .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
                .overlay {
                    if !message.isMe {
                        RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1)
                    }
                }

        case .photo(let asset):
            VStack(spacing: 6) {
                Image(asset)
                    .resizable().scaledToFill()
                    .frame(maxWidth: 260, minHeight: 180).clipped()
                    .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
                Text("He's very excited!")
                    .font(AppFont.body)
                    .foregroundStyle(.primary.opacity(0.8))
            }
            .padding(6)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }

        case .location(let title):
            VStack(spacing: 8) {
                Map(initialPosition: .region(.init(center: CLLocationCoordinate2D(latitude: 49.8397, longitude: 24.0297),
                                                   span: .init(latitudeDelta: 0.05, longitudeDelta: 0.05))))
                    .frame(width: 260, height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
                Button {
                    // open map / deep-link mock
                } label: {
                    Text(title)
                        .font(AppFont.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                }
                .buttonStyle(.plain)
            }
            .padding(6)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
        }
    }
}
