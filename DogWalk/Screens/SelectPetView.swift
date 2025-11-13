// Screens/SelectPetView.swift
import SwiftUI
import Combine

struct SelectPetView: View {
    @Environment(\.dismiss) private var dismiss

    struct PetRow: Identifiable, Hashable {
        let id: String
        var pet: Pet
        var style: SelectablePetRow.Style
    }

    @StateObject private var viewModel = SelectPetViewModel()
    @State private var selectedID: String? = nil

    // NEW: we navigate by setting this optional PetRow
    @State private var pushRow: PetRow? = nil

    private var selectedPet: Pet? {
        viewModel.rows.first(where: { $0.id == selectedID })?.pet
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack {
                Color.clear.frame(width: 24, height: 24)
                Spacer()
                Text("Select a Pet").font(AppFont.h1)
                Spacer()
                Color.clear.frame(width: 24, height: 24)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)

            ScrollView {
                VStack(spacing: 14) {
                    if viewModel.isLoading && viewModel.rows.isEmpty {
                        ProgressView()
                            .padding(.top, 24)
                    }

                    if let message = viewModel.errorMessage, viewModel.rows.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                            Text(message)
                                .font(AppFont.body)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                            AppButton(title: "Retry", action: {
                                Task { await viewModel.refresh() }
                            })
                            .frame(maxWidth: 200)
                        }
                        .padding(.top, 24)
                    }

                    ForEach(viewModel.rows) { row in
                        SelectablePetRow(
                            pet: row.pet,
                            style: row.style,
                            isSelected: selectedID == row.id,
                            onTap: { selectedID = row.id }
                        )
                    }

                    NavigationLink {
                        AddDogView { payload in
                            try await viewModel.createDog(payload: payload)
                        }
                        .appTheme()
                    } label: {
                        Text("+ Add a new pet")
                            .font(AppFont.body.weight(.semibold))
                            .padding(.vertical, 18)
                            .frame(maxWidth: .infinity)
                            .foregroundStyle(.primary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .refreshable { await viewModel.refresh() }
            .task { await viewModel.loadDogsIfNeeded() }

            // Bottom CTA
            VStack {
                Button {
                    if let id = selectedID, let row = viewModel.rows.first(where: { $0.id == id }) {
                        pushRow = row
                    }
                } label: {
                    Text("Continue")
                        .font(AppFont.button)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(.primary)
                        .background(
                            LinearGradient(colors: [Color.peachCTA.opacity(0.9), Color.peachCTA],
                                           startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(Capsule())
                        .overlay { Capsule().stroke(Color.cardStroke, lineWidth: 1) }
                        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
                }
                .disabled(selectedPet == nil)
                .opacity(selectedPet == nil ? 0.6 : 1.0)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .background(Color.warmBG.ignoresSafeArea(edges: .bottom))
        }
        .background(Color.warmBG.ignoresSafeArea())
        // ✅ Navigation lives here, no conditionals inside destination
        .navigationDestination(item: $pushRow) { row in
            ScheduleWalkView(petId: row.id, pet: row.pet)
        }
    }
}

#Preview {
    NavigationStack { SelectPetView() }
}

@MainActor
final class SelectPetViewModel: ObservableObject {
    
    @Published var rows: [SelectPetView.PetRow] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service: DogService
    private var hasLoaded = false

    init(service: DogService = .shared) {
        self.service = service
    }

    func loadDogsIfNeeded() async { await load(force: false) }
    func refresh() async { await load(force: true) }

    func createDog(payload: DogPayload) async throws {
        let newDog = try await service.createDog(payload: payload)
        let row = mapDogToRow(newDog, index: 0)
        rows.insert(row, at: 0)
    }

    private func load(force: Bool) async {
        guard !isLoading else { return }
        if !force && hasLoaded { return }
        isLoading = true
        errorMessage = nil
        do {
            let dogs = try await service.fetchDogs()
            rows = dogs.enumerated().map { idx, dog in mapDogToRow(dog, index: idx) }
            hasLoaded = true
        } catch {
            if rows.isEmpty { errorMessage = error.localizedDescription }
        }
        isLoading = false
    }

    private func mapDogToRow(_ dog: DogProfile, index: Int) -> SelectPetView.PetRow {
        let ageYears = Int(dog.age ?? 0)
        let pet = Pet(
            name: dog.name,
            breed: dog.breed ?? "Unknown breed",
            ageYears: ageYears,
            photoName: nil,
            uiImage: dog.uiImage
        )
        let style: SelectablePetRow.Style = (index % 2 == 0) ? .mint : .blue
        return SelectPetView.PetRow(id: dog.id, pet: pet, style: style)
    }
}

