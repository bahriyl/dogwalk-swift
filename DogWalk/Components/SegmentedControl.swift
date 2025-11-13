// Components/SegmentedControl.swift
import SwiftUI

struct SegmentedControl: View {
    enum Option: String, CaseIterable { case list = "List View" }
    @Binding var selection: Option

    var body: some View {
        HStack(spacing: 0) {
            Button {
                selection = .list
            } label: {
                Text(Option.list.rawValue)
                    .font(AppFont.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(.white)
                    .clipShape(Capsule())
                    .overlay {
                        Capsule().stroke(Color.cardStroke, lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(6)
        .background(Color.gray.opacity(0.12))
        .clipShape(Capsule())
        .overlay { Capsule().stroke(Color.cardStroke.opacity(0.8), lineWidth: 1) }
    }
}
