// Screens/AddDogView.swift
import SwiftUI

struct DogDraft {
    var name = ""
    var breed = ""
    var weight = ""
    var age = ""
    var notes = ""
}

struct AddDogView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft = DogDraft()
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var photoBase64: String? = nil

    var onSave: ((DogPayload) async throws -> Void)? = nil

    private var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {

            ScrollView {
                VStack(spacing: Spacing.xl) {
                    // Photo
                    CirclePhotoPicker(photoBase64: $photoBase64)

                    // Fields
                    VStack(spacing: Spacing.lg) {
                        AppTextField(title: "Dog's Name",
                                     placeholder: "Enter your dog's name",
                                     text: $draft.name)

                        AppTextField(title: "Breed",
                                     placeholder: "e.g., Golden Retriever",
                                     text: $draft.breed)

                        HStack(spacing: Spacing.lg) {
                            AppTextField(title: "Weight (lbs)",
                                         placeholder: "e.g., 55",
                                         keyboard: .numberPad,
                                         text: $draft.weight)
                            AppTextField(title: "Age (years)",
                                         placeholder: "e.g., 4",
                                         keyboard: .numberPad,
                                         text: $draft.age)
                        }

                        AppTextArea(title: "Special Notes",
                                    placeholder: "Tell us about their behavior, allergies, commands, etc.",
                                    text: $draft.notes)
                    }
                    .padding(.horizontal, 16)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(AppFont.body)
                            .foregroundStyle(Color.red)
                            .padding(.horizontal, 16)
                    }

                    // Bottom CTA
                    AppButton(title: isSaving ? "Saving..." : "Save Profile",
                              action: handleSave,
                              disabled: !canSave || isSaving)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                }
            }
        }
        .background(Color.appBG.ignoresSafeArea())
        .appTheme()
    }

    private func handleSave() {
        guard let onSave, !isSaving, canSave else { return }
        errorMessage = nil
        isSaving = true
        let payload = makePayload()
        Task {
            do {
                try await onSave(payload)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }

    private func makePayload() -> DogPayload {
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBreed = draft.breed.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let ageValue = Double(draft.age.replacingOccurrences(of: ",", with: "." ))
        let weightValue = Double(draft.weight.replacingOccurrences(of: ",", with: "." ))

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
    AddDogView()
        .previewDisplayName("Add a New Dog")
}
