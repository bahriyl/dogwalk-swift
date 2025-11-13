// Components/HistoryRow.swift
import SwiftUI

struct HistoryRow: View {
    var item: WalkHistoryItem
    var trailingAction: (() -> Void)? = nil
    var trailingLabel: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                avatar
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.walkerName).font(AppFont.body.weight(.semibold))
                    Text(dateLine).font(AppFont.body).foregroundStyle(.primary.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }

            Divider().overlay(Color.cardStroke)

            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "clock").foregroundStyle(.secondary)
                    Text("\(item.durationMin) min").font(AppFont.body)
                }

                Spacer()

                if let label = trailingLabel, let action = trailingAction {
                    Button(label, action: action)
                        .font(AppFont.body.weight(.semibold))
                        .foregroundStyle(Color.orange)
                        .padding(.horizontal, 8).padding(.vertical, 6)
                        .background(Color.peachCTA.opacity(0.16))
                        .clipShape(Capsule())
                }

                StatusBadge(title: statusText, status: item.status)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.cardStroke, lineWidth: 1))
        )
    }

    private var dateLine: String {
        let df = DateFormatter()
        df.dateFormat = "EEE, MMM dd 'at' h:mm a"
        return df.string(from: item.date)
    }

    private var statusText: String {
        switch item.status {
        case .scheduled: return "Scheduled"
        case .completed: return "Completed"
        case .canceled:  return "Canceled"
        }
    }

    private var avatar: some View {
        Group {
            if let n = item.petPhoto, let ui = UIImage(named: n) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Image(systemName: "pawprint.fill").resizable().scaledToFit().padding(10).foregroundStyle(.secondary)
            }
        }
        .frame(width: 56, height: 56)
        .background(Color.white)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
    }
}
