// Screens/RateWalkView.swift
import SwiftUI

struct RateWalkView: View {
    @Environment(\.dismiss) private var dismiss

    // Mock input (pass these from the history item in real app)
    var dogName: String = "Sparky"
    var walkerName: String = "Jane Doe"
    var walkerAvatar: String? = nil // asset name if you have it

    @State private var rating: Int = 3
    @State private var review: String = ""
    @State private var selectedTags: Set<String> = ["Communicative"]

    private let allTags = [
        "Punctual", "Great with Dogs", "Friendly",
        "Communicative", "Followed Instructions"
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Top "sheet" handle + title (like your mock)
            VStack(spacing: 10) {
                Capsule().fill(Color.black.opacity(0.15))
                    .frame(width: 44, height: 5)
                    .padding(.top, 8)
                Text("Rate Your Walk").font(AppFont.h1)
            }
            .padding(.bottom, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {

                    // Header card: "How was walking Sparky?  with Jane Doe"
                    HStack(spacing: 12) {
                        avatar
                        VStack(alignment: .leading, spacing: 4) {
                            Text("How was walking \(dogName)?")
                                .font(.title3.weight(.semibold))
                            Text("with \(walkerName)")
                                .font(AppFont.body)
                                .foregroundStyle(.primary.opacity(0.6))
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: Radius.xl).stroke(Color.cardStroke, lineWidth: 1) }
                    .shadow(color: .black.opacity(0.05), radius: 10, y: 5)

                    // Stars
                    HStack(spacing: 18) {
                        ForEach(1...5, id: \.self) { i in
                            Button { rating = i } label: {
                                RatingStar(filled: i <= rating)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("\(i) star\(i == 1 ? "" : "s")"))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)

                    // Tags
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Add a tag").font(.title3.weight(.semibold))
                        FlowLayout(allTags) { _ in
                            ForEach(allTags, id: \.self) { tag in
                                TagChip(title: tag,
                                        isSelected: selectedTags.contains(tag)) {
                                    if selectedTags.contains(tag) { selectedTags.remove(tag) }
                                    else { selectedTags.insert(tag) }
                                }
                            }
                        }
                    }

                    // Review text area
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Leave a review (optional)…").font(AppFont.body)
                            .foregroundStyle(.primary.opacity(0.6))
                        TextEditor(text: $review)
                            .font(AppFont.body)
                            .padding(12)
                            .frame(minHeight: 140, alignment: .topLeading)
                            .background(.white)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.xl, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: Radius.xl).stroke(Color.cardStroke, lineWidth: 1) }
                    }

                    // Submit
                    Button(action: submit) {
                        Text("Submit Rating")
                            .font(AppFont.button)
                            .frame(maxWidth: .infinity, minHeight: 64)
                            .foregroundStyle(.white)
                            .background(Color.peachCTA)
                            .clipShape(Capsule())
                            .shadow(color: .black.opacity(0.1), radius: 10, y: 6)
                    }
                    .padding(.top, 6)

                    // Skip
                    Button(action: { dismiss() }) {
                        Text("Skip for now")
                            .font(AppFont.body)
                            .foregroundStyle(.primary.opacity(0.55))
                            .padding(.vertical, 6)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(16)
            }
        }
        .background(Color.warmBG.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }

    // MARK: helpers
    private var avatar: some View {
        Group {
            if let name = walkerAvatar, let ui = UIImage(named: name) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Image(systemName: "person.circle.fill")
                    .resizable().scaledToFill()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
    }

    private func submit() {
        // Send to backend later; for now just pop
        // You can also show a toast / success state.
        dismiss()
    }
}

#Preview {
    NavigationStack { RateWalkView() }
        .appTheme()
}

