import SpriteKit
import UIKit

struct GridNode: Hashable {
    let c: Int
    let r: Int
}

struct FriendInfo {
    let name: String
    let emoji: String
}

struct ShopInfo {
    let name: String
    let emoji: String
    let color: UIColor
}

struct BlockInfo {
    let index: Int
    let bx: Int
    let by: Int
    let center: CGPoint
    let shop: ShopInfo
    let doorNode: GridNode
    let doorPoint: CGPoint
    let isHome: Bool
}

final class Resident {
    let info: FriendInfo
    let blockIndex: Int
    let doorNode: GridNode
    let doorPoint: CGPoint
    let container: SKNode
    let label: SKLabelNode
    let marker: SKNode
    var isHome = true

    init(info: FriendInfo, block: BlockInfo, container: SKNode, label: SKLabelNode, marker: SKNode) {
        self.info = info
        self.blockIndex = block.index
        self.doorNode = block.doorNode
        self.doorPoint = block.doorPoint
        self.container = container
        self.label = label
        self.marker = marker
    }
}

final class StarPickup {
    let node: GridNode
    let point: CGPoint
    let label: SKLabelNode
    var active = true

    init(node: GridNode, point: CGPoint, label: SKLabelNode) {
        self.node = node
        self.point = point
        self.label = label
    }
}

enum TownLayout {
    static let cols: [CGFloat] = [190, 570, 950, 1330, 1710, 2090]
    static let rows: [CGFloat] = [190, 570, 950, 1330]
    static let colCount = 6
    static let rowCount = 4
    static let worldWidth: CGFloat = 2280
    static let worldHeight: CGFloat = 1520
    static let roadWidth: CGFloat = 130
    static let sidewalkWidth: CGFloat = 174
    static let blockSpacing: CGFloat = 380
    static let blockInnerHalf: CGFloat = 103

    static func point(_ node: GridNode) -> CGPoint {
        return CGPoint(x: cols[node.c], y: rows[node.r])
    }

    static func neighbors(of node: GridNode) -> [GridNode] {
        var result: [GridNode] = []
        if node.c > 0 { result.append(GridNode(c: node.c - 1, r: node.r)) }
        if node.c < colCount - 1 { result.append(GridNode(c: node.c + 1, r: node.r)) }
        if node.r > 0 { result.append(GridNode(c: node.c, r: node.r - 1)) }
        if node.r < rowCount - 1 { result.append(GridNode(c: node.c, r: node.r + 1)) }
        return result
    }

    static func bfsPath(from start: GridNode, to target: GridNode) -> [GridNode] {
        if start == target { return [] }
        var cameFrom: [GridNode: GridNode] = [:]
        var visited: Set<GridNode> = [start]
        var queue: [GridNode] = [start]
        var head = 0
        while head < queue.count {
            let current = queue[head]
            head += 1
            for next in neighbors(of: current) where !visited.contains(next) {
                cameFrom[next] = current
                if next == target {
                    var path: [GridNode] = [target]
                    var cursor = current
                    while cursor != start {
                        path.append(cursor)
                        guard let prev = cameFrom[cursor] else { break }
                        cursor = prev
                    }
                    path.reverse()
                    return path
                }
                visited.insert(next)
                queue.append(next)
            }
        }
        return []
    }
}