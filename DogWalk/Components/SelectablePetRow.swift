// Components/SelectablePetRow.swift
import SwiftUI

struct SelectablePetRow: View {
    enum Style { case mint, blue }

    var pet: Pet
    var style: Style = .mint
    var isSelected: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                avatar
                VStack(alignment: .leading, spacing: 4) {
                    Text(pet.name).font(AppFont.h1)
                    Text("\(pet.breed), \(pet.ageYears) years old")
                        .font(AppFont.body)
                        .foregroundStyle(.primary.opacity(0.7))
                }
                Spacer()
                radio
            }
            .padding(16)
            .background(style == .mint ? Color.petMint : Color.petBlue)
            .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }

    private var avatar: some View {
        Group {
            if let image = pet.uiImage {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let name = pet.photoName, let ui = UIImage(named: name) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Image(systemName: "dog.fill")
                    .resizable()
                    .scaledToFit()
                    .padding(8)
                    .foregroundStyle(.secondary)
                    .background(.white)
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
    }

    private var radio: some View {
        ZStack {
            Circle().stroke(Color.gray.opacity(0.5), lineWidth: 2)
            if isSelected { Circle().fill(Color.appPrimary).padding(5) }
        }
        .frame(width: 28, height: 28)
    }
}
