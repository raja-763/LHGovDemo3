import UIKit

final class MainTabBarController: UITabBarController {

    // Shared services injected into child view controllers
    let beaconScanner  = BeaconScanner()
    let posEngine      = PositioningEngine()
    let floorPlan      = FloorPlan.demoGroundFloor()
    lazy var navGraph  = buildNavGraph()
    lazy var navService = NavigationService(graph: navGraph)
    let cloudAnchors   = CloudAnchorService()

    override func viewDidLoad() {
        super.viewDidLoad()

        tabBar.tintColor = .systemBlue
        tabBar.backgroundColor = .systemBackground

        let mapVC = FloorMapViewController()
        mapVC.configure(
            floorPlan: floorPlan,
            positioningEngine: posEngine,
            navigationService: navService
        )

        let arVC = ARNavigationViewController()
        arVC.configure(
            floorPlan: floorPlan,
            beaconScanner: beaconScanner,
            posEngine: posEngine,
            navigationService: navService,
            cloudAnchorService: cloudAnchors
        )

        let beaconVC = BeaconListViewController()
        beaconVC.configure(beaconScanner: beaconScanner, floorPlan: floorPlan)

        viewControllers = [
            nav(mapVC,    title: "Map",     image: "map"),
            nav(arVC,     title: "AR Nav",  image: "arkit"),
            nav(beaconVC, title: "Beacons", image: "antenna.radiowaves.left.and.right")
        ]

        beaconScanner.requestAuthorization()
        beaconScanner.start(beacons: floorPlan.beacons)
    }

    // MARK: - Private

    private func nav(_ vc: UIViewController, title: String, image: String) -> UINavigationController {
        vc.title = title
        vc.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: image), tag: 0)
        return UINavigationController(rootViewController: vc)
    }

    private func buildNavGraph() -> NavigationGraph {
        let g = NavigationGraph()
        floorPlan.nodes.forEach { g.add(node: $0) }
        floorPlan.edges.forEach { g.connect(from: $0.0, to: $0.1) }
        return g
    }
}
