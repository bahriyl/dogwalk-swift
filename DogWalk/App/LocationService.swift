// App/LocationService.swift
import CoreLocation
import Combine

final class LocationService: NSObject, ObservableObject {
    @Published var authorization: CLAuthorizationStatus = .notDetermined
    @Published var lastLocation: CLLocation?
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5 // meters
    }

    func request() {
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        default: break
        }
    }

    func start() { manager.startUpdatingLocation() }
    func stop()  { manager.stopUpdatingLocation() }
}

extension LocationService: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if authorization == .authorizedWhenInUse || authorization == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastLocation = locations.last
    }
}

// Small haversine helper
import CoreLocation

func pathDistance(_ coords: [CLLocationCoordinate2D]) -> CLLocationDistance {
    guard coords.count > 1 else { return 0 }
    var total: CLLocationDistance = 0
    for i in 1..<coords.count {
        let a = CLLocation(latitude: coords[i-1].latitude, longitude: coords[i-1].longitude)
        let b = CLLocation(latitude: coords[i].latitude, longitude: coords[i].longitude)
        total += b.distance(from: a)
    }
    return total
}
