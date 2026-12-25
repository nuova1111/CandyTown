import SpriteKit
import UIKit

final class GameScene: SKScene {

    // MARK: - Constants
    private let zoom: CGFloat = 0.75

    // MARK: - Core nodes
    private let cameraNode = SKCameraNode()
    private let hud = SKNode()
    private let carNode = SKNode()
    private let carBody = SKShapeNode()
    private let driverLabel = SKLabelNode(text: "👧")
    private let passengerLabel = SKLabelNode(text: "")
    private let targetPin = SKNode()

    // MARK: - HUD nodes
    private var bannerShape = SKShapeNode()
    private var bannerLabel = SKLabelNode()
    private var starShape = SKShapeNode()
    private var starLabel = SKLabelNode()
    private var hornButton = SKNode()
    private var guideButton = SKNode()
    private var paintButton = SKNode()
    private var hornCenter = CGPoint.zero
    private var guideCenter = CGPoint.zero
    private var paintCenter = CGPoint.zero

    // MARK: - World data
    private var blocks: [BlockInfo] = []
    private var blockMarkers: [SKNode] = []
    private var residents: [Resident] = []
    private var pickups: [StarPickup] = []

    // MARK: - Car state
    private var carPos = CGPoint.zero
    private var carAngle: CGFloat = 0
    private var carNodeGrid = GridNode(c: 1, r: 1)
    private var segTarget: GridNode?
    private var nodeQueue: [GridNode] = []
    private let carSpeed: CGFloat = 320
    private var carColorIndex = 0

    // MARK: - Mission state
    private enum MissionPhase {
        case idle, pickup, carrying, celebrating
    }
    private var phase: MissionPhase = .idle
    private var activeResidentIndex: Int?
    private var activeShopIndex: Int?
    private var lastFriendIndex = -1
    private var lastShopIndex = -1
    private var starCount = 0
    private var didHintGuide = false

    // MARK: - Lifecycle
    private var didSetup = false
    private var lastUpdateTime: TimeInterval = 0

    override func didMove(to view: SKView) {
        guard !didSetup else { return }
        didSetup = true
        backgroundColor = Theme.grass
        setupCamera()
        blocks = makeBlocks()
        buildWorld()
        setupCar()
        setupHUD()
        layoutHUD()
        setBanner("点一点路，小车就出发啦 🚗")
        updateStarLabel(pop: false)
        cameraNode.position = clampedCamera(for: carPos)
        syncHUDToCamera()
        Narrator.shared.say("点一点路，小车就出发啦！")
        run(SKAction.sequence([
            SKAction.wait(forDuration: 2.6),
            SKAction.run { [weak self] in
                self?.startMission()
            }
        ]), withKey: "intro")
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard didSetup else { return }
        layoutHUD()
        cameraNode.position = clampedCamera(for: cameraNode.position)
        syncHUDToCamera()
    }

    // MARK: - Setup: camera
    private func setupCamera() {
        cameraNode.setScale(zoom)
        addChild(cameraNode)
        camera = cameraNode
    }

    // MARK: - Setup: world data
    private func makeBlocks() -> [BlockInfo] {
        let specs: [(name: String, emoji: String, color: UIColor, isHome: Bool)] = [
            ("家", "🏠", UIColor(red: 1.0, green: 0.88, blue: 0.77, alpha: 1.0), true),
            ("蛋糕店", "🎂", UIColor(red: 1.0, green: 0.82, blue: 0.87, alpha: 1.0), false),
            ("冰淇淋店", "🍦", UIColor(red: 0.80, green: 0.93, blue: 0.96, alpha: 1.0), false),
            ("玩具店", "🧸", UIColor(red: 0.89, green: 0.84, blue: 1.0, alpha: 1.0), false),
            ("花店", "🌷", UIColor(red: 1.0, green: 0.84, blue: 0.91, alpha: 1.0), false),
            ("糖果屋", "🍭", UIColor(red: 1.0, green: 0.88, blue: 0.76, alpha: 1.0), false),
            ("图书馆", "📚", UIColor(red: 0.81, green: 0.88, blue: 1.0, alpha: 1.0), false),
            ("画画屋", "🎨", UIColor(red: 1.0, green: 0.95, blue: 0.69, alpha: 1.0), false),
            ("宠物店", "🐾", UIColor(red: 0.81, green: 0.96, blue: 0.91, alpha: 1.0), false),
            ("面包店", "🥐", UIColor(red: 1.0, green: 0.91, blue: 0.80, alpha: 1.0), false),
            ("水果店", "🍓", UIColor(red: 0.89, green: 0.94, blue: 0.80, alpha: 1.0), false),
            ("音乐屋", "🎵", UIColor(red: 0.87, green: 0.80, blue: 1.0, alpha: 1.0), false),
            ("奶茶店", "🧋", UIColor(red: 0.95, green: 0.88, blue: 0.78, alpha: 1.0), false),
            ("游乐场", "🎠", UIColor(red: 1.0, green: 0.83, blue: 0.88, alpha: 1.0), false),
            ("甜甜圈店", "🍩", UIColor(red: 1.0, green: 0.89, blue: 0.93, alpha: 1.0), false)
        ]
        let corners: [(dc: Int, dr: Int, ox: CGFloat, oy: CGFloat)] = [
            (0, 0, 70, 70),
            (1, 1, -70, -70),
            (0, 1, 70, -70),
            (1, 0, -70, 70)
        ]
        var result: [BlockInfo] = []
        for by in 0..<3 {
            for bx in 0..<5 {
                let index = by * 5 + bx
                guard index < specs.count else { continue }
                let spec = specs[index]
                let center = CGPoint(x: 380 + CGFloat(bx) * 380, y: 380 + CGFloat(by) * 380)
                let corner = corners[(bx + by * 2) % 4]
                let node = GridNode(c: bx + corner.dc, r: by + corner.dr)
                let nodePoint = TownLayout.point(node)
                let doorPoint = CGPoint(x: nodePoint.x + corner.ox, y: nodePoint.y + corner.oy)
                let shop = ShopInfo(name: spec.name, emoji: spec.emoji, color: spec.color)
                result.append(BlockInfo(index: index, bx: bx, by: by, center: center, shop: shop, doorNode: node, doorPoint: doorPoint, isHome: spec.isHome))
            }
        }
        return result
    }

