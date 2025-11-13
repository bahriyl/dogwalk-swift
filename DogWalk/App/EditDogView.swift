import SwiftUI

struct EditDogView: View {
    @Environment(\.dismiss) private var dismiss

    var dog: DogProfile
    var onSave: ((DogProfile) -> Void)? = nil
    var onDelete: ((String) -> Void)? = nil

    @State private var name: String
    @State private var breed: String
    @State private var age: String
    @State private var weight: String
    @State private var notes: String
    @State private var photoBase64: String?

    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var isDeleting = false
    @State private var showDeleteConfirm = false

    private let service: DogService = .shared

    init(dog: DogProfile, onSave: ((DogProfile) -> Void)? = nil, onDelete: ((String) -> Void)? = nil) {
        self.dog = dog
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: dog.name)
        _breed = State(initialValue: dog.breed ?? "")
        _age = State(initialValue: dog.age.map { String($0) } ?? "")
        _weight = State(initialValue: dog.weight.map { String($0) } ?? "")
        _notes = State(initialValue: dog.specialNotes ?? "")
        _photoBase64 = State(initialValue: dog.photoBase64)
    }

    var body: some View {
        VStack(spacing: 0) {

            ScrollView {
                VStack(spacing: Spacing.xl) {
                    CirclePhotoPicker(photoBase64: $photoBase64)

                    VStack(spacing: Spacing.lg) {
                        AppTextField(title: "Dog's Name", placeholder: "Name", text: $name)
                        AppTextField(title: "Breed", placeholder: "Breed", text: $breed)
                        HStack(spacing: Spacing.lg) {
                            AppTextField(title: "Weight (lbs)", placeholder: "e.g., 55", keyboard: .numberPad, text: $weight)
                            AppTextField(title: "Age (years)", placeholder: "e.g., 4", keyboard: .numberPad, text: $age)
                        }
                        AppTextArea(title: "Special Notes", placeholder: "Notes", text: $notes)
                    }
                    .padding(.horizontal, 16)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(AppFont.body)
                            .foregroundStyle(Color.red)
                            .padding(.horizontal, 16)
                    }

                    AppButton(title: isSaving ? "Saving..." : "Save Changes", action: save, disabled: !canSave || isSaving)
                        .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 2)

                    AppButton(title: isDeleting ? "Deleting..." : "Delete Dog", action: { showDeleteConfirm = true }, disabled: isSaving || isDeleting, foregroundColor: .white, backgroundColor: .red)
                        .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56)
                        .padding(.horizontal, 16)
                        .padding(.top, 2)
                        .padding(.bottom, 8)
                        .alert("Delete this dog?", isPresented: $showDeleteConfirm) {
                            Button("Delete", role: .destructive) { performDelete() }
                            Button(role: .cancel) { } label: {
                                Text("Cancel").foregroundStyle(Color.black)
                            }
                        } message: {
                            Text("This action cannot be undone.")
                        }
                }
            }
        }
        .background(Color.appBG.ignoresSafeArea())
        .appTheme()
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func save() {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil
        let payload = makePayload()
        Task {
            do {
                let updated = try await service.updateDog(id: dog.id, payload: payload)
                if let onSave { DispatchQueue.main.async { onSave(updated) } }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }

    private func performDelete() {
        guard !isDeleting else { return }
        isDeleting = true
        errorMessage = nil
        Task {
            do {
                try await service.deleteDog(id: dog.id)
                if let onDelete { DispatchQueue.main.async { onDelete(dog.id) } }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isDeleting = false
        }
    }

    private func makePayload() -> DogPayload {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBreed = breed.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let ageValue = Double(age.replacingOccurrences(of: ",", with: "."))
        let weightValue = Double(weight.replacingOccurrences(of: ",", with: "."))
        return DogPayload(
            photoBase64: photoBase64,
            photo: nil,
            name: trimmedName,
            breed: trimmedBreed.isEmpty ? nil : trimmedBreed,
            age: ageValue,
            weight: weightValue,
            specialNotes: trimmedNotes.isEmpty ? nil : trimmedNotes
        )
    }
}

#Preview {
    let dog = DogProfile(id: "1", photo: nil, photoBase64: nil, name: "Buddy", breed: "Golden Retriever", age: 3, weight: 28.5, specialNotes: "Very friendly", ownerEmail: nil, createdAt: nil, updatedAt: nil)
    return NavigationStack { EditDogView(dog: dog) }.appTheme()
}
