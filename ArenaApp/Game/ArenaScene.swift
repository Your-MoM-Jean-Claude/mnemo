import SpriteKit
import ArenaCore

/// Vykreslení a ovládání arény.
///
/// Jedna scéna slouží obojímu: pohledu jednoho hráče i God View. Rozdíl je
/// jenom ve `viewport`. Proto se dá hra ladit na jednom telefonu a odladěné
/// chování platí i na čtyřech.
public final class ArenaScene: SKScene {

    // MARK: - Vstup

    private var table: Table!
    private var viewport: Viewport!
    private var simulation: Simulation!
    private var state: GameState!

    /// Který hráč sedí u tohohle telefonu. V God View kreslíme za toho,
    /// do jehož pole se zrovna trefíme prstem.
    private var localPlayer: Int = 0

    /// Počítá tenhle přístroj fyziku? Host ano, klienti ne — ti jen vykreslují
    /// snímky, které jim host pošle.
    private var isAuthoritative: Bool = true

    // MARK: - Uzly

    private let wallsNode = SKNode()
    private let strokesNode = SKNode()
    private let overlayNode = SKNode()
    private let ballNode = SKShapeNode(circleOfRadius: 1)
    private var goalNodes: [Int: SKShapeNode] = [:]
    private var strokeNodes: [UInt64: SKShapeNode] = [:]

    private var lastUpdate: TimeInterval = 0

    // MARK: - Kreslení prstem

    private var drawnPoints: [Vec2] = []
    private var drawingNode: SKShapeNode?
    private var nextStrokeID: UInt64 = 1

    // MARK: - Vzhled

