import UIKit

struct FloorPlan: Codable {
    var floor: Int
    var name: String
    /// Width and height in metres
    var realWorldSize: CGSize
    /// Name of image asset for this floor
    var imageName: String
    var beacons: [Beacon]
    var nodes: [NavigationNode]
    var edges: [(UUID, UUID)]

    init(
        floor: Int,
        name: String,
        realWorldSize: CGSize,
        imageName: String,
        beacons: [Beacon] = [],
        nodes: [NavigationNode] = [],
        edges: [(UUID, UUID)] = []
    ) {
        self.floor = floor
        self.name = name
        self.realWorldSize = realWorldSize
        self.imageName = imageName
        self.beacons = beacons
        self.nodes = nodes
        self.edges = edges
    }
}

extension FloorPlan {
    /// Convert a node's SIMD position (metres) to normalised image coordinates [0,1]
    func normalised(position: SIMD3<Float>) -> CGPoint {
        CGPoint(
            x: CGFloat(position.x) / realWorldSize.width,
            y: CGFloat(position.z) / realWorldSize.height
        )
    }
}

// MARK: - Demo building

extension FloorPlan {
    static func demoGroundFloor() -> FloorPlan {
        let entranceNode = NavigationNode(label: "Main Entrance", position: SIMD3(5, 0, 2), isDestination: true)
        let lobbyNode    = NavigationNode(label: "Lobby",         position: SIMD3(5, 0, 8))
        let hallwayNode  = NavigationNode(label: "Hallway A",     position: SIMD3(10, 0, 8))
        let officeA      = NavigationNode(label: "Office A",      position: SIMD3(15, 0, 8),  isDestination: true)
        let officeB      = NavigationNode(label: "Office B",      position: SIMD3(15, 0, 14), isDestination: true)
        let stairsNode   = NavigationNode(label: "Stairs",        position: SIMD3(10, 0, 14))
        let restroomNode = NavigationNode(label: "Restrooms",     position: SIMD3(3,  0, 14), isDestination: true)

        let beaconA = Beacon(name: "Beacon-Entrance", uuid: UUID(uuidString: "F7826DA6-4FA2-4E98-8024-BC5B71E0893E")!, major: 1, minor: 1, floorPosition: CGPoint(x: 0.25, y: 0.1))
        let beaconB = Beacon(name: "Beacon-Lobby",    uuid: UUID(uuidString: "F7826DA6-4FA2-4E98-8024-BC5B71E0893E")!, major: 1, minor: 2, floorPosition: CGPoint(x: 0.25, y: 0.4))
        let beaconC = Beacon(name: "Beacon-OfficeA",  uuid: UUID(uuidString: "F7826DA6-4FA2-4E98-8024-BC5B71E0893E")!, major: 1, minor: 3, floorPosition: CGPoint(x: 0.75, y: 0.4))

        return FloorPlan(
            floor: 0,
            name: "Ground Floor",
            realWorldSize: CGSize(width: 20, height: 20),
            imageName: "floorplan_ground",
            beacons: [beaconA, beaconB, beaconC],
            nodes: [entranceNode, lobbyNode, hallwayNode, officeA, officeB, stairsNode, restroomNode],
            edges: [
                (entranceNode.id, lobbyNode.id),
                (lobbyNode.id, hallwayNode.id),
                (hallwayNode.id, officeA.id),
                (hallwayNode.id, stairsNode.id),
                (stairsNode.id, officeB.id),
                (stairsNode.id, restroomNode.id)
            ]
        )
    }
}
