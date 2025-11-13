import SwiftUI
import MapKit
import CoreLocation
import Combine

struct OngoingWalkView: View {
    // MARK: Inputs
    var dogName: String = "Buddy"
    var dogBreed: String = "Golden Retriever"
    var dogPhoto: String? = "dog1"     // asset name if present
    var plannedMinutes: Int = 30
    var startDate: Date = .now.addingTimeInterval(-14 * 60 - 12) // demo: started 14:12 ago

    // MARK: Map state (no pattern matching anywhere)
    @State private var regionCenter = CLLocationCoordinate2D(latitude: 40.774, longitude: -73.971)
    @State private var regionSpan   = MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
    @State private var camera: MapCameraPosition = .automatic

    // Route (append live GPS points here)
    @State private var route: [CLLocationCoordinate2D] = [
        .init(latitude: 40.782, longitude: -73.965),
        .init(latitude: 40.779, longitude: -73.967),
        .init(latitude: 40.776, longitude: -73.971),
        .init(latitude: 40.773, longitude: -73.973),
        .init(latitude: 40.770, longitude: -73.974)
    ]

    // Clock
    @State private var now: Date = .now

    // Derived
    private var elapsed: TimeInterval { max(0, now.timeIntervalSince(startDate)) }
    private var distanceKm: Double { polylineDistance(route) / 1000.0 }

    // MARK: Body
    var body: some View {
        ZStack {
            // Map (new API) — we only ever WRITE to `camera`, never read/pattern-match it
            Map(position: $camera) {
                if route.count > 1 {
                    MapPolyline(coordinates: route)
                        .stroke(.teal, style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [8,8]))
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
            .onAppear { recenterCamera() }
            .ignoresSafeArea()

            // Top title
            VStack {
                HStack {
                    Button { /* back */ } label: {
                        Image(systemName: "chevron.left")
                            .font(.headline)
                            .padding(10)
                            .background(.thinMaterial, in: Circle())
                    }
                    Spacer()
                    Text("\(dogName)’s Walk")
                        .font(.title2.weight(.semibold))
                        .padding(.horizontal, 10)
                        .background(.thinMaterial, in: Capsule())
                    Spacer()
                    Color.clear.frame(width: 36, height: 36)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                Spacer()
            }

            // Zoom / locate
            VStack {
                Spacer()
                VStack(spacing: 12) {
                    VStack(spacing: 1) {
                        RoundControl(icon: "plus")  { zoom(by: 0.75) }
                        RoundControl(icon: "minus") { zoom(by: 1.25) }
                    }
                    RoundControl(icon: "location") { centerOnWalker() }
                }
                .padding(.trailing, 16)
            }

            // Bottom sheet
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        avatarView
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Walking \(dogName)").font(.title3.weight(.semibold))
                            Text(dogBreed).font(AppFont.body).foregroundStyle(.primary.opacity(0.7))
                        }
                        Spacer()
                        Circle().fill(Color.teal.opacity(0.15))
                            .overlay(Image(systemName: "pawprint.fill").foregroundStyle(.teal))
                            .frame(width: 44, height: 44)
                    }

                    HStack(spacing: 16) {
                        MetricPanel(title: "Time Elapsed", value: timeMMSS(elapsed))
                        MetricPanel(title: "Distance", value: String(format: "%.1f km", distanceKm))
                    }

                    HStack(spacing: 16) {
                        SmallRound(icon: "pause") { /* pause/resume tracking */ }
                        Button {
                            // navigate to rating
                        } label: {
                            Text("End Walk")
                                .font(AppFont.button)
                                .frame(maxWidth: .infinity, minHeight: 60)
                                .foregroundStyle(.white)
                                .background(Color.coralAction)
                                .clipShape(Capsule())
                        }
                        SmallRound(icon: "camera") { /* open camera */ }
                    }
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Color.warmBG)
                        .shadow(color: .black.opacity(0.10), radius: 14, y: -2)
                )
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
        // Simple ticking clock + demo movement
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { t in
            now = t
            demoAdvanceRoute()
        }
        .navigationBarHidden(true)
    }

    // MARK: Subviews

    @ViewBuilder
    private var avatarView: some View {
        Group {
            if let name = dogPhoto {
                if let ui = UIImage(named: name) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    Image(systemName: "photo").resizable().scaledToFit().padding(8)
                }
            } else {
                Image(systemName: "photo").resizable().scaledToFit().padding(8)
            }
        }
        .frame(width: 56, height: 56)
        .background(.white)
        .clipShape(Circle())
        .overlay { Circle().stroke(Color.cardStroke, lineWidth: 3) }
        .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
    }

    // MARK: Map helpers (no pattern matching)

    private func recenterCamera() {
        camera = .region(MKCoordinateRegion(center: regionCenter, span: regionSpan))
    }

    private func zoom(by factor: CGFloat) {
        regionSpan = MKCoordinateSpan(
            latitudeDelta:  regionSpan.latitudeDelta  * factor,
            longitudeDelta: regionSpan.longitudeDelta * factor
        )
        recenterCamera()
    }

    private func centerOnWalker() {
        if let last = route.last {
            regionCenter = last
            regionSpan   = MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            recenterCamera()
        }
    }

    // MARK: Demo route simulation (remove for production)
    private func demoAdvanceRoute() {
        guard let last = route.last else { return }
        let step = CLLocationCoordinate2D(latitude: last.latitude - 0.00055,
                                          longitude: last.longitude + 0.00035)
        route.append(step)
        if route.count > 160 { route.removeFirst() }
    }

    // MARK: Utils
    private func timeMMSS(_ t: TimeInterval) -> String {
        let s = Int(t)
        return String(format: "%02d:%02d", s/60, s%60)
    }

    /// Simple distance along a polyline in meters
    private func polylineDistance(_ coords: [CLLocationCoordinate2D]) -> CLLocationDistance {
        guard coords.count > 1 else { return 0 }
        var total: CLLocationDistance = 0
        for i in 1..<coords.count {
            let a = CLLocation(latitude: coords[i-1].latitude, longitude: coords[i-1].longitude)
            let b = CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude)
            total += b.distance(from: a)
        }
        return total
    }
}

// MARK: Small reusable bits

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

private struct SmallRound: View {
    var icon: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .frame(width: 60, height: 60)
                .background(Color.warmBG, in: Circle())
                .overlay { Circle().stroke(Color.cardStroke, lineWidth: 1) }
                .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
        }
    }
}

private struct MetricPanel: View {
    var title: String
    var value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(AppFont.body).foregroundStyle(.primary.opacity(0.65))
            Text(value).font(.title2.weight(.semibold))
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white.opacity(0.6))
                .background(.ultraThinMaterial)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22).stroke(Color.cardStroke, lineWidth: 1)
        }
    }
}

#Preview {
    OngoingWalkView()
        .appTheme()
}