    // MARK: - Setup: world visuals
    private func makeRect(size: CGSize, corner: CGFloat, fill: UIColor, stroke: UIColor = .clear, lineWidth: CGFloat = 0) -> SKShapeNode {
        let node = SKShapeNode(rectOf: size, cornerRadius: corner)
        node.fillColor = fill
        node.strokeColor = stroke
        node.lineWidth = lineWidth
        return node
    }

    private func buildWorld() {
        buildGround()
        buildRoads()
        buildRoadDashes()
        for block in blocks {
            addBuilding(for: block)
            addDecor(for: block)
        }
        for block in blocks {
            let marker = makeMarker(ringColor: Theme.deepPink)
            marker.position = block.doorPoint
            marker.zPosition = 21
            marker.isHidden = true
            addChild(marker)
            blockMarkers.append(marker)
        }
        setupResidents()
        setupStarPickups()
        setupTargetPin()
    }

    private func buildGround() {
        let ground = SKShapeNode(rectOf: CGSize(width: TownLayout.worldWidth, height: TownLayout.worldHeight))
        ground.fillColor = Theme.grass
        ground.strokeColor = .clear
        ground.position = CGPoint(x: TownLayout.worldWidth / 2, y: TownLayout.worldHeight / 2)
        ground.zPosition = -20
        addChild(ground)

        var gy: CGFloat = 130
        while gy < TownLayout.worldHeight {
            var gx: CGFloat = 130
            while gx < TownLayout.worldWidth {
                let patch = SKShapeNode(circleOfRadius: 125)
                patch.fillColor = Theme.grassDark.withAlphaComponent(0.5)
                patch.strokeColor = .clear
                patch.position = CGPoint(x: gx, y: gy)
                patch.zPosition = -19
                addChild(patch)
                gx += 320
            }
            gy += 300
        }
    }

    private func buildRoads() {
        for y in TownLayout.rows {
            let sidewalk = makeRect(size: CGSize(width: TownLayout.worldWidth, height: TownLayout.sidewalkWidth), corner: 0, fill: Theme.sidewalk)
            sidewalk.position = CGPoint(x: TownLayout.worldWidth / 2, y: y)
            sidewalk.zPosition = 0
            addChild(sidewalk)
        }
        for x in TownLayout.cols {
            let sidewalk = makeRect(size: CGSize(width: TownLayout.sidewalkWidth, height: TownLayout.worldHeight), corner: 0, fill: Theme.sidewalk)
            sidewalk.position = CGPoint(x: x, y: TownLayout.worldHeight / 2)
            sidewalk.zPosition = 0
            addChild(sidewalk)
        }
        for y in TownLayout.rows {
            let road = makeRect(size: CGSize(width: TownLayout.worldWidth, height: TownLayout.roadWidth), corner: 0, fill: Theme.road)
            road.position = CGPoint(x: TownLayout.worldWidth / 2, y: y)
            road.zPosition = 1
            addChild(road)
        }
        for x in TownLayout.cols {
            let road = makeRect(size: CGSize(width: TownLayout.roadWidth, height: TownLayout.worldHeight), corner: 0, fill: Theme.road)
            road.position = CGPoint(x: x, y: TownLayout.worldHeight / 2)
            road.zPosition = 1
            addChild(road)
        }
    }

    private func buildRoadDashes() {
        let dashColor = UIColor.white.withAlphaComponent(0.85)
        for y in TownLayout.rows {
            let points: [CGFloat] = [0] + TownLayout.cols + [TownLayout.worldWidth]
            for i in 0..<(points.count - 1) {
                let start = points[i] + (i == 0 ? 0 : 82)
                let end = points[i + 1] - (i == points.count - 2 ? 0 : 82)
                guard end - start > 34 else { continue }
                var x = start + 14
                while x + 26 <= end {
                    let dash = makeRect(size: CGSize(width: 26, height: 8), corner: 4, fill: dashColor)
                    dash.position = CGPoint(x: x + 13, y: y)
                    dash.zPosition = 2
                    addChild(dash)
                    x += 56
                }
            }
        }
        for x in TownLayout.cols {
            let points: [CGFloat] = [0] + TownLayout.rows + [TownLayout.worldHeight]
            for i in 0..<(points.count - 1) {
                let start = points[i] + (i == 0 ? 0 : 82)
                let end = points[i + 1] - (i == points.count - 2 ? 0 : 82)
                guard end - start > 34 else { continue }
                var y = start + 14
                while y + 26 <= end {
                    let dash = makeRect(size: CGSize(width: 8, height: 26), corner: 4, fill: dashColor)
                    dash.position = CGPoint(x: x, y: y + 13)
                    dash.zPosition = 2
                    addChild(dash)
                    y += 56
                }
            }
        }
    }

