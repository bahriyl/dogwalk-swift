// Components/DistrictPicker.swift
import SwiftUI

struct DistrictPicker: View {
    @Binding var selection: String
    var districts: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Select your district").font(AppFont.label)
            Menu {
                ForEach(districts, id: \.self) { d in
                    Button(d) { selection = d }
                }
            } label: {
                HStack {
                    Text(selection.isEmpty ? "Choose a district" : selection)
                        .foregroundColor(selection.isEmpty ? .secondary : .primary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(height: 56).padding(.horizontal, 16)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
            }
        }
    }
}

