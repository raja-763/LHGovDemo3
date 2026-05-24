import UIKit
import ARKit
import SceneKit
import Combine

final class ARNavigationViewController: UIViewController {

    // MARK: - Dependencies

    private var floorPlan: FloorPlan!
    private var beaconScanner: BeaconScanner!
    private var posEngine: PositioningEngine!
    private var navService: NavigationService!
    private var cloudAnchorService: CloudAnchorService!

    func configure(
        floorPlan: FloorPlan,
        beaconScanner: BeaconScanner,
        posEngine: PositioningEngine,
        navigationService: NavigationService,
        cloudAnchorService: CloudAnchorService
    ) {
        self.floorPlan = floorPlan
        self.beaconScanner = beaconScanner
        self.posEngine = posEngine
        self.navService = navigationService
        self.cloudAnchorService = cloudAnchorService
    }

    // MARK: - UI

    private let sceneView = ARSCNView()
    private let statusLabel = UILabel()
    private let distanceLabel = UILabel()
    private let arrivedBanner = UIView()
    private let hostAnchorButton = UIButton(type: .system)

    private var arrowNode: SCNNode?
    private var waypointNodes: [UUID: SCNNode] = [:]
    private var cancellables = Set<AnyCancellable>()
    private var userARPosition: SIMD3<Float>?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupAR()
        setupOverlayUI()
        bindNavService()
        beaconScanner.delegate = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        startARSession()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sceneView.session.pause()
    }

    // MARK: - AR Setup

    private func setupAR() {
        sceneView.frame = view.bounds
        sceneView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        sceneView.delegate = self
        sceneView.session.delegate = self
        sceneView.automaticallyUpdatesLighting = true
        sceneView.debugOptions = []
        view.addSubview(sceneView)
    }

    private func startARSession() {
        guard ARWorldTrackingConfiguration.isSupported else {
            statusLabel.text = "ARKit not supported on this device"
            return
        }
        let config = ARWorldTrackingConfiguration()
        config.worldAlignment = .gravity
        config.planeDetection = [.horizontal]
        sceneView.session.run(config, options: [.resetTracking, .removeExistingAnchors])
        try? cloudAnchorService.configure(with: sceneView.session)
        cloudAnchorService.delegate = self
    }

    // MARK: - Overlay UI

    private func setupOverlayUI() {
        // Status
        statusLabel.text = "Scanning beacons..."
        statusLabel.textColor = .white
        statusLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        statusLabel.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        statusLabel.textAlignment = .center
        statusLabel.layer.cornerRadius = 8
        statusLabel.clipsToBounds = true
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)

        // Distance
        distanceLabel.text = ""
        distanceLabel.textColor = .white
        distanceLabel.font = .monospacedDigitSystemFont(ofSize: 28, weight: .bold)
        distanceLabel.textAlignment = .center
        distanceLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(distanceLabel)

        // Arrived banner
        arrivedBanner.backgroundColor = UIColor.systemGreen.withAlphaComponent(0.9)
        arrivedBanner.layer.cornerRadius = 16
        arrivedBanner.isHidden = true
        arrivedBanner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(arrivedBanner)
        let arrivedLbl = UILabel()
        arrivedLbl.text = "You have arrived!"
        arrivedLbl.textColor = .white
        arrivedLbl.font = .systemFont(ofSize: 22, weight: .bold)
        arrivedLbl.translatesAutoresizingMaskIntoConstraints = false
        arrivedBanner.addSubview(arrivedLbl)

        // Host anchor button
        hostAnchorButton.setTitle("Place Anchor", for: .normal)
        hostAnchorButton.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.85)
        hostAnchorButton.setTitleColor(.white, for: .normal)
        hostAnchorButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .semibold)
        hostAnchorButton.layer.cornerRadius = 10
        hostAnchorButton.translatesAutoresizingMaskIntoConstraints = false
        hostAnchorButton.addTarget(self, action: #selector(hostAnchorTapped), for: .touchUpInside)
        view.addSubview(hostAnchorButton)

        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, multiplier: 0.9),
            statusLabel.heightAnchor.constraint(equalToConstant: 34),

            distanceLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -80),
            distanceLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            arrivedBanner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            arrivedBanner.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            arrivedBanner.widthAnchor.constraint(equalToConstant: 260),
            arrivedBanner.heightAnchor.constraint(equalToConstant: 64),
            arrivedLbl.centerXAnchor.constraint(equalTo: arrivedBanner.centerXAnchor),
            arrivedLbl.centerYAnchor.constraint(equalTo: arrivedBanner.centerYAnchor),

            hostAnchorButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            hostAnchorButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
            hostAnchorButton.widthAnchor.constraint(equalToConstant: 120),
            hostAnchorButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    // MARK: - Nav bindings

    private func bindNavService() {
        navService.$nextStep
            .receive(on: DispatchQueue.main)
            .sink { [weak self] node in self?.updateArrow(toward: node) }
            .store(in: &cancellables)

        navService.$distanceToNext
            .receive(on: DispatchQueue.main)
            .sink { [weak self] d in
                guard d > 0 else { self?.distanceLabel.text = ""; return }
                self?.distanceLabel.text = String(format: "%.1f m", d)
            }
            .store(in: &cancellables)

        navService.$hasArrived
            .receive(on: DispatchQueue.main)
            .sink { [weak self] arrived in
                self?.arrivedBanner.isHidden = !arrived
                if arrived { self?.clearWaypoints() }
            }
            .store(in: &cancellables)

        navService.$currentPath
            .receive(on: DispatchQueue.main)
            .sink { [weak self] path in self?.rebuildWaypointNodes(for: path) }
            .store(in: &cancellables)
    }

    // MARK: - AR scene management

    private func updateArrow(toward node: NavigationNode?) {
        arrowNode?.removeFromParentNode()
        guard let node else { return }
        guard let cameraTransform = sceneView.session.currentFrame?.camera.transform else { return }

        let cameraPos = SIMD3<Float>(cameraTransform.columns.3.x,
                                     cameraTransform.columns.3.y,
                                     cameraTransform.columns.3.z)
        let targetPos = node.position
        let bearing = atan2(targetPos.x - cameraPos.x, targetPos.z - cameraPos.z)

        let arrow = SCNNode()
        let cone = SCNCone(topRadius: 0, bottomRadius: 0.15, height: 0.4)
        cone.firstMaterial?.diffuse.contents = UIColor.systemBlue
        let coneNode = SCNNode(geometry: cone)
        coneNode.eulerAngles.x = -.pi / 2

        let cylinder = SCNCylinder(radius: 0.05, height: 0.3)
        cylinder.firstMaterial?.diffuse.contents = UIColor.systemBlue
        let cylNode = SCNNode(geometry: cylinder)
        cylNode.position.z = 0.35

        arrow.addChildNode(coneNode)
        arrow.addChildNode(cylNode)

        // Place 1.5 m in front of camera, slightly below eye level
        arrow.position = SCNVector3(
            cameraPos.x + sin(bearing) * 1.5,
            cameraPos.y - 0.3,
            cameraPos.z + cos(bearing) * 1.5
        )
        arrow.eulerAngles.y = -bearing

        sceneView.scene.rootNode.addChildNode(arrow)
        arrowNode = arrow
    }

    private func rebuildWaypointNodes(for path: [NavigationNode]) {
        clearWaypoints()
        for node in path.dropFirst() {
            let sphere = SCNSphere(radius: 0.08)
            sphere.firstMaterial?.diffuse.contents = node.isDestination ? UIColor.systemGreen : UIColor.systemYellow
            let n = SCNNode(geometry: sphere)
            n.position = SCNVector3(node.position.x, node.position.y + 0.05, node.position.z)
            sceneView.scene.rootNode.addChildNode(n)
            waypointNodes[node.id] = n

            let text = SCNText(string: node.label, extrusionDepth: 0.01)
            text.font = UIFont.systemFont(ofSize: 0.15)
            text.firstMaterial?.diffuse.contents = UIColor.white
            let textNode = SCNNode(geometry: text)
            textNode.scale = SCNVector3(1, 1, 1)
            textNode.position = SCNVector3(node.position.x - 0.2, node.position.y + 0.2, node.position.z)
            sceneView.scene.rootNode.addChildNode(textNode)
            let billboardConstraint = SCNBillboardConstraint()
            billboardConstraint.freeAxes = .Y
            textNode.constraints = [billboardConstraint]
        }
    }

    private func clearWaypoints() {
        waypointNodes.values.forEach { $0.removeFromParentNode() }
        waypointNodes.removeAll()
    }

    // MARK: - Host anchor

    @objc private func hostAnchorTapped() {
        guard let frame = sceneView.session.currentFrame else { return }
        let anchor = ARAnchor(transform: frame.camera.transform)
        sceneView.session.add(anchor: anchor)

        // Associate with first beacon that doesn't have a cloud anchor yet
        if let beacon = floorPlan.beacons.first(where: { $0.cloudAnchorId == nil }) {
            cloudAnchorService.hostAnchor(anchor, for: beacon.id)
            statusLabel.text = "Hosting anchor for \(beacon.name)..."
        }
    }
}

