// Screens/WalkHistoryView.swift
import SwiftUI
import Combine

struct WalkHistoryView: View {
    var role: UserRole

    private enum Tab: String, CaseIterable, Identifiable {
        case all, upcoming, completed, canceled
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: return "All"
            case .upcoming: return "Upcoming"
            case .completed: return "Completed"
            case .canceled: return "Canceled"
            }
        }
    }

    @State private var tab: Tab = .all
    @StateObject private var viewModel = WalkHistoryViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                tabs

                if viewModel.isLoading && viewModel.walks.isEmpty {
                    ProgressView("Loading walks...")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 32)
                } else if filteredWalks().isEmpty {
                    EmptyHistoryState(role: role)
                        .padding(.top, 24)
                } else {
                    ForEach(filteredWalks()) { walk in
                        WalkHistoryCard(
                            walk: walk,
                            role: role,
                            currentUserEmail: viewModel.userEmail,
                            isProcessing: viewModel.isProcessing(walk),
                            onConfirm: { application in
                                Task { await self.viewModel.confirm(walk: walk, application: application) }
                            },
                            onDecline: { application in
                                Task { await self.viewModel.decline(walk: walk, application: application) }
                            },
                            onCancel: {
                                Task { await self.viewModel.cancel(walk: walk) }
                            }
                        )
                    }
                }
            }
            .padding(16)
        }
        .background(Color.warmBG.ignoresSafeArea())
        .task { await viewModel.loadIfNeeded() }
        .refreshable { await viewModel.refresh() }
        .alert("Something went wrong", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 24, height: 24)
            Spacer()
            Text(role == .owner ? "My Walk Requests" : "My Walks")
                .font(AppFont.h1)
            Spacer()
            Color.clear.frame(width: 24, height: 24)
        }
        .padding(.horizontal, 4)
    }

    private var tabs: some View {
        HStack(spacing: 10) {
            ForEach(Tab.allCases) { t in
                Button {
                    tab = t
                } label: {
                    Text(t.title)
                        .font(AppFont.body.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(tab == t ? Color(.systemGray5) : Color(.systemGray6))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func filteredWalks() -> [Walk] {
        switch tab {
        case .all:
            return viewModel.walks
        case .upcoming:
            return viewModel.walks.filter { $0.isUpcoming && $0.status != .canceled }
        case .completed:
            return viewModel.walks.filter { $0.isCompleted }
        case .canceled:
            return viewModel.walks.filter { $0.status == .canceled }
        }
    }
}

// MARK: - Card

private struct WalkHistoryCard: View {
    let walk: Walk
    let role: UserRole
    let currentUserEmail: String?
    let isProcessing: Bool
    var onConfirm: (WalkApplication) -> Void
    var onDecline: (WalkApplication) -> Void
    var onCancel: () -> Void

    private var statusColor: Color {
        switch walk.status {
        case .open: return .blue
        case .pendingOwner: return .orange
        case .confirmed: return .green
        case .canceled, .declined: return .red
        }
    }

    private var statusText: String {
        walk.status.displayTitle
    }

    private var formattedStart: String {
        guard let date = walk.startDate else { return "Flexible" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private var myApplication: WalkApplication? {
        walk.application(for: currentUserEmail)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(walk.district)
                        .font(AppFont.h1)
                    Text(formattedStart)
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
                Text(statusText)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.15))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())
            }

            if role == .owner {
                ownerContent
            } else if let myApplication {
                applicationStatusRow(application: myApplication, showActions: false)
            } else if walk.walkerEmail == currentUserEmail {
                Text("You are assigned to this walk.")
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
            }

            if role == .owner && walk.status != .canceled && walk.status != .confirmed && walk.isUpcoming {
                Button(role: .destructive, action: onCancel) {
                    Text(isProcessing ? "Cancelling..." : "Cancel Request")
                        .font(AppFont.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .disabled(isProcessing)
                .opacity(isProcessing ? 0.6 : 1)
            }
        }
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: Radius.lg, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.lg).stroke(Color.cardStroke, lineWidth: 1) }
        .shadow(color: .black.opacity(0.04), radius: 6, y: 3)
    }

    @ViewBuilder
    private var ownerContent: some View {
        if walk.pendingApplications.isEmpty {
            Text("No walker applications yet.")
                .font(AppFont.body)
                .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("Applications")
                    .font(.headline)
                ForEach(walk.pendingApplications) { application in
                    applicationStatusRow(application: application, showActions: true)
                }
            }
        }
    }

    @ViewBuilder
    private func applicationStatusRow(application: WalkApplication, showActions: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(application.walkerEmail)
                    .font(AppFont.body.weight(.semibold))
                Spacer()
                Text(application.status.displayTitle)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray6))
                    .clipShape(Capsule())
            }

            if showActions {
                HStack(spacing: 12) {
                    Button {
                        onDecline(application)
                    } label: {
                        Text("Decline")
                            .font(AppFont.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(.primary)
                            .background(Color(.systemGray5))
                            .clipShape(Capsule())
                    }
                    Button {
                        onConfirm(application)
                    } label: {
                        Text("Accept")
                            .font(AppFont.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(.white)
                            .background(Color.coralAction)
                            .clipShape(Capsule())
                    }
                }
                .disabled(isProcessing)
                .opacity(isProcessing ? 0.6 : 1)
            }
        }
        .padding(12)
        .background(Color(.systemGray6).opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private extension WalkApplicationStatus {
    var displayTitle: String {
        switch self {
        case .pendingOwner: return "Pending"
        case .accepted: return "Accepted"
        case .declined: return "Declined"
        case .canceled: return "Canceled"
        }
    }
}

private struct EmptyHistoryState: View {
    var role: UserRole

    var body: some View {
        VStack(spacing: 14) {
            Image("dog-illustration")
                .resizable()
                .scaledToFit()
                .frame(width: 140, height: 140)
            Text(role == .owner ? "No walk requests yet" : "No walks to show")
                .font(AppFont.h1)
            Text(role == .owner ? "Create a request from the Book tab to see responses from walkers." : "Apply to available walks to see them listed here.")
                .font(AppFont.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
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
final class WalkHistoryViewModel: ObservableObject {
    @Published private(set) var walks: [Walk] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var userEmail: String?

    private let service: WalkService
    private let authService: AuthService
    private var hasLoaded = false
    @Published private var processingIDs: Set<String> = []

    init(service: WalkService = .shared, authService: AuthService = .shared) {
        self.service = service
        self.authService = authService
    }

    func loadIfNeeded() async {
        await ensureUserLoaded()
        guard !hasLoaded else { return }
        await load(force: true)
        hasLoaded = true
    }

    func refresh() async {
        await load(force: true)
    }

    private func load(force: Bool) async {
        await ensureUserLoaded()
        if isLoading && !force { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            walks = try await service.myWalks()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func confirm(walk: Walk, application: WalkApplication) async {
        await mutate(walkID: walk.id) { [weak self] in
            guard let self else { return }
            let updated = try await self.service.confirmApplication(
                walkId: walk.id,
                applicationId: application.id
            )
            self.replace(with: updated)
        }
    }

    func decline(walk: Walk, application: WalkApplication) async {
        await mutate(walkID: walk.id) { [weak self] in
            guard let self else { return }
            let updated = try await self.service.declineApplication(
                walkId: walk.id,
                applicationId: application.id
            )
            self.replace(with: updated)
        }
    }

    func cancel(walk: Walk) async {
        await mutate(walkID: walk.id) { [weak self] in
            guard let self else { return }
            let updated = try await self.service.cancelWalk(walkId: walk.id)
            self.replace(with: updated)
        }
    }

    func isProcessing(_ walk: Walk) -> Bool {
        processingIDs.contains(walk.id)
    }

    private func replace(with walk: Walk) {
        if let idx = walks.firstIndex(where: { $0.id == walk.id }) {
            walks[idx] = walk
        } else {
            walks.append(walk)
        }
    }

    private func mutate(walkID: String, operation: @escaping () async throws -> Void) async {
        guard !processingIDs.contains(walkID) else { return }
        processingIDs.insert(walkID)
        defer { processingIDs.remove(walkID) }
        do {
            try await operation()
        } catch {
            errorMessage = error.localizedDescription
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
    Group {
        NavigationStack { WalkHistoryView(role: .owner) }
        NavigationStack { WalkHistoryView(role: .walker) }
    }
    .appTheme()
}
