// Screens/ScheduleWalkView.swift
import SwiftUI
import Combine

struct ScheduleWalkView: View {
    var petId: String
    var pet: Pet
    @Environment(\.dismiss) private var dismiss

    @State private var mode: SegmentedControl.Option = .list
    @State private var district: String = ""
    @State private var selectedDate: Date = .now
    @State private var selectedTime: String? = "10:00 AM"
    @State private var notes: String = ""
    @StateObject private var vm = ScheduleWalkViewModel()
    @State private var successMessage: String?
    @State private var selectedTimeDate: Date = {
        let cal = Calendar.current
        let now = Date()
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        let minute = comps.minute ?? 0
        let roundedMinute = minute < 15 ? 0 : (minute < 45 ? 30 : 0)
        let hourAdjust = minute < 45 ? 0 : 1
        let hour = ((comps.hour ?? 0) + hourAdjust) % 24
        return cal.date(bySettingHour: hour, minute: roundedMinute, second: 0, of: now) ?? now
    }()

    private let districts = ["Downtown","North Park","Hillcrest","Old Town","Mission Valley"]
    private let times = ["9:00 AM","9:30 AM","10:00 AM","10:30 AM","11:00 AM","11:30 AM"]

    private func timeString(from date: Date) -> String {
        let df = DateFormatter()
        df.locale = .current
        df.timeStyle = .short
        return df.string(from: date)
    }

    private func date(byApplying timeString: String, to baseDate: Date) -> Date? {
        let df = DateFormatter()
        df.locale = .current
        df.timeStyle = .short
        // Parse using time-only by trying different formats commonly used by .short in locales
        if let t = df.date(from: timeString) {
            let cal = Calendar.current
            let comps = cal.dateComponents([.hour, .minute], from: t)
            return cal.date(bySettingHour: comps.hour ?? 0, minute: comps.minute ?? 0, second: 0, of: baseDate)
        }
        return nil
    }

    private func formatted(date: Date?) -> String {
        guard let date else { return "your selected time" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Title з ім’ям пса
                Text("Schedule a Walk for \(pet.name)")
                    .font(AppFont.h1)
                    .padding(.top, 6)

                // Where?
                Text("Where?").font(AppFont.h1).padding(.top, 4)
                DistrictPicker(selection: $district, districts: districts)

                // When?
                Text("When?").font(AppFont.h1).padding(.top, 4)
                CalendarMonthView(selected: $selectedDate)

                // What Time?
                Text("What Time?").font(AppFont.h1)
                FlowLayout(times) { time in
                    PillButton(title: time, isSelected: selectedTime == time) {
                        selectedTime = time
                        if let newDate = date(byApplying: time, to: selectedDate) {
                            selectedTimeDate = newDate
                        }
                    }
                }

                // Custom time picker (allows any time)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Or pick any time")
                        .font(AppFont.body.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Image(systemName: "clock")
                            .foregroundStyle(.secondary)
                        DatePicker("", selection: $selectedTimeDate, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .onChange(of: selectedTimeDate) { newValue in
                                selectedTime = timeString(from: newValue)
                            }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color(.systemGray6))
                    .clipShape(Capsule())
                    .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                }

                Text("Notes (optional)")
                    .font(AppFont.h1)
                    .padding(.top, 4)
                TextField("Anything a walker should know...", text: $notes, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
                    .padding(12)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.cardStroke, lineWidth: 1)
                    }

                // CTA
                if let error = vm.errorMessage {
                    Text(error)
                        .font(AppFont.body)
                        .foregroundStyle(Color.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button {
                    Task {
                        let cal = Calendar.current
                        let timeComps = cal.dateComponents([.hour, .minute], from: selectedTimeDate)
                        let startAt = cal.date(bySettingHour: timeComps.hour ?? 0, minute: timeComps.minute ?? 0, second: 0, of: selectedDate) ?? selectedDate
                        do {
                            let walk = try await vm.createWalk(
                                petId: petId,
                                district: district.isEmpty ? districts.first ?? "" : district,
                                startAt: startAt,
                                notes: notes.isEmpty ? nil : notes
                            )
                            successMessage = "Walk request created for \(formatted(date: walk.startDate))"
                        } catch {
                            // error handled in vm.errorMessage
                        }
                    }
                } label: {
                    Text("Find Walkers")
                        .font(AppFont.button)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(.primary)
                        .background(Color.peachCTA)
                        .clipShape(Capsule())
                        .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                        .overlay {
                            if vm.isSubmitting { ProgressView().tint(.white) }
                        }
                }
                .disabled(vm.isSubmitting || district.isEmpty)
                .opacity(vm.isSubmitting || district.isEmpty ? 0.6 : 1.0)
                .padding(.vertical, 8)
            }
            .padding(16)
            .onAppear {
                // Initialize selectedTime to match the picker if needed
                let formatted = timeString(from: selectedTimeDate)
                if selectedTime == nil || selectedTime != formatted {
                    selectedTime = formatted
                }
            }
        }
        .background(Color.warmBG.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .alert("Walk Requested", isPresented: Binding(
            get: { successMessage != nil },
            set: { newValue in
                if !newValue { successMessage = nil }
            }
        ), actions: {
            Button("OK") {
                successMessage = nil
                dismiss()
            }
        }, message: {
            Text(successMessage ?? "")
        })
    }
}

@MainActor
final class ScheduleWalkViewModel: ObservableObject {
    @Published var isSubmitting = false
    @Published var errorMessage: String?

    private let service: WalkService

    init(service: WalkService = .shared) {
        self.service = service
    }

    func createWalk(petId: String, district: String, startAt: Date, notes: String?) async throws -> Walk {
        isSubmitting = true
        defer { isSubmitting = false }
        errorMessage = nil
        do {
            let walk = try await service.createWalk(petId: petId, district: district, startAt: startAt, notes: notes)
            return walk
        } catch {
            errorMessage = error.localizedDescription
            throw error
        }
    }
}

#Preview {
    NavigationStack { ScheduleWalkView(petId: "demo-id", pet: .init(name: "Buddy", breed: "Golden Retriever", ageYears: 3, photoName: "dog1")) }
}
