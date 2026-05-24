import Foundation
import ARKit
import ARCore

protocol CloudAnchorServiceDelegate: AnyObject {
    func cloudAnchorService(_ service: CloudAnchorService, didHostAnchor anchorId: String, for beaconId: UUID)
    func cloudAnchorService(_ service: CloudAnchorService, didResolveAnchor anchor: ARAnchor, anchorId: String)
    func cloudAnchorService(_ service: CloudAnchorService, didFailWithError error: Error, anchorId: String?)
}

final class CloudAnchorService: NSObject {

    weak var delegate: CloudAnchorServiceDelegate?

    private var garSession: GARSession?
    private var pendingHostBeaconId: UUID?
    private var resolveCallbacks: [String: (ARAnchor?) -> Void] = [:]

    // MARK: - Setup

    func configure(with arSession: ARSession) throws {
        let garSession = try GARSession(apiKey: apiKey(), bundleIdentifier: nil)
        garSession.delegate = self
        garSession.delegateQueue = DispatchQueue.main
        self.garSession = garSession

        // Connect ARKit session to ARCore
        let config = GARSessionConfiguration()
        config.cloudAnchorMode = .enabled
        var error: NSError?
        garSession.setConfiguration(config, error: &error)
        if let error { throw error }
    }

    func update(frame: ARFrame) {
        try? garSession?.update(frame)
    }

    // MARK: - Host

    func hostAnchor(_ anchor: ARAnchor, for beaconId: UUID) {
        guard let garSession else { return }
        pendingHostBeaconId = beaconId
        do {
            try garSession.hostCloudAnchor(anchor, ttlDays: 365)
        } catch {
            delegate?.cloudAnchorService(self, didFailWithError: error, anchorId: nil)
        }
    }

    // MARK: - Resolve

    func resolveAnchor(id anchorId: String, completion: @escaping (ARAnchor?) -> Void) {
        guard let garSession else { completion(nil); return }
        resolveCallbacks[anchorId] = completion
        do {
            try garSession.resolveCloudAnchor(anchorId)
        } catch {
            resolveCallbacks.removeValue(forKey: anchorId)
            completion(nil)
        }
    }

    // MARK: - Private

    private func apiKey() -> String {
        Bundle.main.infoDictionary?["GARCoreCloudAnchorAPIKey"] as? String ?? ""
    }
}

// MARK: - GARSessionDelegate

extension CloudAnchorService: GARSessionDelegate {

    func session(_ session: GARSession, didHost anchor: GARAnchor) {
        guard let cloudId = anchor.cloudIdentifier,
              let beaconId = pendingHostBeaconId else { return }
        pendingHostBeaconId = nil
        delegate?.cloudAnchorService(self, didHostAnchor: cloudId, for: beaconId)
    }

    func session(_ session: GARSession, didFailToHost anchor: GARAnchor) {
        pendingHostBeaconId = nil
        let error = NSError(domain: "CloudAnchorService", code: -1,
                            userInfo: [NSLocalizedDescriptionKey: "Failed to host cloud anchor (state: \(anchor.cloudState.rawValue))"])
        delegate?.cloudAnchorService(self, didFailWithError: error, anchorId: nil)
    }

    func session(_ session: GARSession, didResolve anchor: GARAnchor) {
        guard let cloudId = anchor.cloudIdentifier,
              let arAnchor = anchor.hasValidTransform ? ARAnchor(transform: anchor.transform) : nil else { return }
        let callback = resolveCallbacks.removeValue(forKey: cloudId)
        callback?(arAnchor)
        delegate?.cloudAnchorService(self, didResolveAnchor: arAnchor, anchorId: cloudId)
    }

    func session(_ session: GARSession, didFailToResolve anchor: GARAnchor) {
        guard let cloudId = anchor.cloudIdentifier else { return }
        let callback = resolveCallbacks.removeValue(forKey: cloudId)
        callback?(nil)
        let error = NSError(domain: "CloudAnchorService", code: -2,
                            userInfo: [NSLocalizedDescriptionKey: "Failed to resolve cloud anchor \(cloudId)"])
        delegate?.cloudAnchorService(self, didFailWithError: error, anchorId: cloudId)
    }
}

// MARK: - GARAnchor convenience

private extension GARAnchor {
    var hasValidTransform: Bool {
        cloudState == .success
    }
}
