// Screens/AvailableWalksView.swift
import SwiftUI
import Combine

struct AvailableWalksView: View {
    enum DayFilter: Hashable { case today, tomorrow, date(Date) }

    @StateObject private var viewModel = AvailableWalksViewModel()
    @State private var readyToWork = true
    @State private var selectedDistricts: Set<String> = []
    @State private var filter: DayFilter = .today
    @State private var showDatePicker = false

    private let districts = ["Downtown","North Park","Hillcrest","College","Old Town","Mission Valley"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                header
                readyToggle
                districtPicker
                filterChips

                VStack(spacing: 16) {
                    if viewModel.isLoading && viewModel.walks.isEmpty {
                        ProgressView("Loading walks...")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 24)
                    } else {
                        let items = filteredWalks()
                        if items.isEmpty {
                            EmptyAvailableState()
                                .padding(.top, 16)
                        } else {
                            ForEach(items) { walk in
                                AvailableWalkCard(
                                    walk: walk,
                                    isApplied: viewModel.hasApplied(walk),
                                    isProcessing: viewModel.isProcessing(walk)
                                ) {
                                    Task { await viewModel.apply(for: walk) }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 24)
            }
            .padding(16)
        }
        .background(Color.warmBG.ignoresSafeArea())
        .onAppear {
            if selectedDistricts.isEmpty {
                selectedDistricts = Set(districts)
            }
        }
        .task { await viewModel.loadIfNeeded() }
        .refreshable { await viewModel.refresh() }
        .sheet(isPresented: $showDatePicker) {
            DatePicker(
                "Pick a date",
                selection: Binding(
                    get: { selectedDate },
                    set: { filter = .date($0) }
                ),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .padding()
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack {
            Color.clear.frame(width: 24, height: 24)
            Spacer()
            Text("Available Walks").font(AppFont.h1)
            Spacer()
            Color.clear.frame(width: 24, height: 24)
        }
        .padding(.horizontal, 4)
    }

    private var readyToggle: some View {
        HStack(spacing: 12) {
            Image(systemName: "pawprint")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background(Color.white)
                .clipShape(Circle())
                .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }

            Text("Ready to Work").font(AppFont.body.weight(.semibold))
            Spacer()
            Toggle("", isOn: $readyToWork).labelsHidden()
        }
        .padding(14)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
    }

    private var districtPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Your Districts").font(AppFont.label)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(districts, id: \.self) { district in
                        SelectableChip(
                            title: district,
                            isSelected: selectedDistricts.contains(district)
                        ) {
                            if selectedDistricts.contains(district) {
                                selectedDistricts.remove(district)
                            } else {
                                selectedDistricts.insert(district)
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var filterChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Filter By").font(AppFont.label)
            HStack(spacing: 10) {
                filterChip("Today", isOn: filter == .today) { filter = .today }
                filterChip("Tomorrow", isOn: filter == .tomorrow) { filter = .tomorrow }
                filterChip("Date", isOn: isDateSelected) { showDatePicker = true }
            }
        }
    }

    private func filterChip(_ title: String, isOn: Bool, _ tap: @escaping () -> Void) -> some View {
        PillButton(title: title, isSelected: isOn, action: tap)
    }

    // MARK: - Filtering helpers

    private var selectedDate: Date {
        switch filter {
        case .today: return Calendar.current.startOfDay(for: Date())
        case .tomorrow:
            let today = Calendar.current.startOfDay(for: Date())
            return Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
        case .date(let date): return date
        }
    }

    private var isDateSelected: Bool {
        if case .date = filter { return true }
        return false
    }

    private func filteredWalks() -> [Walk] {
        let cal = Calendar.current
        return viewModel.walks.filter { walk in
            (selectedDistricts.isEmpty || selectedDistricts.contains(walk.district)) &&
            (walk.startDate.map { cal.isDate($0, inSameDayAs: selectedDate) } ?? true) &&
            (readyToWork ? walk.isOpenForApplications : true)
        }
        .sorted { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }
    }
}

// MARK: - Card

private struct AvailableWalkCard: View {
    var walk: Walk
    var isApplied: Bool
    var isProcessing: Bool
    var onApply: () -> Void

    private var timeString: String {
        guard let start = walk.startDate else { return "Flexible" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: start)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "dog.fill")
                    .font(.system(size: 24))
                    .frame(width: 52, height: 52)
                    .background(Color.white)
                    .clipShape(Circle())
                    .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 6) {
                    Text("District: \(walk.district)")
                        .font(AppFont.h1)
                    Label(timeString, systemImage: "clock")
                        .font(AppFont.body)
                        .foregroundStyle(.secondary)
                    Text("Owner: \(walk.ownerEmail)")
                        .font(AppFont.body)
                        .foregroundStyle(.secondary)
                    if let notes = walk.notes, !notes.isEmpty {
                        Text(notes)
                            .font(AppFont.body)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
            }

            Button(action: onApply) {
                HStack {
                    if isProcessing {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(isApplied ? "Applied" : "Apply for Walk")
                }
                .font(AppFont.button)
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(.white)
                .background(isApplied ? Color.gray : Color.coralAction)
                .clipShape(Capsule())
            }
            .disabled(isApplied || isProcessing || !walk.isOpenForApplications)
            .opacity((isApplied || !walk.isOpenForApplications) ? 0.6 : 1)
        }
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
        .shadow(color: .black.opacity(0.04), radius: 6, y: 3)
    }
}

private struct EmptyAvailableState: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
                .padding(16)
                .background(Color.gray.opacity(0.1))
                .clipShape(Circle())

            Text("No Walks Found").font(AppFont.h1)
            Text("There are no available walks matching your filters. Try adjusting your districts or date!")
                .font(AppFont.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary.opacity(0.7))
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
    }
}

// MARK: - ViewModel

@MainActor
final class AvailableWalksViewModel: ObservableObject {
    @Published private(set) var walks: [Walk] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var userEmail: String?

    private let service: WalkService
    private let authService: AuthService
    private var hasLoaded = false
    @Published private var processingWalkIDs: Set<String> = []

    init(service: WalkService = .shared, authService: AuthService = .shared) {
        self.service = service
        self.authService = authService
    }

    func loadIfNeeded() async {
        await ensureUserLoaded()
        guard !hasLoaded else { return }
        await refresh()
        hasLoaded = true
    }

    func refresh() async {
        await load(force: true)
    }

    func load(force: Bool = false) async {
        await ensureUserLoaded()
        if isLoading { return }
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil
        do {
            walks = try await service.availableWalks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func apply(for walk: Walk) async {
        guard !processingWalkIDs.contains(walk.id) else { return }
        processingWalkIDs.insert(walk.id)
        defer { processingWalkIDs.remove(walk.id) }
        do {
            let result = try await service.apply(for: walk.id)
            replace(with: result.walk)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func hasApplied(_ walk: Walk) -> Bool {
        walk.hasActiveApplication(for: userEmail)
    }

    func isProcessing(_ walk: Walk) -> Bool {
        processingWalkIDs.contains(walk.id)
    }

    private func replace(with updated: Walk) {
        if let idx = walks.firstIndex(where: { $0.id == updated.id }) {
            walks[idx] = updated
        } else {
            walks.append(updated)
        }
    }

    private func ensureUserLoaded() async {
        if userEmail != nil { return }
        if let user = await authService.restoreSession() {
            userEmail = user.email
        }
    }
}

#Preview {
    AvailableWalksView()
}