// MARK: - ARSCNViewDelegate

extension ARNavigationViewController: ARSCNViewDelegate {
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        guard let frame = sceneView.session.currentFrame else { return }
        cloudAnchorService.update(frame: frame)

        let t = frame.camera.transform
        let pos = SIMD3<Float>(t.columns.3.x, t.columns.3.y, t.columns.3.z)
        userARPosition = pos
        navService.updateUserPosition(pos)

        DispatchQueue.main.async { self.updateArrow(toward: self.navService.nextStep) }
    }
}

// MARK: - ARSessionDelegate

extension ARNavigationViewController: ARSessionDelegate {
    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        DispatchQueue.main.async {
            switch camera.trackingState {
            case .normal: self.statusLabel.text = "Tracking active"
            case .limited(let reason):
                switch reason {
                case .initializing:  self.statusLabel.text = "Initializing AR..."
                case .excessiveMotion: self.statusLabel.text = "Slow down for better tracking"
                case .insufficientFeatures: self.statusLabel.text = "More visual detail needed"
                case .relocalizing: self.statusLabel.text = "Relocalizing..."
                @unknown default: self.statusLabel.text = "Limited tracking"
                }
            case .notAvailable: self.statusLabel.text = "AR tracking unavailable"
            }
        }
    }
}

