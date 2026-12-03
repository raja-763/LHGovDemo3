import Foundation
import Combine

final class NavigationService: ObservableObject {

    @Published private(set) var currentPath: [NavigationNode] = []
    @Published private(set) var nextStep: NavigationNode?
    @Published private(set) var distanceToNext: Float = 0
    @Published private(set) var destination: NavigationNode?
    @Published private(set) var hasArrived: Bool = false

    private let graph: NavigationGraph
    private var userPosition: SIMD3<Float>?
    private let arrivalThreshold: Float = 2.0 // metres

    init(graph: NavigationGraph) {
        self.graph = graph
    }

    // MARK: - Route

    func navigate(to destinationNode: NavigationNode, from startId: UUID) {
        guard let path = graph.shortestPath(from: startId, to: destinationNode.id), path.count > 1 else { return }
        destination = destinationNode
        currentPath = path
        nextStep = path.dropFirst().first
        hasArrived = false
    }

    func cancelNavigation() {
        currentPath = []
        nextStep = nil
        destination = nil
        hasArrived = false
    }

    // MARK: - Position updates

    func updateUserPosition(_ position: SIMD3<Float>) {
        userPosition = position
        guard !currentPath.isEmpty, let next = nextStep else { return }

        let d = simd_length(next.position - position)
        distanceToNext = d

        if d < arrivalThreshold {
            advance()
        }
    }

    // MARK: - Private

    private func advance() {
        guard currentPath.count > 1 else {
            hasArrived = true
            currentPath = []
            nextStep = nil
            return
        }
        currentPath.removeFirst()
        nextStep = currentPath.dropFirst().first ?? currentPath.first
    }

    // MARK: - Bearing

    /// Returns bearing in radians from current step to next, in the XZ plane.
    func bearingToNext(from current: SIMD3<Float>) -> Float? {
        guard let next = nextStep else { return nil }
        let d = next.position - current
        return atan2(d.x, d.z)
    }
}