    private func addBuilding(for block: BlockInfo) {
        let center = block.center
        let color = block.shop.color

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 160, height: 42))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.12)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: center.x, y: center.y - 62)
        shadow.zPosition = 5
        addChild(shadow)

        let node = SKNode()
        node.position = center
        node.zPosition = 6
        addChild(node)

        let body = makeRect(size: CGSize(width: 148, height: 122), corner: 22, fill: color, stroke: .white, lineWidth: 6)
        node.addChild(body)

        let sides: [CGFloat] = [-1, 1]
        for side in sides {
            let window = makeRect(size: CGSize(width: 27, height: 27), corner: 8, fill: UIColor(red: 0.78, green: 0.91, blue: 1.0, alpha: 1.0), stroke: .white, lineWidth: 3.5)
            window.position = CGPoint(x: side * 41, y: 10)
            node.addChild(window)
        }

        let door = makeRect(size: CGSize(width: 34, height: 48), corner: 10, fill: Theme.cream, stroke: color.darker(by: 0.08), lineWidth: 3)
        door.position = CGPoint(x: 0, y: -35)
        node.addChild(door)

        let knob = SKShapeNode(circleOfRadius: 3.2)
        knob.fillColor = color.darker(by: 0.15)
        knob.strokeColor = .clear
        knob.position = CGPoint(x: 9, y: -35)
        node.addChild(knob)

        let roof = makeRect(size: CGSize(width: 148, height: 30), corner: 15, fill: color.darker(by: 0.09))
        roof.position = CGPoint(x: 0, y: 46)
        node.addChild(roof)

        for i in 0..<4 {
            let stripe = makeRect(size: CGSize(width: 15, height: 22), corner: 5, fill: UIColor.white.withAlphaComponent(0.45))
            stripe.position = CGPoint(x: -51 + CGFloat(i) * 34, y: 46)
            node.addChild(stripe)
        }

        let sign = SKShapeNode(circleOfRadius: 30)
        sign.fillColor = Theme.cream
        sign.strokeColor = color.darker(by: 0.12)
        sign.lineWidth = 4
        sign.position = CGPoint(x: 0, y: 54)
        node.addChild(sign)

        let emojiLabel = SKLabelNode(text: block.shop.emoji)
        emojiLabel.fontSize = 37
        emojiLabel.verticalAlignmentMode = .center
        emojiLabel.horizontalAlignmentMode = .center
        emojiLabel.position = CGPoint(x: 0, y: 55)
        node.addChild(emojiLabel)

        let plateWidth = max(64, CGFloat(block.shop.name.count) * 17 + 22)
        let plate = makeRect(size: CGSize(width: plateWidth, height: 26), corner: 13, fill: UIColor.white.withAlphaComponent(0.92), stroke: color.darker(by: 0.05), lineWidth: 2)
        plate.position = CGPoint(x: 0, y: -86)
        node.addChild(plate)

        let nameLabel = SKLabelNode(fontNamed: Theme.fontName)
        nameLabel.text = block.shop.name
        nameLabel.fontSize = 15
        nameLabel.fontColor = Theme.ink
        nameLabel.verticalAlignmentMode = .center
        nameLabel.horizontalAlignmentMode = .center
        nameLabel.position = CGPoint(x: 0, y: -87)
        node.addChild(nameLabel)

        let mat = makeRect(size: CGSize(width: 68, height: 46), corner: 12, fill: UIColor.white.withAlphaComponent(0.85), stroke: color.darker(by: 0.05), lineWidth: 3)
        mat.position = block.doorPoint
        mat.zPosition = 4
        addChild(mat)
    }

    private func addDecor(for block: BlockInfo) {
        let center = block.center
        let doorDx: CGFloat = block.doorPoint.x >= center.x ? 1 : -1
        let doorDy: CGFloat = block.doorPoint.y >= center.y ? 1 : -1
        let corners: [(CGFloat, CGFloat)] = [(-1, -1), (1, -1), (-1, 1), (1, 1)]
        for (i, corner) in corners.enumerated() {
            if corner.0 == doorDx && corner.1 == doorDy { continue }
            let p = CGPoint(x: center.x + corner.0 * 100, y: center.y + corner.1 * 100)
            if (i + block.bx + block.by) % 2 == 0 {
                addBush(at: p)
            } else {
                addFlowers(at: p)
            }
        }
    }

    private func addBush(at point: CGPoint) {
        let bush = SKShapeNode(circleOfRadius: 20)
        bush.fillColor = Theme.grassDeep.withAlphaComponent(0.95)
        bush.strokeColor = Theme.grassDeep.darker(by: 0.08)
        bush.lineWidth = 3
        bush.position = point
        bush.zPosition = 3
        addChild(bush)
        let shine = SKShapeNode(circleOfRadius: 6)
        shine.fillColor = UIColor.white.withAlphaComponent(0.28)
        shine.strokeColor = .clear
        shine.position = CGPoint(x: -5, y: 6)
        bush.addChild(shine)
    }

    private func addFlowers(at point: CGPoint) {
        let colors: [UIColor] = [Theme.pink, Theme.yellow, UIColor.white, Theme.lavender]
        let baseIndex = abs(Int(point.x / 38)) % colors.count
        for i in 0..<3 {
            let angle = Double(i) * 2.1
            let dx = CGFloat(cos(angle)) * 15
            let dy = CGFloat(sin(angle)) * 15
            let holder = SKNode()
            holder.position = point
            holder.zPosition = 3
            addChild(holder)
            let flower = SKShapeNode(circleOfRadius: 7)
            flower.fillColor = colors[(baseIndex + i) % colors.count]
            flower.strokeColor = .white
            flower.lineWidth = 2
            flower.position = CGPoint(x: dx, y: dy)
            holder.addChild(flower)
            let dot = SKShapeNode(circleOfRadius: 2.6)
            dot.fillColor = Theme.yellow
            dot.strokeColor = .clear
            flower.addChild(dot)
        }
    }

    private func makeMarker(ringColor: UIColor) -> SKNode {
        let root = SKNode()

        let ring = SKShapeNode(circleOfRadius: 48)
        ring.fillColor = .clear
        ring.strokeColor = ringColor
        ring.lineWidth = 6
        ring.glowWidth = 2
        root.addChild(ring)
        let ringAction = SKAction.repeatForever(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.18, duration: 0.55),
                SKAction.fadeOpacity(to: 0.5, duration: 0.55)
            ]),
            SKAction.group([
                SKAction.scale(to: 1.0, duration: 0.55),
                SKAction.fadeOpacity(to: 1.0, duration: 0.55)
            ])
        ]))
        ring.run(ringAction)

        let arrow = SKShapeNode()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: -19, y: 27))
        path.addLine(to: CGPoint(x: 19, y: 27))
        path.closeSubpath()
        arrow.path = path
        arrow.fillColor = Theme.yellow
        arrow.strokeColor = .white
        arrow.lineWidth = 3
        arrow.position = CGPoint(x: 0, y: 62)
        root.addChild(arrow)
        let bounce = SKAction.repeatForever(SKAction.sequence([
            SKAction.moveBy(x: 0, y: -10, duration: 0.4),
            SKAction.moveBy(x: 0, y: 10, duration: 0.4)
        ]))
        arrow.run(bounce)
        return root
    }

    private func setupResidents() {
        let specs: [(blockIndex: Int, info: FriendInfo)] = [
            (4, FriendInfo(name: "小兔", emoji: "🐰")),
            (9, FriendInfo(name: "小猫", emoji: "🐱")),
            (6, FriendInfo(name: "小狐狸", emoji: "🦊")),
            (14, FriendInfo(name: "小熊猫", emoji: "🐼")),
            (2, FriendInfo(name: "小考拉", emoji: "🐨")),
            (3, FriendInfo(name: "独角兽", emoji: "🦄")),
            (10, FriendInfo(name: "小羊", emoji: "🐑")),
            (12, FriendInfo(name: "小鸭", emoji: "🦆"))
        ]
        for spec in specs {
            guard spec.blockIndex < blocks.count else { continue }
            let block = blocks[spec.blockIndex]

            let container = SKNode()
            container.position = block.doorPoint
            container.zPosition = 20
            let bg = SKShapeNode(circleOfRadius: 26)
            bg.fillColor = UIColor.white.withAlphaComponent(0.95)
            bg.strokeColor = block.shop.color.darker(by: 0.10)
            bg.lineWidth = 4
            container.addChild(bg)
            let label = SKLabelNode(text: spec.info.emoji)
            label.fontSize = 32
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: 1)
            container.addChild(label)
            addChild(container)

            let marker = makeMarker(ringColor: Theme.pink)
            marker.position = block.doorPoint
            marker.zPosition = 21
            marker.isHidden = true
            addChild(marker)

            residents.append(Resident(info: spec.info, block: block, container: container, label: label, marker: marker))
        }
    }

    private func starPulseAction() -> SKAction {
        return SKAction.repeatForever(SKAction.sequence([
            SKAction.scale(to: 1.18, duration: 0.6),
            SKAction.scale(to: 1.0, duration: 0.6)
        ]))
    }

    private func setupStarPickups() {
        let spots: [GridNode] = [
            GridNode(c: 0, r: 0), GridNode(c: 2, r: 1), GridNode(c: 4, r: 1), GridNode(c: 5, r: 0),
            GridNode(c: 1, r: 2), GridNode(c: 3, r: 2), GridNode(c: 0, r: 3), GridNode(c: 2, r: 3),
            GridNode(c: 4, r: 3), GridNode(c: 5, r: 2)
        ]
        for gridNode in spots {
            let p = TownLayout.point(gridNode)
            let label = SKLabelNode(text: "⭐")
            label.fontSize = 34
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.position = p
            label.zPosition = 16
            addChild(label)
            label.run(starPulseAction())
            pickups.append(StarPickup(node: gridNode, point: p, label: label))
        }
    }

    private func setupTargetPin() {
        let ring = SKShapeNode(circleOfRadius: 22)
        ring.fillColor = UIColor.white.withAlphaComponent(0.30)
        ring.strokeColor = Theme.yellow
        ring.lineWidth = 5
        targetPin.addChild(ring)
        targetPin.zPosition = 15
        targetPin.isHidden = true
        addChild(targetPin)
    }

    // MARK: - Setup: car
    private func setupCar() {
        carPos = TownLayout.point(carNodeGrid)
        carAngle = 0
        carNode.position = carPos
        carNode.zPosition = 30
        carNode.setScale(1.1)
        addChild(carNode)

        let shadow = SKShapeNode(ellipseOf: CGSize(width: 104, height: 62))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.15)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -4)
        carNode.addChild(shadow)

        let axleX: [CGFloat] = [-30, 30]
        let axleY: [CGFloat] = [-32, 32]
        for wx in axleX {
            for wy in axleY {
                let wheel = makeRect(size: CGSize(width: 26, height: 15), corner: 6, fill: UIColor(red: 0.25, green: 0.25, blue: 0.31, alpha: 1.0))
                wheel.position = CGPoint(x: wx, y: wy)
                carNode.addChild(wheel)
            }
        }

        carBody.path = CGPath(roundedRect: CGRect(x: -49, y: -30, width: 98, height: 60), cornerWidth: 26, cornerHeight: 26, transform: nil)
        carBody.fillColor = Theme.carColors[0]
        carBody.strokeColor = .white
        carBody.lineWidth = 5
        carNode.addChild(carBody)

        let seatArea = makeRect(size: CGSize(width: 50, height: 36), corner: 12, fill: UIColor.white.withAlphaComponent(0.35))
        seatArea.position = CGPoint(x: -6, y: 1)
        carNode.addChild(seatArea)

        let windshield = makeRect(size: CGSize(width: 12, height: 44), corner: 6, fill: UIColor(red: 0.75, green: 0.91, blue: 1.0, alpha: 1.0), stroke: .white, lineWidth: 3)
        windshield.position = CGPoint(x: 25, y: 1)
        carNode.addChild(windshield)

        let sides: [CGFloat] = [-1, 1]
        for side in sides {
            let headlight = SKShapeNode(circleOfRadius: 5.5)
            headlight.fillColor = Theme.yellow
            headlight.strokeColor = .white
            headlight.lineWidth = 2
            headlight.position = CGPoint(x: 43, y: side * 15)
            carNode.addChild(headlight)

            let taillight = makeRect(size: CGSize(width: 6, height: 10), corner: 3, fill: UIColor(red: 1.0, green: 0.48, blue: 0.48, alpha: 1.0))
            taillight.position = CGPoint(x: -45, y: side * 15)
            carNode.addChild(taillight)
        }

        driverLabel.fontSize = 26
        driverLabel.verticalAlignmentMode = .center
        driverLabel.horizontalAlignmentMode = .center
        driverLabel.position = CGPoint(x: 5, y: 4)
        driverLabel.zPosition = 8
        carNode.addChild(driverLabel)

        passengerLabel.fontSize = 23
        passengerLabel.verticalAlignmentMode = .center
        passengerLabel.horizontalAlignmentMode = .center
        passengerLabel.position = CGPoint(x: -24, y: 4)
        passengerLabel.zPosition = 9
        passengerLabel.isHidden = true
        carNode.addChild(passengerLabel)
    }

    // MARK: - Setup: HUD
    private func setupHUD() {
        for child in hud.children {
            child.removeFromParent()
        }
        hud.zPosition = 1000
        hud.setScale(1.0 / zoom)
        addChild(hud)

        starShape = SKShapeNode(rectOf: CGSize(width: 132, height: 48), cornerRadius: 24)
        starShape.fillColor = UIColor.white.withAlphaComponent(0.95)
        starShape.strokeColor = Theme.yellow
        starShape.lineWidth = 4
        hud.addChild(starShape)

        starLabel.fontName = Theme.fontName
        starLabel.text = "⭐ 0"
        starLabel.fontSize = 22
        starLabel.fontColor = Theme.ink
        starLabel.verticalAlignmentMode = .center
        starLabel.horizontalAlignmentMode = .center
        starLabel.position = CGPoint(x: 0, y: -1)
        starShape.addChild(starLabel)

        bannerShape = SKShapeNode()
        bannerShape.fillColor = UIColor.white.withAlphaComponent(0.95)
        bannerShape.strokeColor = Theme.pink
        bannerShape.lineWidth = 4.5
        hud.addChild(bannerShape)

        bannerLabel.fontName = Theme.fontName
        bannerLabel.fontSize = 21
        bannerLabel.fontColor = Theme.ink
        bannerLabel.verticalAlignmentMode = .center
        bannerLabel.horizontalAlignmentMode = .center
        bannerLabel.position = CGPoint(x: 0, y: -1)
        bannerShape.addChild(bannerLabel)

        hornButton = makeRoundButton(emoji: "📣", color: Theme.yellow, caption: "喇叭")
        hud.addChild(hornButton)

        guideButton = makeRoundButton(emoji: "🌟", color: Theme.mint, caption: "带我去")
        hud.addChild(guideButton)

        paintButton = makeRoundButton(emoji: "🎨", color: Theme.lavender, caption: "换颜色")
        hud.addChild(paintButton)
    }

    private func makeRoundButton(emoji: String, color: UIColor, caption: String) -> SKNode {
        let root = SKNode()

        let shadow = SKShapeNode(circleOfRadius: 42)
        shadow.fillColor = UIColor.black.withAlphaComponent(0.13)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -5)
        root.addChild(shadow)

        let circle = SKShapeNode(circleOfRadius: 42)
        circle.fillColor = color
        circle.strokeColor = .white
        circle.lineWidth = 5
        root.addChild(circle)

        let icon = SKLabelNode(text: emoji)
        icon.fontSize = 40
        icon.verticalAlignmentMode = .center
        icon.horizontalAlignmentMode = .center
        icon.position = CGPoint(x: 0, y: 2)
        root.addChild(icon)

        let pillWidth = CGFloat(caption.count) * 15 + 24
        let pill = SKShapeNode(rectOf: CGSize(width: pillWidth, height: 24), cornerRadius: 12)
        pill.fillColor = UIColor.white.withAlphaComponent(0.95)
        pill.strokeColor = color.darker(by: 0.10)
        pill.lineWidth = 2.5
        pill.position = CGPoint(x: 0, y: -62)
        root.addChild(pill)

        let captionLabel = SKLabelNode(fontNamed: Theme.fontName)
        captionLabel.text = caption
        captionLabel.fontSize = 14
        captionLabel.fontColor = Theme.ink
        captionLabel.verticalAlignmentMode = .center
        captionLabel.horizontalAlignmentMode = .center
        captionLabel.position = CGPoint(x: 0, y: -62)
        root.addChild(captionLabel)
        return root
    }

    private func layoutHUD() {
        guard size.width > 10, size.height > 10 else { return }
        let w = size.width
        let h = size.height
        hornCenter = CGPoint(x: 96, y: 102)
        guideCenter = CGPoint(x: w / 2, y: 102)
        paintCenter = CGPoint(x: w - 96, y: 102)
        hornButton.position = hornCenter
        guideButton.position = guideCenter
        paintButton.position = paintCenter
        starShape.position = CGPoint(x: 92, y: h - 48)
        bannerShape.position = CGPoint(x: w / 2, y: h - 48)
    }

    private func syncHUDToCamera() {
        guard size.width > 10, size.height > 10 else { return }
        let visibleW = size.width / zoom
        let visibleH = size.height / zoom
        hud.position = CGPoint(x: cameraNode.position.x - visibleW / 2, y: cameraNode.position.y - visibleH / 2)
    }

    private func setBanner(_ text: String) {
        bannerLabel.text = text
        let width = max(bannerLabel.frame.width + 66, 190)
        let height: CGFloat = 52
        let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        bannerShape.path = CGPath(roundedRect: rect, cornerWidth: height / 2, cornerHeight: height / 2, transform: nil)
        bannerShape.removeAction(forKey: "bannerPop")
        bannerShape.setScale(0.9)
        bannerShape.run(SKAction.scale(to: 1.0, duration: 0.18), withKey: "bannerPop")
    }

    private func updateStarLabel(pop: Bool) {
        starLabel.text = "⭐ \(starCount)"
        if pop {
            starShape.removeAction(forKey: "starPop")
            starShape.setScale(1.18)
            starShape.run(SKAction.scale(to: 1.0, duration: 0.25), withKey: "starPop")
        }
    }

    // MARK: - Touch input
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard didSetup, let touch = touches.first, let view = self.view else { return }
        let viewPoint = touch.location(in: view)
        let hudPoint = CGPoint(x: viewPoint.x, y: view.bounds.height - viewPoint.y)
        if distance(hudPoint, hornCenter) < 82 {
            pressHorn()
            return
        }
        if distance(hudPoint, guideCenter) < 82 {
            pressGuide()
            return
        }
        if distance(hudPoint, paintCenter) < 82 {
            pressPaint()
            return
        }
        let scenePoint = touch.location(in: self)
        guard scenePoint.x >= 0, scenePoint.x <= TownLayout.worldWidth, scenePoint.y >= 0, scenePoint.y <= TownLayout.worldHeight else { return }
        drive(to: scenePoint)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = a.x - b.x
        let dy = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }

    // MARK: - Driving
    private func nodeForTap(_ point: CGPoint) -> GridNode {
        for block in blocks {
            if abs(point.x - block.center.x) < 118 && abs(point.y - block.center.y) < 118 {
                return block.doorNode
            }
        }
        var best = GridNode(c: 0, r: 0)
        var bestDist = CGFloat.greatestFiniteMagnitude
        for c in 0..<TownLayout.colCount {
            for r in 0..<TownLayout.rowCount {
                let gridNode = GridNode(c: c, r: r)
                let d = distance(TownLayout.point(gridNode), point)
                if d < bestDist {
                    bestDist = d
                    best = gridNode
                }
            }
        }
        return best
    }

    private func drive(to point: CGPoint) {
        driveToNode(nodeForTap(point))
    }

    private func driveToNode(_ target: GridNode) {
        if segTarget == nil && target == carNodeGrid { return }
        showTargetPin(at: target)
        if segTarget == nil {
            let path = TownLayout.bfsPath(from: carNodeGrid, to: target)
            guard let first = path.first else { return }
            segTarget = first
            nodeQueue = Array(path.dropFirst())
        } else if let currentEnd = segTarget {
            if target == currentEnd {
                nodeQueue.removeAll()
            } else if let idx = nodeQueue.firstIndex(of: target) {
                nodeQueue = Array(nodeQueue.prefix(idx + 1))
            } else {
                nodeQueue = TownLayout.bfsPath(from: currentEnd, to: target)
            }
        }
    }

    private func showTargetPin(at gridNode: GridNode) {
        targetPin.removeAllActions()
        targetPin.position = TownLayout.point(gridNode)
        targetPin.isHidden = false
        targetPin.setScale(0.6)
        targetPin.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.15, duration: 0.5),
                SKAction.fadeOpacity(to: 0.55, duration: 0.5)
            ]),
            SKAction.group([
                SKAction.scale(to: 0.95, duration: 0.5),
                SKAction.fadeOpacity(to: 1.0, duration: 0.5)
            ])
        ])))
    }

    private func hideTargetPin() {
        targetPin.removeAllActions()
        targetPin.isHidden = true
    }

    private func rotateTowards(_ current: CGFloat, _ target: CGFloat, maxDelta: CGFloat) -> CGFloat {
        var diff = target - current
        let twoPi = CGFloat.pi * 2.0
        while diff > CGFloat.pi { diff -= twoPi }
        while diff < -CGFloat.pi { diff += twoPi }
        let change = max(-maxDelta, min(maxDelta, diff))
        return current + change
    }

    // MARK: - HUD buttons
    private func pressHorn() {
        SoundBox.shared.playHonk()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        hornButton.removeAction(forKey: "press")
        hornButton.setScale(0.88)
        hornButton.run(SKAction.scale(to: 1.0, duration: 0.2), withKey: "press")
        showBubble("叭叭～")
    }

    private func pressGuide() {
        guideButton.removeAction(forKey: "press")
        guideButton.setScale(0.88)
        guideButton.run(SKAction.scale(to: 1.0, duration: 0.2), withKey: "press")
        switch phase {
        case .pickup:
            guard let ri = activeResidentIndex, ri < residents.count else { return }
            driveToNode(residents[ri].doorNode)
        case .carrying:
            guard let si = activeShopIndex, si < blocks.count else { return }
            driveToNode(blocks[si].doorNode)
        default:
            break
        }
    }

    private func pressPaint() {
        carColorIndex = (carColorIndex + 1) % Theme.carColors.count
        carBody.fillColor = Theme.carColors[carColorIndex]
        SoundBox.shared.playPop()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        paintButton.removeAction(forKey: "press")
        paintButton.setScale(0.88)
        paintButton.run(SKAction.scale(to: 1.0, duration: 0.2), withKey: "press")
        sparkleBurst(at: carPos, color: Theme.carColors[carColorIndex])
        carNode.removeAction(forKey: "bounce")
        carNode.setScale(1.2)
        carNode.run(SKAction.scale(to: 1.1, duration: 0.18), withKey: "bounce")
    }

    private func showBubble(_ text: String) {
        let bubble = SKNode()
        bubble.position = CGPoint(x: carPos.x, y: carPos.y + 86)
        bubble.zPosition = 46
        let width = max(CGFloat(text.count) * 22 + 34, 80)
        let bg = SKShapeNode(rectOf: CGSize(width: width, height: 42), cornerRadius: 18)
        bg.fillColor = UIColor.white.withAlphaComponent(0.96)
        bg.strokeColor = Theme.yellow.darker(by: 0.06)
        bg.lineWidth = 4
        bubble.addChild(bg)
        let label = SKLabelNode(fontNamed: Theme.fontName)
        label.text = text
        label.fontSize = 20
        label.fontColor = Theme.ink
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: -1)
        bubble.addChild(label)
        addChild(bubble)
        bubble.setScale(0.5)
        bubble.run(SKAction.sequence([
            SKAction.scale(to: 1.08, duration: 0.14),
            SKAction.scale(to: 1.0, duration: 0.08),
            SKAction.wait(forDuration: 0.6),
            SKAction.fadeOut(withDuration: 0.22),
            SKAction.removeFromParent()
        ]))
    }

    // MARK: - Missions
    private func startMission() {
        guard !residents.isEmpty, blocks.count > 1 else { return }
        phase = .idle
        var pool = Array(residents.indices).filter { $0 != lastFriendIndex }
        let farPool = pool.filter { distance(residents[$0].doorPoint, carPos) > 260 }
        if !farPool.isEmpty { pool = farPool }
        guard let ri = pool.randomElement() else { return }
        let resident = residents[ri]

        var shopPool = Array(1..<blocks.count).filter { idx in
            idx != resident.blockIndex && idx != lastShopIndex && blocks[idx].doorNode != resident.doorNode
        }
        if shopPool.isEmpty {
            shopPool = Array(1..<blocks.count).filter { idx in
                idx != resident.blockIndex && blocks[idx].doorNode != resident.doorNode
            }
        }
        if shopPool.isEmpty {
            shopPool = Array(1..<blocks.count).filter { $0 != resident.blockIndex }
        }
        guard let si = shopPool.randomElement() else { return }

        activeResidentIndex = ri
        activeShopIndex = si
        lastFriendIndex = ri
        lastShopIndex = si
        phase = .pickup

        for marker in blockMarkers {
            marker.isHidden = true
        }
        resident.container.removeAllActions()
        resident.container.isHidden = false
        resident.container.alpha = 1
        resident.container.setScale(1)
        resident.container.position = resident.doorPoint
        resident.marker.isHidden = false

        setBanner("去接\(resident.info.name)吧 \(resident.info.emoji)")
        if didHintGuide {
            Narrator.shared.say("去接\(resident.info.name)吧！")
        } else {
            didHintGuide = true
            Narrator.shared.say("去接\(resident.info.name)吧！找不到就点下面圆圆的星星按钮。")
        }
    }

    private func checkMissionArrival() {
        switch phase {
        case .pickup:
            guard let ri = activeResidentIndex, ri < residents.count else { return }
            let resident = residents[ri]
            if carNodeGrid == resident.doorNode && distance(carPos, resident.doorPoint) < 125 {
                handlePickup(resident)
            }
        case .carrying:
            guard let si = activeShopIndex, si < blocks.count else { return }
            let shop = blocks[si]
            if carNodeGrid == shop.doorNode && distance(carPos, shop.doorPoint) < 125 {
                handleDelivery(shopIndex: si)
            }
        default:
            break
        }
    }

    private func handlePickup(_ resident: Resident) {
        phase = .carrying
        resident.marker.isHidden = true
        SoundBox.shared.playPop()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        sparkleBurst(at: resident.doorPoint, color: Theme.pink)

        resident.container.removeAllActions()
        resident.container.position = resident.doorPoint
        resident.container.alpha = 1
        resident.container.setScale(1)
        let hopUp = SKAction.group([
            SKAction.moveBy(x: 0, y: 26, duration: 0.2),
            SKAction.scale(to: 1.2, duration: 0.2)
        ])
        let vanish = SKAction.group([
            SKAction.moveBy(x: 0, y: -26, duration: 0.14),
            SKAction.fadeOut(withDuration: 0.14),
            SKAction.scale(to: 0.3, duration: 0.14)
        ])
        resident.container.run(SKAction.sequence([
            hopUp,
            vanish,
            SKAction.run { [weak resident] in
                guard let resident = resident else { return }
                resident.container.isHidden = true
                resident.container.alpha = 1
                resident.container.setScale(1)
                resident.container.position = resident.doorPoint
            }
        ]))
        resident.isHome = false

        passengerLabel.text = resident.info.emoji
        passengerLabel.isHidden = false
        passengerLabel.removeAllActions()
        passengerLabel.setScale(0.2)
        passengerLabel.run(SKAction.sequence([
            SKAction.scale(to: 1.25, duration: 0.16),
            SKAction.scale(to: 1.0, duration: 0.12)
        ]))

        guard let si = activeShopIndex, si < blocks.count else { return }
        let shop = blocks[si]
        if si < blockMarkers.count {
            blockMarkers[si].isHidden = false
        }
        setBanner("送\(resident.info.name)去\(shop.shop.name)吧 \(shop.shop.emoji)")
        Narrator.shared.say("接上\(resident.info.name)啦！送她去\(shop.shop.name)吧！")
    }

    private func handleDelivery(shopIndex: Int) {
        guard let ri = activeResidentIndex, ri < residents.count, shopIndex < blocks.count else { return }
        let resident = residents[ri]
        let shop = blocks[shopIndex]
        phase = .celebrating

        if shopIndex < blockMarkers.count {
            blockMarkers[shopIndex].isHidden = true
        }
        passengerLabel.isHidden = true
        passengerLabel.removeAllActions()

        starCount += 1
        updateStarLabel(pop: true)
        SoundBox.shared.playChime()
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        sparkleBurst(at: shop.doorPoint, color: Theme.yellow)
        confetti(at: shop.doorPoint)
        floatEmoji(["💖", "✨", "💖"], at: shop.doorPoint)

        let guest = SKLabelNode(text: resident.info.emoji)
        guest.fontSize = 38
        guest.verticalAlignmentMode = .center
        guest.horizontalAlignmentMode = .center
        guest.position = CGPoint(x: shop.doorPoint.x, y: shop.doorPoint.y + 6)
        guest.zPosition = 22
        guest.setScale(0.2)
        addChild(guest)
        guest.run(SKAction.sequence([
            SKAction.scale(to: 1.2, duration: 0.18),
            SKAction.scale(to: 1.0, duration: 0.12),
            SKAction.moveBy(x: 0, y: 16, duration: 0.22),
            SKAction.moveBy(x: 0, y: -16, duration: 0.22),
            SKAction.wait(forDuration: 0.9),
            SKAction.fadeOut(withDuration: 0.25),
            SKAction.removeFromParent()
        ]))

        resident.container.isHidden = true
        resident.isHome = false

        setBanner("谢谢你，\(resident.info.name)很开心！💖")

        let milestone = starCount % 5 == 0
        if milestone {
            Narrator.shared.say("哇，已经收集\(starCount)颗星星啦，你真棒！")
        } else {
            Narrator.shared.say("谢谢你！\(resident.info.name)好开心！")
        }

        run(SKAction.sequence([
            SKAction.wait(forDuration: 1.7),
            SKAction.run { [weak self, weak resident] in
                guard let self = self, let resident = resident else { return }
                self.restoreResident(resident)
            }
        ]), withKey: "restoreResident")

        run(SKAction.sequence([
            SKAction.wait(forDuration: 2.8),
            SKAction.run { [weak self] in
                self?.startMission()
            }
        ]), withKey: "missionNext")
    }

    private func restoreResident(_ resident: Resident) {
        resident.container.removeAllActions()
        resident.container.isHidden = false
        resident.container.position = resident.doorPoint
        resident.container.alpha = 1
        resident.container.setScale(0.3)
        resident.container.run(SKAction.sequence([
            SKAction.scale(to: 1.15, duration: 0.2),
            SKAction.scale(to: 1.0, duration: 0.12)
        ]))
        resident.isHome = true
    }

    // MARK: - Star pickups
    private func collectStarsIfNeeded() {
        for i in pickups.indices {
            guard pickups[i].active else { continue }
            if distance(carPos, pickups[i].point) < 62 {
                collectStar(at: i)
            }
        }
    }

    private func collectStar(at index: Int) {
        guard index < pickups.count, pickups[index].active else { return }
        let pickup = pickups[index]
        pickup.active = false
        pickup.label.removeAllActions()
        pickup.label.isHidden = true
        starCount += 1
        updateStarLabel(pop: true)
        SoundBox.shared.playPop()
        sparkleBurst(at: pickup.point, color: Theme.yellow)
        floatEmoji(["⭐"], at: pickup.point)
        let delay = Double.random(in: 16...24)
        run(SKAction.sequence([
            SKAction.wait(forDuration: delay),
            SKAction.run { [weak self, weak pickup] in
                guard let self = self, let pickup = pickup else { return }
                pickup.active = true
                pickup.label.isHidden = false
                pickup.label.setScale(0.2)
                pickup.label.run(SKAction.sequence([
                    SKAction.scale(to: 1.0, duration: 0.3),
                    self.starPulseAction()
                ]))
            }
        ]))
    }

    // MARK: - Frame update
    override func update(_ currentTime: TimeInterval) {
        guard didSetup else { return }
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let rawDt = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        let dt = CGFloat(min(max(rawDt, 0), 1.0 / 30.0))

        updateCar(dt: dt)
        updateCamera(dt: dt)
        syncHUDToCamera()
        checkMissionArrival()
        collectStarsIfNeeded()
    }

    private func updateCar(dt: CGFloat) {
        guard let target = segTarget else {
            carNode.position = carPos
            carNode.zRotation = carAngle
            driverLabel.zRotation = -carAngle
            passengerLabel.zRotation = -carAngle
            return
        }
        let tp = TownLayout.point(target)
        let dx = tp.x - carPos.x
        let dy = tp.y - carPos.y
        let dist = (dx * dx + dy * dy).squareRoot()
        if dist < 0.01 {
            carPos = tp
            reachNode(target)
        } else {
            let step = carSpeed * dt
            if step >= dist {
                carPos = tp
                reachNode(target)
            } else {
                carPos.x += dx / dist * step
                carPos.y += dy / dist * step
                let desired = CGFloat(atan2(Double(dy), Double(dx)))
                carAngle = rotateTowards(carAngle, desired, maxDelta: 12.0 * dt)
            }
        }
        carNode.position = carPos
        carNode.zRotation = carAngle
        driverLabel.zRotation = -carAngle
        passengerLabel.zRotation = -carAngle
    }

    private func reachNode(_ gridNode: GridNode) {
        carNodeGrid = gridNode
        if nodeQueue.isEmpty {
            segTarget = nil
            hideTargetPin()
        } else {
            segTarget = nodeQueue.removeFirst()
        }
    }

    private func updateCamera(dt: CGFloat) {
        let target = clampedCamera(for: carPos)
        let k = 1.0 - CGFloat(exp(-6.0 * Double(dt)))
        cameraNode.position.x += (target.x - cameraNode.position.x) * k
        cameraNode.position.y += (target.y - cameraNode.position.y) * k
    }

    private func clampedCamera(for point: CGPoint) -> CGPoint {
        guard size.width > 10, size.height > 10 else { return point }
        let visibleW = size.width / zoom
        let visibleH = size.height / zoom
        let halfW = visibleW / 2
        let halfH = visibleH / 2
        var x = point.x
        var y = point.y
        if TownLayout.worldWidth <= visibleW {
            x = TownLayout.worldWidth / 2
        } else {
            x = min(max(x, halfW), TownLayout.worldWidth - halfW)
        }
        if TownLayout.worldHeight <= visibleH {
            y = TownLayout.worldHeight / 2
        } else {
            y = min(max(y, halfH), TownLayout.worldHeight - halfH)
        }
        return CGPoint(x: x, y: y)
    }

    // MARK: - Effects
    private func sparkleBurst(at point: CGPoint, color: UIColor) {
        for i in 0..<8 {
            let dot = SKShapeNode(circleOfRadius: 6)
            dot.fillColor = i % 2 == 0 ? color : UIColor.white
            dot.strokeColor = .clear
            dot.position = point
            dot.zPosition = 40
            addChild(dot)
            let angle = Double(i) * (2.0 * Double.pi / 8.0) + 0.3
            let dist = CGFloat.random(in: 48...82)
            let dx = CGFloat(cos(angle) * Double(dist))
            let dy = CGFloat(sin(angle) * Double(dist))
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.45)
            move.timingMode = .easeOut
            let fade = SKAction.fadeOut(withDuration: 0.45)
            let shrink = SKAction.scale(to: 0.2, duration: 0.45)
            dot.run(SKAction.sequence([
                SKAction.group([move, fade, shrink]),
                SKAction.removeFromParent()
            ]))
        }
    }

    private func confetti(at point: CGPoint) {
        for i in 0..<26 {
            let piece = makeRect(size: CGSize(width: 14, height: 9), corner: 4, fill: Theme.confettiColors[i % Theme.confettiColors.count])
            piece.position = CGPoint(x: point.x + CGFloat.random(in: -26...26), y: point.y + CGFloat.random(in: -6...24))
            piece.zRotation = CGFloat.random(in: 0...(CGFloat.pi * 2.0))
            piece.zPosition = 41
            addChild(piece)
            let dx = CGFloat.random(in: -120...120)
            let rise = SKAction.moveBy(x: dx * 0.6, y: CGFloat.random(in: 100...180), duration: 0.35)
            rise.timingMode = .easeOut
            let spin = SKAction.rotate(byAngle: CGFloat.random(in: -3.0...3.0), duration: 0.35)
            let fall = SKAction.group([
                SKAction.moveBy(x: dx * 0.4, y: -CGFloat.random(in: 190...280), duration: 0.8),
                SKAction.rotate(byAngle: CGFloat.random(in: -3.5...3.5), duration: 0.8),
                SKAction.fadeOut(withDuration: 0.8)
            ])
            piece.run(SKAction.sequence([
                SKAction.group([rise, spin]),
                fall,
                SKAction.removeFromParent()
            ]))
        }
    }

    private func floatEmoji(_ emojis: [String], at point: CGPoint) {
        for (i, emoji) in emojis.enumerated() {
            let label = SKLabelNode(text: emoji)
            label.fontSize = 34
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            let offset = CGFloat(i - emojis.count / 2) * 36
            label.position = CGPoint(x: point.x + offset, y: point.y + 28)
            label.zPosition = 45
            addChild(label)
            let up = SKAction.moveBy(x: 0, y: 72, duration: 1.1)
            up.timingMode = .easeOut
            label.run(SKAction.sequence([
                SKAction.group([up, SKAction.fadeOut(withDuration: 1.1)]),
                SKAction.removeFromParent()
            ]))
        }
    }
}