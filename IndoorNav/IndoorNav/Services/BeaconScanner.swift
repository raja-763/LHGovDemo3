import Foundation
import CoreLocation

protocol BeaconScannerDelegate: AnyObject {
    func beaconScanner(_ scanner: BeaconScanner, didRange readings: [BeaconReading])
    func beaconScanner(_ scanner: BeaconScanner, didFailWith error: Error)
    func beaconScannerDidUpdateAuthorization(_ scanner: BeaconScanner, authorized: Bool)
}

final class BeaconScanner: NSObject {

    weak var delegate: BeaconScannerDelegate?

    private let locationManager = CLLocationManager()
    private var monitoredBeacons: [Beacon] = []
    private var isScanning = false

    override init() {
        super.init()
        locationManager.delegate = self
    }

    // MARK: - Public

    func requestAuthorization() {
        locationManager.requestAlwaysAuthorization()
    }

    func start(beacons: [Beacon]) {
        guard !isScanning else { return }
        monitoredBeacons = beacons
        isScanning = true

        // Group beacons by UUID to minimise regions (CoreLocation limit: 20 regions)
        let uuidGroups = Dictionary(grouping: beacons, by: { $0.uuid })
        for (uuid, _) in uuidGroups {
            let constraint = CLBeaconIdentityConstraint(uuid: uuid)
            let region = CLBeaconRegion(beaconIdentityConstraint: constraint, identifier: uuid.uuidString)
            region.notifyEntryStateOnDisplay = true
            locationManager.startMonitoring(for: region)
            locationManager.startRangingBeacons(satisfying: constraint)
        }
    }

    func stop() {
        guard isScanning else { return }
        isScanning = false
        for region in locationManager.monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
        for constraint in locationManager.rangedBeaconConstraints {
            locationManager.stopRangingBeacons(satisfying: constraint)
        }
    }

    // MARK: - Private

    private func beacon(matching clBeacon: CLBeacon) -> Beacon? {
        monitoredBeacons.first {
            $0.uuid == clBeacon.uuid &&
            $0.major == UInt16(clBeacon.major.intValue) &&
            $0.minor == UInt16(clBeacon.minor.intValue)
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension BeaconScanner: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let authorized = manager.authorizationStatus == .authorizedAlways ||
                         manager.authorizationStatus == .authorizedWhenInUse
        delegate?.beaconScannerDidUpdateAuthorization(self, authorized: authorized)
    }

    func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon], satisfying constraint: CLBeaconIdentityConstraint) {
        let readings: [BeaconReading] = beacons.compactMap { clBeacon in
            guard let knownBeacon = beacon(matching: clBeacon), clBeacon.rssi != 0 else { return nil }
            return BeaconReading(
                beacon: knownBeacon,
                rssi: clBeacon.rssi,
                accuracy: clBeacon.accuracy,
                proximity: clBeacon.proximity,
                timestamp: Date()
            )
        }
        guard !readings.isEmpty else { return }
        DispatchQueue.main.async { self.delegate?.beaconScanner(self, didRange: readings) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { self.delegate?.beaconScanner(self, didFailWith: error) }
    }

    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        DispatchQueue.main.async { self.delegate?.beaconScanner(self, didFailWith: error) }
    }
}
