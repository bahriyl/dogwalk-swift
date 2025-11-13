// Screens/OngoingOwnerWalkView.swift
import SwiftUI
import MapKit
import CoreLocation
import Combine

struct OngoingOwnerWalkView: View {
    // Inputs you can pass from the request / conversation
    var dogName = "Buddy"
    var dogBreed = "Golden Retriever"
    var dogPhoto: String? = "dog1" // asset name
    var walkerName: String = "Alex R."
    var plannedMinutes: Int = 30
    var startDate: Date = .now.addingTimeInterval(-15*60 - 32) // demo: started 15:32 ago
    var statusMessage: String = "On a happy stroll!"

    @Environment(\.dismiss) private var dismiss

    // Map camera
    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 40.774, longitude: -73.971), // Central Park-ish
            span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
        )
    )
    
    @State private var mapCenter = CLLocationCoordinate2D(latitude: 40.774, longitude: -73.971)
    @State private var mapSpan   = MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)

    // Route (append new points here from server/live updates)
    @State private var route: [CLLocationCoordinate2D] = [
        .init(latitude: 40.782, longitude: -73.965),
        .init(latitude: 40.779, longitude: -73.967),
        .init(latitude: 40.776, longitude: -73.971),
        .init(latitude: 40.773, longitude: -73.973),
        .init(latitude: 40.770, longitude: -73.974)
    ]

    // Clock
    @State private var now = Date()

    // Derived
    private var elapsed: TimeInterval { max(0, now.timeIntervalSince(startDate)) }
    private var distanceKm: Double { pathDistance(route) / 1000.0 }
    private var remaining: TimeInterval {
        let planned = TimeInterval(plannedMinutes * 60)
        return max(0, planned - elapsed)
    }

    var body: some View {
        ZStack {
            // MARK: Map
            Map(position: $camera) {
                if route.count > 1 {
                    // dashed cyan path to match the visual
                    MapPolyline(coordinates: route)
                        .stroke(Color.teal, style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [8, 8]))
                }
                if let last = route.last {
                    Annotation("walker", coordinate: last) {
                        ZStack {
                            Circle().fill(.white).frame(width: 30, height: 30)
                            Image(systemName: "figure.walk.circle.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(Color.coralAction)
                        }
                        .shadow(radius: 2)
                    }
                }
            }
            .ignoresSafeArea()

            // MARK: Zoom / locate controls
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 12) {
                        VStack(spacing: 1) {
                            RoundControl(icon: "plus")  { zoom(by: 0.75) }
                            RoundControl(icon: "minus") { zoom(by: 1.25) }
                        }
                        RoundControl(icon: "location") { centerOnWalker() }
                    }
                }
                .padding(.trailing, 16)
                .padding(.bottom, 24)
            }

            // MARK: Bottom sheet
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 20) {
                    Capsule()
                        .fill(Color.cardStroke)
                        .frame(width: 42, height: 5)

                    HStack(spacing: 14) {
                        avatarView
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(walkerName) is walking \(dogName)")
                                .font(AppFont.body.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(statusMessage)
                                .font(AppFont.body)
                                .foregroundStyle(.primary.opacity(0.65))
                        }
                        Spacer()
                    }

                    HStack(spacing: 12) {
                        OwnerMetric(title: "Time Elapsed", value: timeMMSS(elapsed))
                        OwnerMetric(title: "Distance", value: String(format: "%.1f km", distanceKm))
                        OwnerMetric(title: "Ends In", value: remainingLabel)
                    }

                    Button {
                        // message action
                    } label: {
                        HStack {
                            Image(systemName: "message")
                            Text("Message \(walkerName)")
                                .font(AppFont.body.weight(.semibold))
                        }
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.peachCTA.opacity(0.6))
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.15), radius: 18, y: -4)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }

            // Title row
            VStack {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    Spacer()
                    Text("\(dogName)’s Walk")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Color.clear.frame(width: 24, height: 24)
                }
                .padding(.horizontal, 20).padding(.top, 16)
                Spacer()
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { t in
            now = t
            // Demo movement: remove for prod. Replace with incoming GPS points.
            simulateRouteAdvance()
        }
        .navigationBarHidden(true)
    }

    // MARK: Subviews
    @ViewBuilder
    private var avatarView: some View {
        Group {
            if let name = dogPhoto {
                if let img = UIImage(named: name) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "photo")
                        .resizable()
                        .scaledToFit()
                        .padding(8)
                }
            } else {
                Image(systemName: "photo")
                    .resizable()
                    .scaledToFit()
                    .padding(8)
            }
        }
        .frame(width: 56, height: 56)
        .background(.white)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 3) }
        .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
    }

    private func timeMMSS(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%02d:%02d", s/60, s%60)
    }

    private var remainingLabel: String {
        let minutes = Int(round(remaining / 60))
        if minutes <= 1 { return "Ending soon" }
        return "~\(minutes) min"
    }

    // MARK: Actions / helpers
    private func zoom(by factor: CGFloat) {
        mapSpan = MKCoordinateSpan(
            latitudeDelta:  mapSpan.latitudeDelta  * factor,
            longitudeDelta: mapSpan.longitudeDelta * factor
        )
        camera = .region(MKCoordinateRegion(center: mapCenter, span: mapSpan))
    }

    private func centerOnWalker() {
        if let last = route.last {
            mapCenter = last
            mapSpan   = MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            camera    = .region(MKCoordinateRegion(center: mapCenter, span: mapSpan))
        }
    }

    private func simulateRouteAdvance() {
        guard let last = route.last else { return }
        let step = CLLocationCoordinate2D(latitude: last.latitude - 0.00055,
                                          longitude: last.longitude + 0.00035)
        route.append(step)
        if route.count > 160 { route.removeFirst() }
    }
}

// MARK: - Small bits

private struct RoundControl: View {
    var icon: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon == "location" ? "location" : icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)
                .frame(width: 48, height: 48)
                .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
        }
    }
}

private struct OwnerMetric: View {
    var title: String
    var value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary.opacity(0.6))
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    OngoingOwnerWalkView()
        .appTheme()
}
