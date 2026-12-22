import CoreLocation
import Foundation
import Combine

/// Location for prayer times (one-shot), compass heading for the qibla, of the device. Prayer calculations are local; resolving the city may use Apple’s geocoding service.
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    // Separate location updates for true heading from prayer-time location requests.
    private let compassManager = CLLocationManager()
    private var headingActive = false
    var headingSupported: Bool { CLLocationManager.headingAvailable() }

    @Published var authorization: CLAuthorizationStatus = .notDetermined
    @Published private(set) var compassReading: CompassReading?
    @Published private(set) var compassLocation: CLLocation?
    private var headingTimestamp: Date?
    @Published var lastLocation: CLLocation?

    var onAuthorization: ((CLAuthorizationStatus) -> Void)?
    var onFailure: (() -> Void)?

    var onLocation: ((CLLocation) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        compassManager.delegate = self
        compassManager.desiredAccuracy = kCLLocationAccuracyKilometer
        compassManager.distanceFilter = kCLDistanceFilterNone
        compassManager.headingFilter = kCLHeadingFilterNone
        compassManager.headingOrientation = .portrait
        authorization = manager.authorizationStatus
    }

    var isAuthorized: Bool {
        authorization == .authorizedWhenInUse || authorization == .authorizedAlways
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    /// Updates the location only if permission was already given. Used when the app opens, so the
    /// permission dialog never appears by itself before the user taps "Konuma izin ver" in onboarding.
    func refreshIfAuthorized() {
        if isAuthorized { manager.requestLocation() }
    }

    /// For a user action (e.g. turning on automatic location): asks for permission if it was never asked.
    func requestOnce() {
        if authorization == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else if isAuthorized {
            manager.requestLocation()
        }
    }

    func startHeading() {
        compassReading = nil
        compassLocation = nil
        headingTimestamp = nil
        guard headingSupported else { return }
        headingActive = true
        // True north needs concurrent location updates; never ask for permission from the compass.
        // The magnetic sensor and the selected city also work without location authorization.
        if isAuthorized { compassManager.startUpdatingLocation() }
        compassManager.startUpdatingHeading()
    }

    func stopHeading() {
        headingActive = false
        compassManager.stopUpdatingHeading()
        compassManager.stopUpdatingLocation()
        compassReading = nil
        compassLocation = nil
        headingTimestamp = nil
    }

    static func usableFix(_ fix: CLLocation, now: Date = Date()) -> Bool {
        CLLocationCoordinate2DIsValid(fix.coordinate) && fix.horizontalAccuracy >= 0
            && fix.horizontalAccuracy <= 10_000 && abs(now.timeIntervalSince(fix.timestamp)) <= 120
    }

    func verifies(_ place: Place, now: Date = Date()) -> Bool {
        guard isAuthorized, let fix = compassLocation, Self.usableFix(fix, now: now),
              fix.horizontalAccuracy <= 3000 else { return false }
        let target = CLLocation(latitude: place.lat, longitude: place.lon)
        return fix.distance(from: target) + fix.horizontalAccuracy <= 5000
    }

    func expireHeading(now: Date = Date()) {
        if let timestamp = headingTimestamp, abs(now.timeIntervalSince(timestamp)) > 15 {
            compassReading = nil
            headingTimestamp = nil
        }
        if let fix = compassLocation, !Self.usableFix(fix, now: now) { compassLocation = nil }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            if manager === self.compassManager {
                if self.headingActive {
                    self.compassReading = nil
                    self.compassLocation = nil
                    self.headingTimestamp = nil
                    if status == .authorizedWhenInUse || status == .authorizedAlways {
                        self.compassManager.startUpdatingLocation()
                    } else {
                        self.compassManager.stopUpdatingLocation()
                    }
                }
                return
            }
            self.authorization = status
            self.onAuthorization?(status)
            if self.isAuthorized { manager.requestLocation() }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // Compass-internal location fixes must not change the selected city or trigger geocoding.
        guard let loc = locations.last else { return }
        DispatchQueue.main.async {
            if manager === self.compassManager {
                guard self.headingActive, self.isAuthorized else { return }
                self.compassLocation = Self.usableFix(loc) ? loc : nil
                return
            }
            guard manager === self.manager, self.isAuthorized else { return }
            guard Self.usableFix(loc) else { self.onFailure?(); return }
            self.lastLocation = loc
            self.onLocation?(loc)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard manager === compassManager else { return }
        let trueHeading = newHeading.trueHeading
        let magneticHeading = newHeading.magneticHeading
        let accuracy = newHeading.headingAccuracy
        let timestamp = newHeading.timestamp
        DispatchQueue.main.async {
            guard self.headingActive, abs(Date().timeIntervalSince(timestamp)) <= 15 else { return }
            self.headingTimestamp = timestamp
            let status = self.compassManager.authorizationStatus
            let authorized = status == .authorizedWhenInUse || status == .authorizedAlways
            self.compassReading = CompassReading(trueHeading: authorized ? trueHeading : -1,
                                                 magneticHeading: magneticHeading, accuracy: accuracy)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            if manager === self.compassManager {
                self.compassReading = nil
                self.compassLocation = nil
                self.headingTimestamp = nil
            } else {
                self.onFailure?()
            }
        }
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}
