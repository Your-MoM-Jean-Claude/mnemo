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

    /// Který hráč sedí u tohohle telefonu.
    private var localPlayer: Int = 0

    /// Sdílená obrazovka (dva u jednoho telefonu, dokud není síť): vlastník čáry
    /// se určí podle toho, u které branky ji hráč nakreslil, ne podle `localPlayer`.
    private var sharedScreen: Bool = false

    /// Za koho se právě kreslí (u sdílené obrazovky se zjistí při dotyku).
    private var drawingOwner: Int = 0

    /// Počítá tenhle přístroj fyziku? Host ano, klienti ne — ti jen vykreslují
    /// snímky, které jim host pošle.
    private var isAuthoritative: Bool = true

    /// Zavolá se po gólu s aktuálním počtem životů všech hráčů. Herní obrazovka
    /// si z toho dělá skóre a pozná konec zápasu.
    public var onLivesChanged: (([Int]) -> Void)?

    // MARK: - Uzly

    private let floorNode = SKNode()
    private let wallsNode = SKNode()
    private let strokesNode = SKNode()
    private let overlayNode = SKNode()
    private let trailNode = SKShapeNode()
    private let ballNode = SKShapeNode(circleOfRadius: 1)
    private var goalNodes: [Int: SKShapeNode] = [:]
    private var strokeNodes: [UInt64: SKShapeNode] = [:]

    /// Posledních pár poloh kuličky ve světě — z nich se kreslí kometí stopa.
    private var trail: [Vec2] = []

    /// Poslední poloměr kuličky, ze kterého se kreslila — když ho ladicí panel
    /// změní, překreslíme uzel kuličky za běhu (velikost je tak živá, bez restartu).
    private var lastBallRadius: Double = -1

    private var lastUpdate: TimeInterval = 0

    // MARK: - Kreslení prstem

    private var drawnPoints: [Vec2] = []
    private var drawingNode: SKShapeNode?
    private var nextStrokeID: UInt64 = 1

    // MARK: - Vzhled

    private enum Palette {
        static let background = SKColor(red: 0.035, green: 0.043, blue: 0.070, alpha: 1)
        static let floor      = SKColor(red: 0.075, green: 0.090, blue: 0.135, alpha: 1)
        static let floorEdge  = SKColor(red: 0.16, green: 0.20, blue: 0.30, alpha: 1)
        static let wall       = SKColor(red: 0.42, green: 0.52, blue: 0.78, alpha: 1)
        static let wallGlow   = SKColor(red: 0.30, green: 0.42, blue: 0.85, alpha: 1)
        static let island     = SKColor(red: 0.30, green: 0.38, blue: 0.60, alpha: 1)
        static let ball       = SKColor(red: 1.00, green: 0.97, blue: 0.88, alpha: 1)
        static let ballGlow   = SKColor(red: 1.00, green: 0.85, blue: 0.55, alpha: 1)
        static let bounce     = SKColor(red: 0.40, green: 0.86, blue: 1.00, alpha: 1)
        static let rail       = SKColor(red: 1.00, green: 0.64, blue: 0.32, alpha: 1)
        static let goal       = SKColor(red: 1.00, green: 0.30, blue: 0.44, alpha: 1)
        static let goalDim    = SKColor(red: 0.45, green: 0.30, blue: 0.42, alpha: 1)
        static let seam       = SKColor(white: 1, alpha: 0.08)
    }

    // MARK: - Sestavení

    public func configure(
        table: Table,
        geometry: ArenaGeometry,
        state: GameState,
        viewport: Viewport,
        localPlayer: Int,
        isAuthoritative: Bool,
        sandbox: Bool = false,
        sharedScreen: Bool = false
    ) {
        self.table = table
        self.viewport = viewport
        self.simulation = Simulation(geometry: geometry, goalsAreSolid: sandbox)
        self.state = state
        self.localPlayer = localPlayer
        self.isAuthoritative = isAuthoritative
        self.sharedScreen = sharedScreen
    }

    public override func didMove(to view: SKView) {
        backgroundColor = Palette.background
        scaleMode = .resizeFill

        floorNode.zPosition = -5
        trailNode.zPosition = 8
        addChild(floorNode)
        addChild(wallsNode)
        addChild(strokesNode)
        addChild(overlayNode)
        addChild(trailNode)
        addChild(ballNode)

        buildFloor()
        buildStaticGeometry()
        buildBall()

        if viewport.isGodView {
            buildPhoneOutlines()
        }
    }

    /// Podlaha hřiště — jemně světlejší plocha s měkkým okrajem. Bez ní scéna
    /// vypadala jako čáry plující v prázdnu; tohle jí dá „stůl", na kterém se hraje.
    private func buildFloor() {
        let bounds = simulation.geometry.bounds
        let rect = CGRect(x: viewport.point(bounds.origin).x,
                          y: viewport.point(bounds.origin).y,
                          width: viewport.length(bounds.width),
                          height: viewport.length(bounds.height))
        let radius = viewport.length(6)

        // Měkký vnější přesah (jako stín/záře pod deskou).
        let halo = SKShapeNode(rect: rect.insetBy(dx: -viewport.length(2),
                                                  dy: -viewport.length(2)),
                               cornerRadius: radius + viewport.length(2))
        halo.fillColor = Palette.floorEdge.withAlphaComponent(0.25)
        halo.strokeColor = .clear
        halo.blendMode = .add
        floorNode.addChild(halo)

        let floor = SKShapeNode(rect: rect, cornerRadius: radius)
        floor.fillColor = Palette.floor
        floor.strokeColor = Palette.floorEdge.withAlphaComponent(0.55)
        floor.lineWidth = 1.5
        floorNode.addChild(floor)
    }

    /// Zdi, ostrov a branky se kreslí jednou — nehýbou se.
    private func buildStaticGeometry() {
        let path = CGMutablePath()
        for segment in simulation.geometry.walls {
            path.move(to: viewport.point(segment.a))
            path.addLine(to: viewport.point(segment.b))
        }

        // Dvě vrstvy: rozmazaná záře pod ostrou linkou. Působí to zářivě a čistě
        // místo „nakresleno fixou".
        let glow = SKShapeNode(path: path)
        glow.strokeColor = Palette.wallGlow
        glow.lineWidth = viewport.length(2.6)
        glow.lineCap = .round
        glow.lineJoin = .round
        glow.glowWidth = viewport.length(1.6)
        glow.blendMode = .add
        glow.alpha = 0.4
        wallsNode.addChild(glow)

        let walls = SKShapeNode(path: path)
        walls.strokeColor = Palette.wall
        walls.lineWidth = viewport.length(1.3)
        walls.lineCap = .round
        walls.lineJoin = .round
        wallsNode.addChild(walls)

        if !simulation.geometry.island.isEmpty {
            let islandPath = CGMutablePath()
            if let first = simulation.geometry.island.first {
                islandPath.move(to: viewport.point(first.a))
                for segment in simulation.geometry.island {
                    islandPath.addLine(to: viewport.point(segment.b))
                }
                islandPath.closeSubpath()
            }
            let island = SKShapeNode(path: islandPath)
            island.strokeColor = Palette.island
            island.fillColor = Palette.island.withAlphaComponent(0.22)
            island.lineWidth = viewport.length(1.3)
            island.lineJoin = .round
            wallsNode.addChild(island)
        }

        for goal in simulation.geometry.goals {
            let goalPath = CGMutablePath()
            goalPath.move(to: viewport.point(goal.mouth.a))
            goalPath.addLine(to: viewport.point(goal.mouth.b))

            let isMine = goal.ownerIndex == localPlayer
            let node = SKShapeNode(path: goalPath)
            node.strokeColor = isMine ? Palette.goal : Palette.goalDim
            node.lineWidth = viewport.length(2.0)
            node.lineCap = .round
            node.glowWidth = viewport.length(isMine ? 1.4 : 0.6)
            node.blendMode = .add

            goalNodes[goal.ownerIndex] = node
            wallsNode.addChild(node)
        }
    }

    private func buildBall() {
        let radius = viewport.length(ArenaRules.ballRadius)

        // Vnější měkká záře (samostatný uzel, aditivně) — dává kuličce „světlo".
        let halo = SKShapeNode(circleOfRadius: radius * 1.8)
        halo.fillColor = Palette.ballGlow.withAlphaComponent(0.30)
        halo.strokeColor = .clear
        halo.blendMode = .add
        halo.glowWidth = radius * 0.9
        halo.name = "halo"
        ballNode.addChild(halo)

        ballNode.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius,
                                                 width: radius * 2, height: radius * 2),
                               transform: nil)
        ballNode.fillColor = Palette.ball
        ballNode.strokeColor = .clear
        ballNode.glowWidth = radius * 0.4
        ballNode.zPosition = 10

        trailNode.strokeColor = Palette.ballGlow
        trailNode.lineWidth = radius * 0.85
        trailNode.lineCap = .round
        trailNode.blendMode = .add
        trailNode.alpha = 0.45

        lastBallRadius = ArenaRules.ballRadius
    }

    /// Překreslí uzel kuličky, když se změnil poloměr (ladicí panel). Levné,
    /// běží jen při skutečné změně, takže je velikost kuličky živá bez restartu.
    private func refreshBallSizeIfNeeded() {
        guard abs(ArenaRules.ballRadius - lastBallRadius) > 0.01 else { return }
        let radius = viewport.length(ArenaRules.ballRadius)
        ballNode.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius,
                                                 width: radius * 2, height: radius * 2),
                               transform: nil)
        if let halo = ballNode.childNode(withName: "halo") as? SKShapeNode {
            let r = radius * 1.8
            halo.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2),
                               transform: nil)
        }
        trailNode.lineWidth = radius * 0.85
        lastBallRadius = ArenaRules.ballRadius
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
            // Velikost kuličky může měnit ladicí panel za běhu.
            state.ball.radius = ArenaRules.ballRadius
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
        refreshBallSizeIfNeeded()

        // Zpomalený čas u branky se pozná i očima — kulička se rozzáří.
        // Základní záře × živý násobek z ladicího panelu.
        let scale = simulation.timeScale(for: state.ball)
        let alarm = 1 - (scale - ArenaRules.slowMotionScale) / (1 - ArenaRules.slowMotionScale)
        let glow = CGFloat(VisualTuning.glowScale)
        ballNode.glowWidth = viewport.length(ArenaRules.ballRadius) * (0.5 + alarm * 1.8) * glow
        if let halo = ballNode.childNode(withName: "halo") as? SKShapeNode {
            halo.alpha = 0.35 * glow
        }

        renderTrail()
        renderStrokes()
    }

    /// Kometí stopa za kuličkou. Pár posledních poloh spojených do jedné linky,
    /// aditivně a poloprůhledně — dává pohybu švih, ne jen „kolečko skáče".
    private func renderTrail() {
        let maxTrail = max(2, VisualTuning.trailLength)
        trail.append(state.ball.position)
        if trail.count > maxTrail { trail.removeFirst(trail.count - maxTrail) }

        guard trail.count >= 2 else { return }
        // Když kulička přeskočí přes spáru (velký skok), stopu přeruš.
        let path = CGMutablePath()
        path.move(to: viewport.point(trail[0]))
        for i in 1..<trail.count {
            if trail[i].distance(to: trail[i - 1]) > 40 {
                path.move(to: viewport.point(trail[i]))
            } else {
                path.addLine(to: viewport.point(trail[i]))
            }
        }
        trailNode.path = path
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
        state.lives[index] = max(0, state.lives[index] - 1)
        onLivesChanged?(state.lives)

        goalNodes[index]?.run(.sequence([
            .scale(to: 1.6, duration: 0.1),
            .scale(to: 1.0, duration: 0.25)
        ]))

        // Nové rozehrání ze středu, směrem pryč od toho, kdo dostal gól.
        let goal = simulation.geometry.goals.first { $0.ownerIndex == index }
        let away = goal.map { -$0.outward } ?? Vec2(0, 1)

        state.ball = Ball(position: startPosition(),
                          velocity: away * ArenaRules.launchSpeed)
        state.strokes.removeAll()
        state.resetRally()   // síla kuličky zase od klidu
        trail.removeAll()
    }

    /// Střed hřiště, ale u větrníku posunutý mimo ostrov, ať kulička nezačne v něm.
    private func startPosition() -> Vec2 {
        guard let island = table.island else { return table.bounds.center }
        return table.bounds.center + Vec2(island.width * 0.9, 0)
    }

    // MARK: - Kreslení prstem

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let start = viewport.world(touch.location(in: self))
        drawnPoints = [start]

        // U sdílené obrazovky určí vlastníka to, u které branky hráč kreslí.
        drawingOwner = sharedScreen ? ownerNearest(to: start) : localPlayer

        let node = SKShapeNode()
        node.strokeColor = SKColor(white: 1, alpha: 0.55)
        node.lineWidth = viewport.length(1.6)
        node.lineCap = .round
        node.zPosition = 6
        addChild(node)
        drawingNode = node
    }

    /// Hráč, k jehož brance má bod nejblíž — čí polovinu pole hráč brání.
    private func ownerNearest(to point: Vec2) -> Int {
        simulation.geometry.goals
            .min { $0.center.distance(to: point) < $1.center.distance(to: point) }?
            .ownerIndex ?? localPlayer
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
        let owner = drawingOwner
        let stroke = Stroke(id: nextStrokeID,
                            ownerIndex: owner,
                            kind: kind,
                            points: simplified,
                            bornAt: state.time,
                            lifetime: StrokeRules.lifetime)

        guard stroke.length >= StrokeRules.minimumLength else { return }

        // Na inkoust, který hráč nemá, se čára nenakreslí. Tohle je jediná brzda
        // proti zaplevelení pole čárami.
        guard state.ink.indices.contains(owner),
              state.ink[owner].spend(stroke.length) else {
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
