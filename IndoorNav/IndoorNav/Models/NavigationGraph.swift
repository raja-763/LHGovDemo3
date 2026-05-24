import Foundation
import CoreGraphics

struct NavigationNode: Codable, Identifiable, Equatable {
    let id: UUID
    var label: String
    /// Position in metres relative to building origin
    var position: SIMD3<Float>
    var floor: Int
    var isWaypoint: Bool
    var isDestination: Bool
    var beaconId: UUID?

    init(
        id: UUID = UUID(),
        label: String,
        position: SIMD3<Float>,
        floor: Int = 0,
        isWaypoint: Bool = true,
        isDestination: Bool = false,
        beaconId: UUID? = nil
    ) {
        self.id = id
        self.label = label
        self.position = position
        self.floor = floor
        self.isWaypoint = isWaypoint
        self.isDestination = isDestination
        self.beaconId = beaconId
    }
}

struct NavigationEdge: Codable, Equatable {
    let fromId: UUID
    let toId: UUID
    var weight: Float // metres

    init(from: NavigationNode, to: NavigationNode) {
        self.fromId = from.id
        self.toId = to.id
        let d = to.position - from.position
        self.weight = simd_length(d)
    }
}

final class NavigationGraph {
    private(set) var nodes: [UUID: NavigationNode] = [:]
    private(set) var adjacency: [UUID: [(UUID, Float)]] = [:]

    func add(node: NavigationNode) {
        nodes[node.id] = node
        if adjacency[node.id] == nil { adjacency[node.id] = [] }
    }

    func connect(from: UUID, to: UUID, bidirectional: Bool = true) {
        guard let a = nodes[from], let b = nodes[to] else { return }
        let d = simd_length(b.position - a.position)
        adjacency[from, default: []].append((to, d))
        if bidirectional {
            adjacency[to, default: []].append((from, d))
        }
    }

    // MARK: Dijkstra

    func shortestPath(from startId: UUID, to goalId: UUID) -> [NavigationNode]? {
        var dist: [UUID: Float] = [startId: 0]
        var prev: [UUID: UUID] = [:]
        var unvisited = Set(nodes.keys)

        while !unvisited.isEmpty {
            guard let current = unvisited.min(by: { dist[$0, default: .infinity] < dist[$1, default: .infinity] }),
                  dist[current, default: .infinity] < .infinity else { break }

            if current == goalId { break }
            unvisited.remove(current)

            for (neighbour, weight) in adjacency[current, default: []] {
                guard unvisited.contains(neighbour) else { continue }
                let alt = dist[current, default: .infinity] + weight
                if alt < dist[neighbour, default: .infinity] {
                    dist[neighbour] = alt
                    prev[neighbour] = current
                }
            }
        }

        guard dist[goalId] != nil else { return nil }
        var path: [NavigationNode] = []
        var current = goalId
        while let node = nodes[current] {
            path.insert(node, at: 0)
            guard let p = prev[current] else { break }
            current = p
        }
        return path
    }
}

// MARK: - SIMD3<Float> Codable

extension SIMD3: Codable where Scalar == Float {
    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        let x = try container.decode(Float.self)
        let y = try container.decode(Float.self)
        let z = try container.decode(Float.self)
        self.init(x, y, z)
    }
    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
        try container.encode(z)
    }
}
