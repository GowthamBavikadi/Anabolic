import Foundation
import CoreLocation
import UserNotifications
import UIKit

struct SavedGymLocation: Identifiable, Codable, Equatable {
    var name: String
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double = 150
    var recordedAt: Date = Date()

    var id: String { name.lowercased() }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

@MainActor
final class GymLocationManager: NSObject, ObservableObject {
    static let shared = GymLocationManager()

    @Published private(set) var savedLocations: [SavedGymLocation] = []
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var isRecordingLocation: Bool = false
    @Published private(set) var isMonitoringExit: Bool = false
    @Published private(set) var activeMonitoredGymName: String? = nil
    @Published private(set) var statusMessage: String? = nil
    @Published var autoEndEnabled: Bool {
        didSet {
            UserDefaults.standard.set(autoEndEnabled, forKey: Self.autoEndEnabledKey)
            if !autoEndEnabled {
                stopMonitoring()
            }
        }
    }

    var onAutoEndSession: (() -> Void)?

    private let locationManager = CLLocationManager()
    private var pendingRecordGymName: String? = nil
    private var confirmedInsideRegion: Bool {
        get { UserDefaults.standard.bool(forKey: Self.confirmedInsideKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.confirmedInsideKey) }
    }

    private static let savedLocationsKey = "savedGymCoordinates_v1"
    private static let autoEndEnabledKey = "gymAutoEndSessionEnabled_v1"
    private static let confirmedInsideKey = "gymGeofenceConfirmedInside_v1"
    private static let monitoredGymNameKey = "gymGeofenceMonitoredName_v1"
    private static let regionIdentifierPrefix = "com.gowtham.anabolic.exit."

    private static let activeSessionStartKey = "activeWorkoutSessionStartTime"
    private static let recordedSessionsKey = "recordedWorkoutSessionsData"

    private override init() {
        if UserDefaults.standard.object(forKey: Self.autoEndEnabledKey) == nil {
            self.autoEndEnabled = true
        } else {
            self.autoEndEnabled = UserDefaults.standard.bool(forKey: Self.autoEndEnabledKey)
        }
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        authorizationStatus = locationManager.authorizationStatus
        loadSavedLocations()
        restoreMonitoringState()
    }

    func location(for gymName: String) -> SavedGymLocation? {
        savedLocations.first { $0.name.caseInsensitiveCompare(gymName) == .orderedSame }
    }

    var hasAnySavedLocation: Bool {
        !savedLocations.isEmpty
    }

    var isAlwaysAuthorized: Bool {
        authorizationStatus == .authorizedAlways
    }

    var isAuthorizedForWhenInUse: Bool {
        authorizationStatus == .authorizedWhenInUse
    }

    var isDeniedOrRestricted: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    var isReducedAccuracy: Bool {
        locationManager.accuracyAuthorization == .reducedAccuracy
    }

    func recordCurrentLocation(for gymName: String) {
        let trimmed = gymName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        statusMessage = nil
        pendingRecordGymName = trimmed
        isRecordingLocation = true

        requestNotificationPermissionIfNeeded()

        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .denied, .restricted:
            pendingRecordGymName = nil
            isRecordingLocation = false
            statusMessage = "Location access is disabled. Enable it in iOS Settings to record your gym."
        @unknown default:
            pendingRecordGymName = nil
            isRecordingLocation = false
        }
    }

    func requestAlwaysAuthorizationForBackgroundExit() {
        guard locationManager.authorizationStatus == .authorizedWhenInUse else { return }
        locationManager.requestAlwaysAuthorization()
    }

    func removeLocation(for gymName: String) {
        savedLocations.removeAll { $0.name.caseInsensitiveCompare(gymName) == .orderedSame }
        saveLocations()
        if let monitored = activeMonitoredGymName, monitored.caseInsensitiveCompare(gymName) == .orderedSame {
            stopMonitoring()
        }
    }

    func startExitMonitoringIfNeeded(for activeGymName: String?) {
        guard autoEndEnabled else { return }
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }

        let target: SavedGymLocation?
        if let name = activeGymName?.trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty,
           let matched = location(for: name) {
            target = matched
        } else {
            target = savedLocations.first
        }

        guard let gym = target else { return }
        guard authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways else { return }

        clearMonitoredRegions()

        let clampedRadius = max(100, min(gym.radiusMeters, locationManager.maximumRegionMonitoringDistance))
        let region = CLCircularRegion(
            center: gym.coordinate,
            radius: clampedRadius,
            identifier: Self.regionIdentifierPrefix + gym.id
        )
        region.notifyOnEntry = false
        region.notifyOnExit = true

        confirmedInsideRegion = false
        activeMonitoredGymName = gym.name
        UserDefaults.standard.set(gym.name, forKey: Self.monitoredGymNameKey)
        isMonitoringExit = true

