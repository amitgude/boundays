import Foundation
import CoreLocation
import SwiftData
import Observation

/// Turns a location into an ISO country code. A protocol so tests can skip the network.
protocol CountryResolver {
    func countryCode(for location: CLLocation) async -> String?
}

/// Apple's reverse geocoder. The only network use in the app, and only a coordinate leaves the device.
/// The last answer is cached so a few kilometres of movement never trigger another lookup.
struct GeocoderCountryResolver: CountryResolver {
    private static let cacheKey = "lastGeocode"

    func countryCode(for location: CLLocation) async -> String? {
        if let cached = Self.cached(near: location) { return cached }
        let marks = try? await CLGeocoder().reverseGeocodeLocation(location)
        guard let code = marks?.first?.isoCountryCode else { return nil }
        UserDefaults.standard.set(["lat": location.coordinate.latitude, "lon": location.coordinate.longitude,
                                   "code": code, "at": Date().timeIntervalSince1970] as [String: Any], forKey: Self.cacheKey)
        return code
    }

    private static func cached(near location: CLLocation) -> String? {
        guard let dict = UserDefaults.standard.dictionary(forKey: cacheKey),
              let lat = dict["lat"] as? Double, let lon = dict["lon"] as? Double,
              let code = dict["code"] as? String, let at = dict["at"] as? Double,
              Date().timeIntervalSince1970 - at < 12 * 3600,
              location.distance(from: CLLocation(latitude: lat, longitude: lon)) < 25_000 else { return nil }
        return code
    }
}

/// GPS auto-tracking: significant-change and visit monitoring when "Always" is granted, a foreground fix when
/// only "While Using" is. Every result becomes a day record; manual entries always win.
@Observable @MainActor
final class LocationTracker: NSObject, CLLocationManagerDelegate {
    enum Access: Equatable { case notDetermined, denied, whenInUse, always }

    private(set) var access: Access = .notDetermined
    private(set) var isEnabled: Bool
    private(set) var lastCountry: String?
    private(set) var lastRecordedAt: Date?

    private static let enabledKey = "autoTrackingEnabled"
    private let manager = CLLocationManager()
    private let container: ModelContainer
    private let resolver: CountryResolver
    private var wantsAlways = false

    init(container: ModelContainer, resolver: CountryResolver = GeocoderCountryResolver()) {
        self.container = container
        self.resolver = resolver
        self.isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer      // a country, not a street: coarse saves battery
        manager.pausesLocationUpdatesAutomatically = true
        access = Self.map(manager.authorizationStatus)
        if isEnabled { startMonitoring() }
    }

    // MARK: Turning it on and off

    /// Called after the Milo primer. Asks "While Using" first; "Always" follows once that is granted.
    func enable() {
        isEnabled = true
        UserDefaults.standard.set(true, forKey: Self.enabledKey)
        wantsAlways = true
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse: manager.requestAlwaysAuthorization(); startMonitoring()
        case .authorizedAlways: startMonitoring()
        default: break
        }
    }

    func disable() {
        isEnabled = false
        UserDefaults.standard.set(false, forKey: Self.enabledKey)
        manager.stopMonitoringSignificantLocationChanges()
        manager.stopMonitoringVisits()
    }

    /// A single fresh fix when the app opens, which is what makes "While Using" enough.
    func refreshOnForeground() {
        guard isEnabled, access == .whenInUse || access == .always else { return }
        manager.requestLocation()
    }

    private func startMonitoring() {
        guard isEnabled else { return }
        if access == .always {
            manager.allowsBackgroundLocationUpdates = false
            manager.startMonitoringSignificantLocationChanges()
            manager.startMonitoringVisits()
        }
        if access == .whenInUse || access == .always { manager.requestLocation() }
    }

    private static func map(_ status: CLAuthorizationStatus) -> Access {
        switch status {
        case .authorizedAlways: .always
        case .authorizedWhenInUse: .whenInUse
        case .denied, .restricted: .denied
        default: .notDetermined
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.access = Self.map(status)
            if self.wantsAlways, status == .authorizedWhenInUse {
                self.wantsAlways = false
                self.manager.requestAlwaysAuthorization()
            }
            self.startMonitoring()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in await self.record(location, days: nil) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didVisit visit: CLVisit) {
        let location = CLLocation(latitude: visit.coordinate.latitude, longitude: visit.coordinate.longitude)
        let arrival = visit.arrivalDate, departure = visit.departureDate
        Task { @MainActor in
            let today = Day(date: .now)
            let days = arrival == .distantPast ? nil
                : AutoTrackingLog.visitDays(arrival: arrival, departure: departure, today: today)
            await self.record(location, days: days)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Transient (no signal, request superseded). The next significant change or app open tries again.
    }

    // MARK: Recording

    private func record(_ location: CLLocation, days: ClosedRange<Day>?) async {
        guard isEnabled, let code = await resolver.countryCode(for: location) else { return }
        let today = Day(date: .now)
        let range = days ?? today...today
        let context = ModelContext(container)
        AutoTrackingLog.record(country: code, days: range, into: context)
        lastCountry = code
        lastRecordedAt = .now
    }
}
