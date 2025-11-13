// Components/StatusBadge.swift
import SwiftUI

struct StatusBadge: View {
    var title: String
    var status: WalkHistoryStatus

    var body: some View {
        Text(title)
            .font(AppFont.body.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(bg)
            .clipShape(Capsule())
    }

    private var bg: Color {
        switch status {
        case .completed: return .statusGreen
        case .canceled:  return .statusRed
        case .scheduled: return .statusBlue
        }
    }
}