        locationManager.startMonitoring(for: region)
        locationManager.requestState(for: region)
    }

    func stopMonitoring() {
        clearMonitoredRegions()
        confirmedInsideRegion = false
        activeMonitoredGymName = nil
        UserDefaults.standard.removeObject(forKey: Self.monitoredGymNameKey)
        isMonitoringExit = false
    }

    private func clearMonitoredRegions() {
        for region in locationManager.monitoredRegions where region.identifier.hasPrefix(Self.regionIdentifierPrefix) {
            locationManager.stopMonitoring(for: region)
        }
    }

    private func restoreMonitoringState() {
        let activeRegions = locationManager.monitoredRegions.filter {
            $0.identifier.hasPrefix(Self.regionIdentifierPrefix)
        }
        let hasActiveSession = UserDefaults.standard.double(forKey: Self.activeSessionStartKey) > 0
        if hasActiveSession && !activeRegions.isEmpty {
            isMonitoringExit = true
            activeMonitoredGymName = UserDefaults.standard.string(forKey: Self.monitoredGymNameKey)
        } else if !activeRegions.isEmpty {
            stopMonitoring()
        }
    }

    private func handleGymExit(regionName: String) {
        stopMonitoring()

        let startTimestamp = UserDefaults.standard.double(forKey: Self.activeSessionStartKey)
        guard startTimestamp > 0 else { return }

        let durationSeconds = max(0, Date().timeIntervalSince1970 - startTimestamp)

        if let onAutoEndSession {
            onAutoEndSession()
        } else {
            let start = Date(timeIntervalSince1970: startTimestamp)
            let end = Date()
            let session = RecordedWorkoutSession(startDate: start, endDate: end, duration: end.timeIntervalSince(start))

            var existing: [RecordedWorkoutSession] = []
            if let data = UserDefaults.standard.data(forKey: Self.recordedSessionsKey),
               let decoded = try? JSONDecoder().decode([RecordedWorkoutSession].self, from: data) {
                existing = decoded
            }
            existing.insert(session, at: 0)
            if let encoded = try? JSONEncoder().encode(existing) {
                UserDefaults.standard.set(encoded, forKey: Self.recordedSessionsKey)
            }
            UserDefaults.standard.removeObject(forKey: Self.activeSessionStartKey)
        }

        sendAutoEndNotification(gymName: regionName, duration: durationSeconds)
    }

    private func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func sendAutoEndNotification(gymName: String, duration: TimeInterval) {
        let totalMinutes = max(1, Int((duration / 60).rounded()))
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        let formatted = hours > 0 ? "\(hours)h \(mins)m" : "\(mins) min"

        let content = UNMutableNotificationContent()
        content.title = "Workout Session Ended"
        content.body = "You left \(gymName). Saved duration: \(formatted)."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "anabolic.autoend.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    private func loadSavedLocations() {
        guard let data = UserDefaults.standard.data(forKey: Self.savedLocationsKey),
              let decoded = try? JSONDecoder().decode([SavedGymLocation].self, from: data) else { return }
        savedLocations = decoded
    }

    private func saveLocations() {
        if let data = try? JSONEncoder().encode(savedLocations) {
            UserDefaults.standard.set(data, forKey: Self.savedLocationsKey)
        }
    }
}

extension GymLocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status

            if let pendingName = self.pendingRecordGymName {
                switch status {
                case .authorizedWhenInUse, .authorizedAlways:
                    self.locationManager.requestLocation()
                case .denied, .restricted:
                    self.pendingRecordGymName = nil
                    self.isRecordingLocation = false
                    self.statusMessage = "Location access is disabled. Enable it in iOS Settings to record your gym."
                default:
                    break
                }
                _ = pendingName
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let lat = loc.coordinate.latitude
        let lon = loc.coordinate.longitude
        Task { @MainActor in
            guard let gymName = self.pendingRecordGymName else { return }
            self.pendingRecordGymName = nil
            self.isRecordingLocation = false

            let saved = SavedGymLocation(name: gymName, latitude: lat, longitude: lon, radiusMeters: 150, recordedAt: Date())
            self.savedLocations.removeAll { $0.name.caseInsensitiveCompare(gymName) == .orderedSame }
            self.savedLocations.insert(saved, at: 0)
            self.saveLocations()

            UINotificationFeedbackGenerator().notificationOccurred(.success)
            self.statusMessage = "Saved location for \(gymName)."

            if UserDefaults.standard.double(forKey: Self.activeSessionStartKey) > 0 {
                self.startExitMonitoringIfNeeded(for: gymName)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let message = error.localizedDescription
        Task { @MainActor in
            if self.pendingRecordGymName != nil {
                self.pendingRecordGymName = nil
                self.isRecordingLocation = false
                self.statusMessage = "Couldn't get location: \(message)"
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard region.identifier.hasPrefix(Self.regionIdentifierPrefix) else { return }
        Task { @MainActor in
            switch state {
            case .inside:
                self.confirmedInsideRegion = true
            case .outside:
                if self.confirmedInsideRegion {
                    let name = self.activeMonitoredGymName ?? "the gym"
                    self.handleGymExit(regionName: name)
                } else {
                    self.stopMonitoring()
                }
            case .unknown:
                break
            @unknown default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard region.identifier.hasPrefix(Self.regionIdentifierPrefix) else { return }
        Task { @MainActor in
            let name = self.activeMonitoredGymName ?? "the gym"
            self.handleGymExit(regionName: name)
        }
    }
}
