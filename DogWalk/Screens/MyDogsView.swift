import SwiftUI
import Combine

struct MyDogsView: View {
    @StateObject private var viewModel = MyDogsViewModel()
    @State private var showAdd = false
    @State private var editTarget: DogProfile?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.warmBG.ignoresSafeArea()

            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header

                        if !viewModel.dogs.isEmpty {
                            LazyVStack(spacing: 12) {
                                ForEach(viewModel.dogs) { dog in
                                    DogCard(dog: dog)
                                        .contentShape(Rectangle())
                                        .onTapGesture { editTarget = dog }
                                        .contextMenu {
                                            Button(role: .destructive) {
                                                Task { await viewModel.delete(dog: dog) }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                            .padding(.top, 4)
                        } else {
                            Color.clear.frame(height: 1)
                        }
                    }
                    .padding(16)
                    .frame(minHeight: proxy.size.height + 1, alignment: .top)
                }
                .scrollIndicators(.hidden)
                .refreshable { await viewModel.refresh() }
                .task { await viewModel.loadDogsIfNeeded() }
            }

            overlayState

            addButton
        }
        .navigationDestination(item: $editTarget) { dog in
            EditDogView(dog: dog, onSave: { updated in
                Task { @MainActor in viewModel.replaceDog(updated) }
            }, onDelete: { id in
                Task { @MainActor in
                    viewModel.removeDog(withId: id)
                }
            })
            .appTheme()
        }
        .navigationDestination(isPresented: $showAdd) {
            AddDogView { payload in
                try await viewModel.createDog(payload: payload)
            }
            .appTheme()
        }
    }

    private var header: some View {
        HStack {
            Color.clear.frame(width: 24, height: 24)
            Spacer()
            Text("My Dogs").font(AppFont.h1)
            Spacer()
            Color.clear.frame(width: 24, height: 24)
        }
        .padding(.horizontal, 4)
    }

    private var addButton: some View {
        Button {
            showAdd = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus").font(.headline)
                Text("Add Dog").font(AppFont.button)
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 18)
            .frame(height: 56)
            .background(Color.softTeal)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.15), radius: 16, y: 8)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 24)
    }

    @ViewBuilder
    private var overlayState: some View {
        if viewModel.isLoading && viewModel.dogs.isEmpty {
            fullScreenState {
                ProgressView()
                Text("Loading your pups...")
                    .font(AppFont.body)
                    .foregroundStyle(.secondary)
            }
        } else if let message = viewModel.errorMessage, viewModel.dogs.isEmpty {
            fullScreenState {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 34))
                    .foregroundStyle(.orange)
                Text(message)
                    .font(AppFont.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 24)
                AppButton(title: "Retry", action: {
                    Task { await viewModel.refresh() }
                })
                .frame(maxWidth: 200)
            }
        } else if viewModel.dogs.isEmpty {
            fullScreenState {
                Image(systemName: "pawprint.circle")
                    .font(.system(size: 42))
                    .foregroundStyle(.secondary)
                Text("No dogs yet")
                    .font(AppFont.h1)
                Text("Add your pets to keep their info handy for every walk.")
                    .font(AppFont.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 24)
            }
        }
    }

    private func fullScreenState<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ZStack {
            Color.warmBG.ignoresSafeArea()
            VStack(spacing: 14, content: content)
        }
    }
}

private struct DogCard: View {
    let dog: DogProfile

    var body: some View {
        HStack(spacing: 14) {
            dogImage

            VStack(alignment: .leading, spacing: 4) {
                Text(dog.name)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(dog.breed ?? "Unknown breed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(dog.detailLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.cardStroke, lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }

    private var dogImage: some View {
        Group {
            if let image = dog.uiImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Avatar(symbol: "pawprint.fill", size: 70)
                    .frame(width: 70, height: 70)
            }
        }
        .frame(width: 70, height: 70)
        .background(Color.white)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
    }
}

@MainActor
final class MyDogsViewModel: ObservableObject {
    
    @Published var dogs: [DogProfile] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service: DogService
    private var hasLoaded = false

    init(service: DogService = .shared) {
        self.service = service
    }

    func loadDogsIfNeeded() async {
        await load(force: false)
    }

    func refresh() async {
        await load(force: true)
    }

    func createDog(payload: DogPayload) async throws {
        let newDog = try await service.createDog(payload: payload)
        dogs.insert(newDog, at: 0)
    }

    func delete(dog: DogProfile) async {
        do {
            try await service.deleteDog(id: dog.id)
            if let idx = dogs.firstIndex(of: dog) {
                dogs.remove(at: idx)
            }
        } catch {
            await MainActor.run { errorMessage = error.localizedDescription }
        }
    }

    func replaceDog(_ updated: DogProfile) {
        if let idx = dogs.firstIndex(where: { $0.id == updated.id }) {
            dogs[idx] = updated
        }
    }
    
    @MainActor
    func removeDog(withId id: String) {
        if let idx = dogs.firstIndex(where: { $0.id == id }) {
            dogs.remove(at: idx)
        }
    }

    private func load(force: Bool) async {
        guard !isLoading else { return }
        if !force && hasLoaded { return }
        isLoading = true
        errorMessage = nil
        do {
            let items = try await service.fetchDogs()
            dogs = items
            hasLoaded = true
        } catch {
            if dogs.isEmpty { errorMessage = error.localizedDescription }
        }
        isLoading = false
    }
}

#Preview {
    NavigationStack {
        MyDogsView()
            .appTheme()
    }
}
