import CoreLocation
import MapKit

/// One-shot "where am I?" with a readable place name, for the "My location" option.
@MainActor
final class LocationService {
    enum LocationError: Error { case denied, unavailable }

    /// Gives up after `timeout` so callers (onboarding, settings) never wait forever without a GPS fix.
    func locate(timeout: Duration = .seconds(10)) async throws -> SavedLocation {
        try await withThrowingTaskGroup(of: SavedLocation.self) { group in
            group.addTask { try await self.firstFix() }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw LocationError.unavailable
            }
            defer { group.cancelAll() }
            guard let location = try await group.next() else { throw LocationError.unavailable }
            return location
        }
    }

    private func firstFix() async throws -> SavedLocation {
        // Holding a session triggers the permission prompt and keeps authorization while we wait for a fix.
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }

        for try await update in CLLocationUpdate.liveUpdates() {
            try Task.checkCancellation()
            if update.authorizationDenied || update.authorizationDeniedGlobally { throw LocationError.denied }
            guard let location = update.location else { continue }
            let coordinate = location.coordinate
            let fallback = City.nearest(latitude: coordinate.latitude, longitude: coordinate.longitude).name
            return SavedLocation(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                name: await Self.placeName(for: location) ?? fallback
            )
        }
        throw LocationError.unavailable
    }

    private static func placeName(for location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        return try? await request.mapItems.first?.addressRepresentations?.cityName
    }
}
