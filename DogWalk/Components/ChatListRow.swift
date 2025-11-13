// Components/ChatListRow.swift
import SwiftUI

struct ChatListRow: View {
    var thread: ChatThread

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "person.circle.fill")
                    .resizable().scaledToFit()
                    .frame(width: 44, height: 44)
                    .foregroundStyle(.secondary)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())

                if thread.isOnline {
                    Circle().fill(Color.green)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .offset(x: 2, y: 2)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(thread.peerName).font(AppFont.h1)
                Text(thread.lastMessage)
                    .font(AppFont.body)
                    .foregroundStyle(.primary.opacity(0.7))
                    .lineLimit(1)
            }

            Spacer()

            VStack(spacing: 6) {
                Text(thread.timeLabel)
                    .font(AppFont.body)
                    .foregroundStyle(.primary.opacity(0.6))
                if thread.unread > 0 {
                    Text("\(thread.unread)")
                        .font(AppFont.body)
                        .padding(6)
                        .background(Color.appPrimary)
                        .foregroundStyle(.white)
                        .clipShape(Circle())
                }
            }
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
    }
}
