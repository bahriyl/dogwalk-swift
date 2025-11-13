// Components/CirclePhotoPicker.swift
import SwiftUI
import UIKit

struct CirclePhotoPicker: View {
    var label: String = "Upload a Photo"

    // Exposes selected image as Base64 (with data URL prefix) to parent
    @Binding var photoBase64: String?

    @State private var uiImage: UIImage? = nil
    @State private var showingPicker = false

    var body: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                if let ui = uiImage {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "camera")
                        .font(.system(size: 36, weight: .regular))
                        .foregroundStyle(.gray)
                }
            }
            .frame(width: 128, height: 128)
            .background(Color(white: 0.96))
            .clipShape(Circle())
            .contentShape(Circle())
            .onTapGesture { showingPicker = true }
            Text(label).font(AppFont.h1)
        }
        .sheet(isPresented: $showingPicker) {
            ImagePicker(uiImage: $uiImage) { newImage in
                self.uiImage = newImage
                self.photoBase64 = newImage.toJPEGBase64DataURL(quality: 0.8)
            }
        }
        .onAppear { syncPreviewFromBase64() }
        .onChange(of: photoBase64) { _ in syncPreviewFromBase64() }
    }
}

// Minimal UIImagePickerController wrapper for previews / simple picking
struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\ .dismiss) var dismiss

    @Binding var uiImage: UIImage?
    var onPicked: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) { }
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let uiImg = info[.originalImage] as? UIImage {
                parent.uiImage = uiImg
                parent.onPicked(uiImg)
            }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

private extension UIImage {
    func toJPEGBase64DataURL(quality: CGFloat = 0.8) -> String? {
        guard let data = jpegData(compressionQuality: quality) else { return nil }
        let b64 = data.base64EncodedString()
        return "data:image/jpeg;base64,\(b64)"
    }
}

private extension CirclePhotoPicker {
    func syncPreviewFromBase64() {
        guard uiImage == nil, let b64 = photoBase64?.strippingDataPrefix(),
              let data = Data(base64Encoded: b64, options: [.ignoreUnknownCharacters]),
              let img = UIImage(data: data) else { return }
        uiImage = img
    }
}

private extension String {
    func strippingDataPrefix() -> String {
        guard let range = range(of: ",") else { return self }
        if prefix(5).lowercased() == "data:" {
            return String(self[range.upperBound...])
        }
        return self
    }
}
