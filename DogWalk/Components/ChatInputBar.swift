// Components/ChatInputBar.swift
import SwiftUI

struct ChatInputBar: View {
    @Binding var text: String
    var onSend: () -> Void
    var onPickPhoto: (() -> Void)? = nil
    var onShareLocation: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            Menu {
                Button(action: { onPickPhoto?() }) {
                    Label("Photo", systemImage: "photo")
                }
                Button(action: { onShareLocation?() }) {
                    Label("Location", systemImage: "mappin.and.ellipse")
                }
            } label: {
                Image(systemName: "paperclip")
                    .padding(10)
                    .background(Color.white)
                    .clipShape(Circle())
                    .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
            }
            .menuStyle(.automatic)

            TextField("Type a message…", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(Color.white)
                .clipShape(Capsule())
                .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }

            Button(action: onSend) {
                Image(systemName: "paperplane.fill")
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.appPrimary)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Color.warmBG)
    }
}