    private enum Palette {
        static let background = SKColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1)
        static let wall = SKColor(red: 0.40, green: 0.45, blue: 0.60, alpha: 1)
        static let island = SKColor(red: 0.30, green: 0.34, blue: 0.48, alpha: 1)
        static let ball = SKColor(red: 1.00, green: 0.95, blue: 0.80, alpha: 1)
        static let bounce = SKColor(red: 0.45, green: 0.85, blue: 1.00, alpha: 1)
        static let rail = SKColor(red: 1.00, green: 0.62, blue: 0.35, alpha: 1)
        static let goal = SKColor(red: 1.00, green: 0.30, blue: 0.42, alpha: 1)
        static let seam = SKColor(white: 1, alpha: 0.10)
    }

    // MARK: - Sestavení

    public func configure(
        table: Table,
        geometry: ArenaGeometry,
        state: GameState,
        viewport: Viewport,
        localPlayer: Int,
        isAuthoritative: Bool
    ) {
        self.table = table
        self.viewport = viewport
        self.simulation = Simulation(geometry: geometry)
        self.state = state
        self.localPlayer = localPlayer
        self.isAuthoritative = isAuthoritative
    }

    public override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        scaleMode = .resizeFill

        addChild(wallsNode)
        addChild(strokesNode)
        addChild(overlayNode)
        addChild(ballNode)

        buildStaticGeometry()
        buildBall()

        if viewport.isGodView {
            buildPhoneOutlines()
        }
    }

    /// Zdi, ostrov a branky se kreslí jednou — nehýbou se.
    private func buildStaticGeometry() {
        let path = CGMutablePath()
        for segment in simulation.geometry.walls {
            path.move(to: viewport.point(segment.a))
            path.addLine(to: viewport.point(segment.b))
        }
        let walls = SKShapeNode(path: path)
        walls.strokeColor = Palette.wall
        walls.lineWidth = viewport.length(2.2)
        walls.lineCap = .round
        wallsNode.addChild(walls)

        if !simulation.geometry.island.isEmpty {
            let islandPath = CGMutablePath()
            for segment in simulation.geometry.island {
                islandPath.move(to: viewport.point(segment.a))
                islandPath.addLine(to: viewport.point(segment.b))
            }
            let island = SKShapeNode(path: islandPath)
            island.strokeColor = Palette.island
            island.fillColor = Palette.island.withAlphaComponent(0.18)
            island.lineWidth = viewport.length(2.0)
            wallsNode.addChild(island)
        }

        for goal in simulation.geometry.goals {
            let goalPath = CGMutablePath()
            goalPath.move(to: viewport.point(goal.mouth.a))
            goalPath.addLine(to: viewport.point(goal.mouth.b))

            let node = SKShapeNode(path: goalPath)
            node.strokeColor = goal.ownerIndex == localPlayer
                ? Palette.goal
                : Palette.goal.withAlphaComponent(0.35)
            node.lineWidth = viewport.length(3.0)
            node.lineCap = .round
            node.glowWidth = viewport.length(1.5)

            goalNodes[goal.ownerIndex] = node
            wallsNode.addChild(node)
        }
    }

    private func buildBall() {
        let radius = viewport.length(ArenaRules.ballRadius)
        ballNode.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius,
                                                 width: radius * 2, height: radius * 2),
                               transform: nil)
        ballNode.fillColor = Palette.ball
        ballNode.strokeColor = .clear
        ballNode.glowWidth = radius * 0.8
        ballNode.zPosition = 10
    }

    /// Jen v God View: obrysy jednotlivých displejů a spáry mezi nimi.
    ///
    /// Tohle je ta nejcennější věc na celém režimu — je vidět, kudy kulička
    /// zmizí do mrtvé zóny mezi telefony a kde se má vynořit.
    private func buildPhoneOutlines() {
        for seat in table.seats {
            let rect = seat.screenRect
            let path = CGMutablePath()
            path.addRect(CGRect(
                x: viewport.point(rect.origin).x,
                y: viewport.point(rect.origin).y,
                width: viewport.length(rect.width),
                height: viewport.length(rect.height)
            ))

            let outline = SKShapeNode(path: path)
            outline.strokeColor = Palette.seam
            outline.lineWidth = 1
            outline.zPosition = -1
            overlayNode.addChild(outline)

            let label = SKLabelNode(text: "\(seat.index + 1)")
            label.fontName = "Menlo-Bold"
            label.fontSize = 13
            label.fontColor = Palette.seam
            label.position = viewport.point(rect.center)
            label.zPosition = -1
            overlayNode.addChild(label)
        }
    }

    // MARK: - Smyčka

    public override func update(_ currentTime: TimeInterval) {
        defer { lastUpdate = currentTime }
        guard lastUpdate > 0 else { return }

        let dt = min(currentTime - lastUpdate, 1.0 / 30)   // po zamrznutí radši ubrat

        if isAuthoritative {
            let events = simulation.step(&state, dt: dt)
            handle(events)
        }

        render()
    }

    private func handle(_ events: [GameEvent]) {
        for event in events {
            switch event {
            case .goal(let owner):
                concede(player: owner)
            case .bouncedOffWall(let point, let speed):
                spark(at: point, color: Palette.wall, strength: min(speed / 900, 1.4))
            case .bouncedOffStroke(let point, _):
                spark(at: point, color: Palette.bounce, strength: 1)
            case .railed(let point, _):
                spark(at: point, color: Palette.rail, strength: 1.3)
            }
        }
    }

    /// Přijme snímek od hosta. Klienti fyziku nepočítají — jen zobrazují,
    /// co jim přišlo, aby se simulace nikdy nerozešly.
    public func apply(snapshot: GameState) {
        guard !isAuthoritative else { return }
        state = snapshot
    }

    private func render() {
        ballNode.position = viewport.point(state.ball.position)

        // Zpomalený čas u branky se pozná i očima — kulička se rozzáří.
        let scale = simulation.timeScale(for: state.ball)
        let alarm = 1 - (scale - ArenaRules.slowMotionScale) / (1 - ArenaRules.slowMotionScale)
        ballNode.glowWidth = viewport.length(ArenaRules.ballRadius) * (0.8 + alarm * 1.6)

        renderStrokes()
    }

    /// Čáry se během života vytrácejí, takže hráč vidí, kolik jim zbývá.
    private func renderStrokes() {
        let live = Set(state.strokes.map(\.id))

        for (id, node) in strokeNodes where !live.contains(id) {
            node.removeFromParent()
            strokeNodes[id] = nil
        }

        for stroke in state.strokes {
            let node = strokeNodes[stroke.id] ?? makeStrokeNode(stroke)
            node.alpha = CGFloat(stroke.remainingLife(at: state.time))
        }
    }

    private func makeStrokeNode(_ stroke: Stroke) -> SKShapeNode {
        let path = CGMutablePath()
        if let first = stroke.points.first {
            path.move(to: viewport.point(first))
            for point in stroke.points.dropFirst() {
                path.addLine(to: viewport.point(point))
            }
        }

        let node = SKShapeNode(path: path)
        node.strokeColor = stroke.kind == .rail ? Palette.rail : Palette.bounce
        node.lineWidth = viewport.length(2.4)
        node.lineCap = .round
        node.lineJoin = .round
        node.glowWidth = viewport.length(1.2)
        node.zPosition = 5

        strokeNodes[stroke.id] = node
        strokesNode.addChild(node)
        return node
    }

    private func spark(at world: Vec2, color: SKColor, strength: CGFloat) {
        let radius = viewport.length(ArenaRules.ballRadius) * strength
        let spark = SKShapeNode(circleOfRadius: radius)
        spark.position = viewport.point(world)
        spark.strokeColor = color
        spark.lineWidth = 1.5
        spark.glowWidth = radius * 0.5
        spark.zPosition = 8
        addChild(spark)

        spark.run(.sequence([
            .group([.scale(to: 2.4, duration: 0.22), .fadeOut(withDuration: 0.22)]),
            .removeFromParent()
        ]))
    }

    private func concede(player index: Int) {
        guard state.lives.indices.contains(index) else { return }
        state.lives[index] -= 1

        goalNodes[index]?.run(.sequence([
            .scale(to: 1.6, duration: 0.1),
            .scale(to: 1.0, duration: 0.25)
        ]))

        // Nové rozehrání ze středu, náhodným směrem pryč od toho, kdo dostal gól.
        let goal = simulation.geometry.goals.first { $0.ownerIndex == index }
        let away = goal.map { -$0.outward } ?? Vec2(0, 1)

        state.ball = Ball(position: table.bounds.center,
                          velocity: away * ArenaRules.launchSpeed)
        state.strokes.removeAll()
    }

    // MARK: - Kreslení prstem

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        drawnPoints = [viewport.world(touch.location(in: self))]

        let node = SKShapeNode()
        node.strokeColor = SKColor(white: 1, alpha: 0.55)
        node.lineWidth = viewport.length(2.0)
        node.lineCap = .round
        node.zPosition = 6
        addChild(node)
        drawingNode = node
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let node = drawingNode else { return }
        drawnPoints.append(viewport.world(touch.location(in: self)))

        // Náhled se kreslí syrový, ať prst nemá zpoždění. Uklidí se až při dotažení.
        let path = CGMutablePath()
        path.move(to: viewport.point(drawnPoints[0]))
        for point in drawnPoints.dropFirst() {
            path.addLine(to: viewport.point(point))
        }
        node.path = path
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        finishDrawing()
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        drawingNode?.removeFromParent()
        drawingNode = nil
        drawnPoints = []
    }

    private func finishDrawing() {
        defer {
            drawingNode?.removeFromParent()
            drawingNode = nil
            drawnPoints = []
        }

        let simplified = StrokeRules.simplify(drawnPoints)
        guard simplified.count >= 2 else { return }

        let kind = StrokeRules.classify(points: simplified)
        let stroke = Stroke(id: nextStrokeID,
                            ownerIndex: localPlayer,
                            kind: kind,
                            points: simplified,
                            bornAt: state.time,
                            lifetime: StrokeRules.lifetime)

        guard stroke.length >= StrokeRules.minimumLength else { return }

        // Na inkoust, který hráč nemá, se čára nenakreslí. Tohle je jediná brzda
        // proti zaplevelení pole čárami.
        guard state.ink.indices.contains(localPlayer),
              state.ink[localPlayer].spend(stroke.length) else {
            refuseDrawing()
            return
        }

        nextStrokeID += 1
        state.strokes.append(stroke)
    }

    /// Došel inkoust — krátké červené bliknutí, ať hráč ví proč se nic nestalo.
    private func refuseDrawing() {
        drawingNode?.strokeColor = Palette.goal
        drawingNode?.run(.fadeOut(withDuration: 0.25))
    }
}
