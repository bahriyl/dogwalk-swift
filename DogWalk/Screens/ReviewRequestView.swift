// Screens/ReviewRequestView.swift
import SwiftUI

struct ReviewRequestView: View {
    @Environment(\.dismiss) private var dismiss
    var request: WalkRequest
    var onEditPet: (() -> Void)? = nil
    var onEditDetails: (() -> Void)? = nil
    var onSubmit: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Top bar
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left").font(.headline)
                    }
                    Spacer()
                    Text("Review Your Request").font(AppFont.h1)
                    Spacer()
                    Color.clear.frame(width: 24, height: 24)
                }
                .padding(.horizontal, 4)
                .padding(.top, 4)

                // Pet card
                InfoCard {
                    HStack(spacing: 12) {
                        avatar
                        Text(request.pet.name).font(AppFont.h1)
                        Spacer()
                        Button("Edit") { onEditPet?() }
                            .font(AppFont.body.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }

                // Walk details
                InfoCard(title: "Walk Details",
                         trailing: AnyView(
                            Button("Edit") { onEditDetails?() }
                                .font(AppFont.body.weight(.semibold))
                                .foregroundStyle(.orange)
                         )) {
                    DetailRow(icon: "mappin.and.ellipse", title: "District", value: request.district)
                    Divider().overlay(Color.cardStroke)
                    DetailRow(icon: "calendar", title: "Date", value: dateString(request.date))
                    Divider().overlay(Color.cardStroke)
                    DetailRow(icon: "clock", title: "Time",
                              value: "\(request.timeLabel) (\(request.durationMinutes) min)")
                }

                // Notes
                InfoCard(title: "Notes for Walker") {
                    Text(request.notes.isEmpty ? "—" : request.notes)
                        .font(AppFont.body)
                        .foregroundStyle(.primary.opacity(0.85))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Estimated price
                InfoCard {
                    HStack {
                        Text("Estimated Price").font(.title3.weight(.semibold))
                        Spacer()
                        Text(currency(request.estimatedPrice)).font(AppFont.h1)
                    }
                    Divider().overlay(Color.cardStroke)
                    Text("This is an estimate. The final price will be confirmed once a walker accepts your request.")
                        .font(AppFont.body)
                        .foregroundStyle(.primary.opacity(0.7))
                        .multilineTextAlignment(.center)
                }

                // CTA
                Button {
                    onSubmit?()
                } label: {
                    Text("Request Walk")
                        .font(AppFont.button)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .foregroundStyle(.white)
                        .background(Color.coralAction)   // or .peachCTA
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.1), radius: 10, y: 6)
                }
                .padding(.top, 6)
            }
            .padding(16)
        }
        .background(Color.warmBG.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }

    // MARK: Subviews & helpers

    private var avatar: some View {
        Group {
            if let name = request.pet.photoName, let ui = UIImage(named: name) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Image(systemName: "dog.fill").resizable().scaledToFit().padding(8).foregroundStyle(.secondary)
            }
        }
        .frame(width: 52, height: 52)
        .background(Color.white)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .long
        return f.string(from: date)
    }

    private func currency(_ amount: Decimal) -> String {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.currencyCode = "USD"
        return nf.string(from: amount as NSDecimalNumber) ?? "$0.00"
    }
}

#Preview {
    NavigationStack {
        ReviewRequestView(request: .init(
            pet: .init(name: "Buddy", breed: "Golden Retriever", ageYears: 3, photoName: "dog1"),
            district: "Downtown",
            date: Calendar.current.date(from: DateComponents(year: 2024, month: 11, day: 16)) ?? .now,
            timeLabel: "2:00 PM",
            durationMinutes: 30,
            notes: "Please make sure he gets his favorite squeaky toy during the walk. He loves it!",
            estimatedPrice: 15.00
        ))
        .appTheme()
    }
}
