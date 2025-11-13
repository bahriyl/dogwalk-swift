// Components/DarkSegmented.swift
import SwiftUI

struct DarkSegmented: View {
    @Binding var selection: TimeScope
    var body: some View {
        HStack(spacing: 8) {
            ForEach(TimeScope.allCases) { scope in
                Button {
                    selection = scope
                } label: {
                    Text(scope.title)
                        .font(AppFont.body.weight(.semibold))
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(selection == scope ? Color.dashCardHi : Color.clear)
                        .clipShape(Capsule())
                        .overlay {
                            Capsule().stroke(Color.white.opacity(selection == scope ? 0.12 : 0.08), lineWidth: 1)
                        }
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Color.white.opacity(0.06))
        .clipShape(Capsule())
    }
}
