import Foundation
import CoreLocation

struct Beacon: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var uuid: UUID
    var major: UInt16
    var minor: UInt16
    /// Position on the floor plan in normalized coordinates [0,1]
    var floorPosition: CGPoint
    var floor: Int
    var cloudAnchorId: String?

    init(
        id: UUID = UUID(),
        name: String,
        uuid: UUID,
        major: UInt16,
        minor: UInt16,
        floorPosition: CGPoint,
        floor: Int = 0,
        cloudAnchorId: String? = nil
    ) {
        self.id = id
        self.name = name
        self.uuid = uuid
        self.major = major
        self.minor = minor
        self.floorPosition = floorPosition
        self.floor = floor
        self.cloudAnchorId = cloudAnchorId
    }

    func region() -> CLBeaconRegion {
        let constraint = CLBeaconIdentityConstraint(uuid: uuid, major: major, minor: minor)
        return CLBeaconRegion(beaconIdentityConstraint: constraint, identifier: id.uuidString)
    }
}

struct BeaconReading: Equatable {
    let beacon: Beacon
    let rssi: Int
    let accuracy: CLLocationAccuracy // estimated distance in metres
    let proximity: CLProximity
    let timestamp: Date
}

extension BeaconReading {
    /// Path-loss model: distance from RSSI and measured power.
    static func estimatedDistance(rssi: Int, measuredPower: Int = -59) -> Double {
        guard rssi != 0 else { return -1 }
        let ratio = Double(rssi) / Double(measuredPower)
        if ratio < 1.0 {
            return pow(ratio, 10)
        }
        return 0.89976 * pow(ratio, 7.7095) + 0.111
    }
}