// MARK: - BeaconScannerDelegate

extension ARNavigationViewController: BeaconScannerDelegate {
    func beaconScanner(_ scanner: BeaconScanner, didRange readings: [BeaconReading]) {
        guard let position = posEngine.update(with: readings) else { return }
        // Map beacon position to AR world coordinates (simplified — assumes beacon
        // positions map 1:1 to AR world metres from origin)
        let arPos = SIMD3<Float>(
            Float(position.point.x) * Float(floorPlan.realWorldSize.width),
            0,
            Float(position.point.y) * Float(floorPlan.realWorldSize.height)
        )
        navService.updateUserPosition(arPos)

        DispatchQueue.main.async {
            let nearest = readings.min(by: { $0.accuracy < $1.accuracy })
            if let n = nearest {
                self.statusLabel.text = "\(n.beacon.name) · \(String(format: "%.1f", n.accuracy))m"
            }
        }
    }

    func beaconScanner(_ scanner: BeaconScanner, didFailWith error: Error) {
        DispatchQueue.main.async { self.statusLabel.text = "Beacon error: \(error.localizedDescription)" }
    }

    func beaconScannerDidUpdateAuthorization(_ scanner: BeaconScanner, authorized: Bool) {
        DispatchQueue.main.async {
            self.statusLabel.text = authorized ? "Scanning beacons..." : "Location permission denied"
        }
    }
}

// MARK: - CloudAnchorServiceDelegate

extension ARNavigationViewController: CloudAnchorServiceDelegate {
    func cloudAnchorService(_ service: CloudAnchorService, didHostAnchor anchorId: String, for beaconId: UUID) {
        DispatchQueue.main.async {
            self.statusLabel.text = "Anchor hosted: \(anchorId.prefix(8))..."
        }
    }

    func cloudAnchorService(_ service: CloudAnchorService, didResolveAnchor anchor: ARAnchor, anchorId: String) {
        sceneView.session.add(anchor: anchor)
        DispatchQueue.main.async {
            self.statusLabel.text = "Anchor resolved"
        }
    }

    func cloudAnchorService(_ service: CloudAnchorService, didFailWithError error: Error, anchorId: String?) {
        DispatchQueue.main.async {
            self.statusLabel.text = "Anchor error: \(error.localizedDescription)"
        }
    }
}
