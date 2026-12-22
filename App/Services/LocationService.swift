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
    private var lastHeadingRestart = Date.distantPast
    private var headingSessionStart = Date.distantPast
    @Published private(set) var headingFresh = false
    @Published var lastLocation: CLLocation?

    var onAuthorization: ((CLAuthorizationStatus) -> Void)?
    var onFailure: (() -> Void)?

    var onLocation: ((CLLocation) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        compassManager.delegate = self
        // The compass runs only on its screen. Use a more precise fix for the actual Kaaba bearing.
        compassManager.desiredAccuracy = kCLLocationAccuracyBest
        compassManager.distanceFilter = kCLDistanceFilterNone
        compassManager.pausesLocationUpdatesAutomatically = false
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

    private var compassAuthorized: Bool {
        let status = compassManager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }

    func startHeading() {
        guard headingSupported, !headingActive else { return }
        headingActive = true
        compassReading = nil
        compassLocation = nil
        headingTimestamp = nil
        headingFresh = false
        lastHeadingRestart = Date()
        headingSessionStart = lastHeadingRestart
        // True north needs concurrent location updates; never ask for permission from the compass.
        // The magnetic sensor and selected city still work without authorization.
        if compassAuthorized { compassManager.startUpdatingLocation() }
        compassManager.startUpdatingHeading()
    }

    func stopHeading() {
        headingActive = false
        compassManager.stopUpdatingHeading()
        compassManager.stopUpdatingLocation()
        compassReading = nil
        compassLocation = nil
        headingTimestamp = nil
        headingFresh = false
    }

    static func usableFix(_ fix: CLLocation, now: Date = Date()) -> Bool {
        CLLocationCoordinate2DIsValid(fix.coordinate) && fix.horizontalAccuracy >= 0
            && fix.horizontalAccuracy <= 10_000 && abs(now.timeIntervalSince(fix.timestamp)) <= 120
    }

    /// The actual device position for qibla only, never persisted as a manually selected prayer-time city.
    var currentCompassFix: CLLocation? {
        guard compassAuthorized, let fix = compassLocation, Self.usableFix(fix) else { return nil }
        return fix
    }

    func retryHeading() {
        guard headingSupported else { return }
        if !headingActive { startHeading(); return }
        lastHeadingRestart = Date()
        // Keep the last reading (marked approximate if stale) until a new reading arrives.
        compassManager.stopUpdatingHeading()
        if compassAuthorized { compassManager.startUpdatingLocation() }
        compassManager.startUpdatingHeading()
    }

    func refreshCompassState(now: Date = Date()) {
        guard headingActive else { return }
        if let timestamp = headingTimestamp, abs(now.timeIntervalSince(timestamp)) > 30, headingFresh {
            // Core Location may send only changed headings. Holding the phone still is NOT a failure.
            // Retain the last direction but prohibit precise/haptic confirmation until refreshed.
            headingFresh = false
        }
        if let fix = compassLocation, !Self.usableFix(fix, now: now) { compassLocation = nil }
        if !headingFresh && now.timeIntervalSince(lastHeadingRestart) >= 20 {
            retryHeading()
        }
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            if manager === self.compassManager {
                if self.headingActive {
                    if status == .authorizedWhenInUse || status == .authorizedAlways {
                        self.compassManager.startUpdatingLocation()
                    } else {
                        self.compassManager.stopUpdatingLocation()
                        self.compassLocation = nil
                        self.compassReading = self.compassReading?.magneticOnly()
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
                guard self.headingActive, self.compassAuthorized else { return }
                if Self.usableFix(loc) { self.compassLocation = loc }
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
            guard self.headingActive, abs(Date().timeIntervalSince(timestamp)) <= 30 else { return }
            self.headingTimestamp = timestamp
            // A cached heading from just before opening the screen is only an approximate reading.
            self.headingFresh = timestamp >= self.headingSessionStart
            self.compassReading = CompassReading(trueHeading: self.compassAuthorized ? trueHeading : -1,
                                                 magneticHeading: magneticHeading, accuracy: accuracy)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            if manager === self.compassManager {
                guard self.headingActive else { return }
                let code = (error as? CLError)?.code
                if code == .headingFailure {
                    // A real heading failure is different from a GPS failure.
                    self.compassReading = CompassReading(trueHeading: -1, magneticHeading: -1, accuracy: -1)
                    self.headingTimestamp = nil
                    self.headingFresh = false
                } else if code == .denied || !self.compassAuthorized {
                    self.compassLocation = nil
                    self.compassReading = self.compassReading?.magneticOnly()
                }
                // locationUnknown/network errors do not erase a valid compass measurement.
            } else {
                self.onFailure?()
            }
        }
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
}
