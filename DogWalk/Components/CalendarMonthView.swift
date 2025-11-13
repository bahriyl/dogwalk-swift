// Components/CalendarMonthView.swift
import SwiftUI

struct CalendarMonthView: View {
    @Binding var selected: Date
    @State private var displayedMonth: Date = Date()

    private let cal = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: { displayedMonth = cal.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth }, label: {
                    Image(systemName: "chevron.left")
                })
                Spacer()
                Text(monthTitle(displayedMonth))
                    .font(AppFont.h1)
                Spacer()
                Button(action: { displayedMonth = cal.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth }, label: {
                    Image(systemName: "chevron.right")
                })
            }
            .padding(.horizontal, 8)

            HStack {
                ForEach(["Su","Mo","Tu","We","Th","Fr","Sa"], id: \.self) {
                    Text($0).font(AppFont.label).frame(maxWidth: .infinity)
                        .foregroundStyle(.secondary)
                }
            }

            let days = makeDays(for: displayedMonth)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(days, id: \.self) { day in
                    if let day = day {
                        DayCell(date: day,
                                isSelected: cal.isDate(day, inSameDayAs: selected)) {
                            selected = day
                        }
                    } else {
                        Rectangle().fill(.clear).frame(height: 40)
                    }
                }
            }
            .padding(.bottom, 4)
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
        .onAppear { displayedMonth = beginningOfMonth(selected) }
    }

    private func monthTitle(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "LLLL yyyy"
        return f.string(from: date).capitalized
    }

    private func beginningOfMonth(_ date: Date) -> Date {
        cal.date(from: cal.dateComponents([.year,.month], from: date)) ?? date
    }

    private func makeDays(for month: Date) -> [Date?] {
        let startOfMonth = beginningOfMonth(month)
        let range = cal.range(of: .day, in: .month, for: month) ?? 1..<31
        let firstWeekday = cal.component(.weekday, from: startOfMonth) // 1..7
        var grid: [Date?] = Array(repeating: nil, count: firstWeekday - 1)
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                grid.append(date)
            }
        }
        return grid
    }

    // inner cell
    struct DayCell: View {
        let date: Date
        let isSelected: Bool
        var onTap: () -> Void
        private let cal = Calendar.current

        var body: some View {
            Button(action: onTap) {
                Text("\(cal.component(.day, from: date))")
                    .font(AppFont.body)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(isSelected ? Color.tealPill : Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 12).stroke(Color.cardStroke, lineWidth: 1) }
            }
            .buttonStyle(.plain)
        }
    }
}
