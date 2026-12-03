import Foundation
import CoreGraphics

/// Estimates the user's 2D position on the floor plan using weighted centroid
/// from beacon RSSI readings. For production, replace with a full trilateration
/// or Kalman-filter approach.
final class PositioningEngine {

    struct Position {
        var point: CGPoint       // normalised [0,1] floor plan coordinates
        var confidence: Double   // 0–1, higher = more beacons / stronger signal
        var floor: Int
    }

    private var lastPosition: Position?
    private let smoothingFactor: Double = 0.3  // EMA alpha

    // MARK: - Public

    func update(with readings: [BeaconReading]) -> Position? {
        let validReadings = readings.filter { $0.accuracy > 0 && $0.accuracy < 30 }
        guard !validReadings.isEmpty else { return lastPosition }

        // Weighted centroid: weight = 1 / distance²
        var totalWeight = 0.0
        var wx = 0.0
        var wy = 0.0

        for reading in validReadings {
            let d = max(reading.accuracy, 0.1)
            let w = 1.0 / (d * d)
            wx += w * Double(reading.beacon.floorPosition.x)
            wy += w * Double(reading.beacon.floorPosition.y)
            totalWeight += w
        }

        let rawX = wx / totalWeight
        let rawY = wy / totalWeight

        let confidence = min(Double(validReadings.count) / 3.0, 1.0)

        let floor = validReadings
            .map { $0.beacon.floor }
            .mostFrequent() ?? 0

        let newPoint = CGPoint(x: rawX, y: rawY)
        let smoothed = smooth(new: newPoint)

        let position = Position(point: smoothed, confidence: confidence, floor: floor)
        lastPosition = position
        return position
    }

    // MARK: - Private

    private func smooth(new: CGPoint) -> CGPoint {
        guard let last = lastPosition else { return new }
        let α = smoothingFactor
        return CGPoint(
            x: α * Double(new.x) + (1 - α) * Double(last.point.x),
            y: α * Double(new.y) + (1 - α) * Double(last.point.y)
        )
    }
}

private extension Array where Element: Hashable {
    func mostFrequent() -> Element? {
        let counts = self.reduce(into: [:]) { $0[$1, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key
    }
}
