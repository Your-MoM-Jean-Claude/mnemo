import SpriteKit
import UIKit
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

    /// Počítá tenhle přístroj fyziku? Host ano, klienti ne — ti jen vykreslují
    /// snímky, které jim host pošle.
    private var isAuthoritative: Bool = true

    /// Zavolá se po gólu s aktuálním počtem životů všech hráčů. Herní obrazovka
    /// si z toho dělá skóre a pozná konec zápasu.
    public var onLivesChanged: (([Int]) -> Void)?

    // MARK: - Uzly

    /// Společný rodič všeho herního — při gólu se s ním krátce zatřese,
    /// aniž by se hýbalo s vinětou nebo budoucím HUD.
    private let worldNode = SKNode()

    private let floorNode = SKNode()
    private let wallsNode = SKNode()
    private let strokesNode = SKNode()
    private let overlayNode = SKNode()
    private let trailNode = SKShapeNode()
    private let ballNode = SKShapeNode(circleOfRadius: 1)
    private var goalNodes: [Int: SKShapeNode] = [:]
    private var strokeNodes: [UInt64: SKShapeNode] = [:]

    /// Prstenec odpočtu výhozu — stahuje se ke kuličce, než vyletí.
    private let serveRing = SKShapeNode()

    /// Ukazatele inkoustu: zářivá linka před brankou každého hráče.
    /// `inkBarAnchors` drží světové souřadnice, ať se dá cesta přepočítat.
    private var inkBars: [Int: SKShapeNode] = [:]
    private var inkBarAnchors: [Int: (center: Vec2, along: Vec2)] = [:]
    private var lastInkFraction: [Int: Double] = [:]

    /// Do kdy (herní čas) bliká ukazatel inkoustu červeně, protože hráč
    /// zkusil kreslit bez inkoustu.
    private var inkFlashUntil: [Int: Double] = [:]

    /// Rudá viněta u okrajů — rozsvítí se, když se kulička blíží k brance a čas
    /// se zpomalí. Napovídá „nebezpečí, kresli" i beze slov. Alfa řídí `render()`.
    private let dangerNode = SKSpriteNode()

    /// Posledních pár poloh kuličky ve světě — z nich se kreslí kometí stopa.
    private var trail: [Vec2] = []

    /// Poslední poloměr kuličky, ze kterého se kreslila — když ho ladicí panel
    /// změní, překreslíme uzel kuličky za běhu (velikost je tak živá, bez restartu).
    private var lastBallRadius: Double = -1

    private var lastUpdate: TimeInterval = 0

    // MARK: - Kreslení prstem

    /// Rozdělaný tah jednoho prstu. Na sdíleném telefonu kreslí oba hráči
    /// naráz — každý prst má svůj vlastní tah, jinak by se čáry smíchaly.
    private struct DrawInProgress {
        var points: [Vec2]
        let node: SKShapeNode
        let owner: Int
    }

    private var activeDraws: [ObjectIdentifier: DrawInProgress] = [:]
    private var nextStrokeID: UInt64 = 1

    // MARK: - Hmat

    /// Odrazy a góly jsou cítit do ruky — telefon leží na stole mezi hráči,
    /// takže vibrace slyší/cítí oba. Zdi se vynechávají, bzučely by pořád.
    private let strokeTap = UIImpactFeedbackGenerator(style: .light)
    private let railTap = UIImpactFeedbackGenerator(style: .medium)
    private let goalTap = UIImpactFeedbackGenerator(style: .heavy)

    // MARK: - Vzhled

    private enum Palette {
        // Disciplína moderního vizuálu: **tři barvy a dost.** Led (svět
        // a odrazy), jantar (energie — kulička a svod), korál (nebezpečí —
        // branky). K tomu tenké linky a málo bloomu. Duha tlustých neonů
        // je pouť; tohle má být Alto's Odyssey v temné tělocvičně.
        static let background  = SKColor(red: 0.016, green: 0.020, blue: 0.036, alpha: 1)
        static let floorCore   = SKColor(red: 0.052, green: 0.065, blue: 0.110, alpha: 1)
        static let floorEdge   = SKColor(red: 0.022, green: 0.028, blue: 0.052, alpha: 1)
        static let floorRim    = SKColor(red: 0.30, green: 0.45, blue: 0.85, alpha: 1)
        static let grid        = SKColor(red: 0.42, green: 0.60, blue: 1.00, alpha: 1)

        // Zdi: ledově bílé tenké jádro, chladný modrý dech kolem.
        static let wall        = SKColor(red: 0.80, green: 0.89, blue: 1.00, alpha: 1)
        static let wallGlow    = SKColor(red: 0.22, green: 0.50, blue: 1.00, alpha: 1)
        static let island      = SKColor(red: 0.55, green: 0.68, blue: 0.95, alpha: 1)

        // Kulička: jediný teplý prvek na chladné desce — drží oko.
        static let ball        = SKColor(red: 1.00, green: 0.99, blue: 0.95, alpha: 1)
        static let ballCore    = SKColor(red: 1.00, green: 0.93, blue: 0.78, alpha: 1)
        static let ballGlow    = SKColor(red: 1.00, green: 0.76, blue: 0.40, alpha: 1)

        // Odraz patří k ledu světa, svod k energii kuličky.
        static let bounce      = SKColor(red: 0.62, green: 0.86, blue: 1.00, alpha: 1)
        static let rail        = SKColor(red: 1.00, green: 0.70, blue: 0.32, alpha: 1)
        static let goal        = SKColor(red: 1.00, green: 0.30, blue: 0.42, alpha: 1)
        static let goalDim     = SKColor(red: 0.42, green: 0.28, blue: 0.38, alpha: 1)
        static let danger      = SKColor(red: 1.00, green: 0.16, blue: 0.30, alpha: 1)
        static let seam        = SKColor(white: 1, alpha: 0.07)
    }

    // MARK: - Textury (generují se jednou z gradientů)

    /// Radiální gradient jako textura. SpriteKit neumí přechod přímo na tvaru,
    /// tak si ho jednou nakreslíme přes CoreGraphics a používáme jako sprite.
    /// `locations`/`colors` jdou od středu (0) k okraji (1).
    private func radialTexture(diameter: CGFloat,
                               colors: [SKColor],
                               locations: [CGFloat]) -> SKTexture {
        let side = max(16, diameter)
        let size = CGSize(width: side, height: side)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            guard let gradient = CGGradient(colorsSpace: space,
                                            colors: colors.map { $0.cgColor } as CFArray,
                                            locations: locations) else { return }
            let center = CGPoint(x: side / 2, y: side / 2)
            cg.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                  endCenter: center, endRadius: side / 2,
                                  options: [.drawsAfterEndLocation])
        }
        return SKTexture(image: image)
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

        // Bez tohohle iOS pošle jen první prst — a na sdíleném telefonu
        // kreslí oba hráči naráz.
        view.isMultipleTouchEnabled = true

        SoundKit.shared.start()

        floorNode.zPosition = -5
        trailNode.zPosition = 8
        dangerNode.zPosition = 50
        addChild(worldNode)
        worldNode.addChild(floorNode)
        worldNode.addChild(wallsNode)
        worldNode.addChild(strokesNode)
        worldNode.addChild(overlayNode)
        worldNode.addChild(trailNode)
        worldNode.addChild(ballNode)
        addChild(dangerNode)

        serveRing.fillColor = .clear
        serveRing.strokeColor = Palette.wall
        serveRing.lineWidth = 1.0
        serveRing.glowWidth = viewport.length(0.5)
        serveRing.blendMode = .add
        serveRing.zPosition = 9
        serveRing.isHidden = true
        worldNode.addChild(serveRing)

        buildFloor()
        buildStaticGeometry()
        buildBall()
        buildDangerVignette()

        if viewport.isGodView {
            buildPhoneOutlines()
        }
    }

    /// Podlaha hřiště — nasvícená deska. Radiální gradient ze středu dává hloubku,
    /// jemná mřížka měřítko a zářivý rim ji „obtáhne světlem". Bez toho scéna
    /// vypadala jako čáry plující v prázdnu.
    private func buildFloor() {
        let bounds = simulation.geometry.bounds
        let originPt = viewport.point(bounds.origin)
        let w = viewport.length(bounds.width)
        let h = viewport.length(bounds.height)
        let rect = CGRect(x: originPt.x, y: originPt.y, width: w, height: h)
        let radius = viewport.length(5)

        // Měkká záře pod deskou — jako by se vznášela kousek nad stolem.
        let halo = SKShapeNode(rect: rect.insetBy(dx: -viewport.length(3),
                                                  dy: -viewport.length(3)),
                               cornerRadius: radius + viewport.length(3))
        halo.fillColor = Palette.floorRim.withAlphaComponent(0.06)
        halo.strokeColor = .clear
        halo.blendMode = .add
        floorNode.addChild(halo)

        // Zaoblený ořez: všechno uvnitř (gradient, mřížka) končí přesně na hraně desky.
        let crop = SKCropNode()
        let mask = SKShapeNode(rect: rect, cornerRadius: radius)
        mask.fillColor = .white
        mask.strokeColor = .clear
        crop.maskNode = mask
        floorNode.addChild(crop)

        let tex = radialTexture(diameter: max(w, h),
                                colors: [Palette.floorCore, Palette.floorCore, Palette.floorEdge],
                                locations: [0, 0.45, 1])
        let floor = SKSpriteNode(texture: tex, size: CGSize(width: w, height: h))
        floor.position = CGPoint(x: rect.midX, y: rect.midY)
        crop.addChild(floor)

        crop.addChild(makeGrid(in: rect, spacingMM: 18))

        // Rim: vlasová zářivá obruba desky.
        let rim = SKShapeNode(rect: rect, cornerRadius: radius)
        rim.fillColor = .clear
        rim.strokeColor = Palette.floorRim.withAlphaComponent(0.42)
        rim.lineWidth = 1.0
        rim.glowWidth = viewport.length(0.5)
        rim.blendMode = .add
        floorNode.addChild(rim)
    }

    /// Jemná mřížka na podlaze — dává hře měřítko a „technický" nádech, aniž by
    /// rušila. Velmi nízká průhlednost, aditivně.
    private func makeGrid(in rect: CGRect, spacingMM: Double) -> SKShapeNode {
        let step = viewport.length(spacingMM)
        let path = CGMutablePath()
        var x = rect.minX + step
        while x < rect.maxX {
            path.move(to: CGPoint(x: x, y: rect.minY))
            path.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += step
        }
        var y = rect.minY + step
        while y < rect.maxY {
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += step
        }
        let grid = SKShapeNode(path: path)
        grid.strokeColor = Palette.grid.withAlphaComponent(0.035)
        grid.lineWidth = 0.6
        grid.blendMode = .add
        return grid
    }

    /// Rudá viněta u okrajů, která se rozsvítí při zpomalení u branky.
    private func buildDangerVignette() {
        let bounds = simulation.geometry.bounds
        let w = viewport.length(bounds.width) * 1.3
        let h = viewport.length(bounds.height) * 1.3
        dangerNode.texture = radialTexture(diameter: max(w, h),
                                           colors: [.clear, .clear, Palette.danger],
                                           locations: [0, 0.5, 1])
        dangerNode.size = CGSize(width: w, height: h)
        dangerNode.position = viewport.point(bounds.center)
        dangerNode.blendMode = .add
        dangerNode.alpha = 0
    }

    /// Zdi, ostrov a branky se kreslí jednou — nehýbou se.
    ///
    /// Zdi jsou teď tenké a jasné se třemi vrstvami bloomu (široká měkká záře →
    /// užší → ostré jádro). Působí to jako svítící neon, ne jako tlustá čára —
    /// a hlavně zabírají míň místa, jak si přál.
    private func buildStaticGeometry() {
        let path = CGMutablePath()
        for segment in simulation.geometry.walls {
            path.move(to: viewport.point(segment.a))
            path.addLine(to: viewport.point(segment.b))
        }
        for layer in wallLayers(path: path, color: Palette.wall, glow: Palette.wallGlow) {
            wallsNode.addChild(layer)
        }

        if !simulation.geometry.island.isEmpty {
            let islandPath = CGMutablePath()
            if let first = simulation.geometry.island.first {
                islandPath.move(to: viewport.point(first.a))
                for segment in simulation.geometry.island {
                    islandPath.addLine(to: viewport.point(segment.b))
                }
                islandPath.closeSubpath()
            }
            let fill = SKShapeNode(path: islandPath)
            fill.strokeColor = .clear
            fill.fillColor = Palette.island.withAlphaComponent(0.14)
            wallsNode.addChild(fill)
            for layer in wallLayers(path: islandPath, color: Palette.island, glow: Palette.wallGlow) {
                wallsNode.addChild(layer)
            }
        }

        for goal in simulation.geometry.goals {
            let goalPath = CGMutablePath()
            goalPath.move(to: viewport.point(goal.mouth.a))
            goalPath.addLine(to: viewport.point(goal.mouth.b))

            // Sloupky: krátké zuby na koncích ústí směrem do hřiště.
            // Branka se pak čte jako brána, ne jako obyčejná čára ve zdi.
            for endpoint in [goal.mouth.a, goal.mouth.b] {
                goalPath.move(to: viewport.point(endpoint))
                goalPath.addLine(to: viewport.point(endpoint - goal.outward * 1.8))
            }

            // Na sdíleném telefonu jsou „moje" obě branky (sedí u něj oba hráči)
            // a v God View svítí všechny — je to vývojářský pohled na celý stůl.
            let isMine = sharedScreen || viewport.isGodView || goal.ownerIndex == localPlayer
            let node = SKShapeNode(path: goalPath)
            node.strokeColor = isMine ? Palette.goal : Palette.goalDim
            node.lineWidth = viewport.length(0.9)
            node.lineCap = .round
            node.glowWidth = viewport.length(isMine ? 1.0 : 0.3)
            node.blendMode = .add

            // Vlastní branka pomalu „dýchá", ať ji hráč najde očima.
            if isMine {
                node.run(.repeatForever(.sequence([
                    .fadeAlpha(to: 0.65, duration: 0.9),
                    .fadeAlpha(to: 1.0, duration: 0.9)
                ])))
            }

            goalNodes[goal.ownerIndex] = node
            wallsNode.addChild(node)

            buildInkBar(for: goal)
        }
    }

    /// Zásoba inkoustu jako zářivá linka kousek před brankou jejího majitele.
    /// Ubývá od krajů ke středu a při nedostatku zčervená — hráč ji má přesně
    /// tam, kam se při obraně stejně dívá.
    private func buildInkBar(for goal: Goal) {
        let along = goal.outward.perpendicular
        let center = goal.center - goal.outward * 4.5

        let track = SKShapeNode(path: inkBarPath(center: center, along: along, fraction: 1))
        track.strokeColor = SKColor(white: 1, alpha: 0.08)
        track.lineWidth = viewport.length(0.6)
        track.lineCap = .round
        wallsNode.addChild(track)

        let bar = SKShapeNode(path: track.path!)
        bar.strokeColor = Palette.ballGlow
        bar.lineWidth = viewport.length(0.6)
        bar.lineCap = .round
        bar.glowWidth = viewport.length(0.3)
        bar.blendMode = .add
        wallsNode.addChild(bar)

        inkBars[goal.ownerIndex] = bar
        inkBarAnchors[goal.ownerIndex] = (center, along)
    }

    private func inkBarPath(center: Vec2, along: Vec2, fraction: Double) -> CGPath {
        let half = ArenaRules.goalWidth * 0.42 * max(0.02, min(1, fraction))
        let path = CGMutablePath()
        path.move(to: viewport.point(center - along * half))
        path.addLine(to: viewport.point(center + along * half))
        return path
    }

    /// Tři vrstvy jedné zdi: široká měkká záře → užší jasnější → tenké ostré jádro.
    /// Dohromady vypadají jako rozsvícený neon a přitom je čára fyzicky tenká.
    private func wallLayers(path: CGPath, color: SKColor, glow: SKColor) -> [SKShapeNode] {
        let bloom = SKShapeNode(path: path)
        bloom.strokeColor = glow
        bloom.lineWidth = viewport.length(0.85)
        bloom.lineCap = .round
        bloom.lineJoin = .round
        bloom.glowWidth = viewport.length(1.5)
        bloom.blendMode = .add
        bloom.alpha = 0.12

        let halo = SKShapeNode(path: path)
        halo.strokeColor = glow
        halo.lineWidth = viewport.length(0.65)
        halo.lineCap = .round
        halo.lineJoin = .round
        halo.glowWidth = viewport.length(0.6)
        halo.blendMode = .add
        halo.alpha = 0.32

        let core = SKShapeNode(path: path)
        core.strokeColor = color
        core.lineWidth = viewport.length(0.5)
        core.lineCap = .round
        core.lineJoin = .round

        return [bloom, halo, core]
    }

    private func buildBall() {
        let radius = viewport.length(ArenaRules.ballRadius)

        // Měkká zlatá záře kolem — dává kuličce „světlo", které vrhá do okolí.
        let halo = SKShapeNode(circleOfRadius: radius * 1.9)
        halo.fillColor = Palette.ballGlow.withAlphaComponent(0.16)
        halo.strokeColor = .clear
        halo.blendMode = .add
        halo.glowWidth = radius * 0.8
        halo.name = "halo"
        ballNode.addChild(halo)

        // Zářivé jádro z gradientu: bílý střed → teplá zlatá → průhledno.
        let glow = SKSpriteNode(texture: ballGlowTexture(radius: radius),
                                size: CGSize(width: radius * 3.4, height: radius * 3.4))
        glow.blendMode = .add
        glow.name = "glow"
        ballNode.addChild(glow)

        ballNode.path = ballCorePath(radius: radius)
        ballNode.fillColor = Palette.ball
        ballNode.strokeColor = .clear
        ballNode.glowWidth = radius * 0.3
        ballNode.zPosition = 10

        // Odlesk vlevo nahoře — dělá z kolečka „lesklou kuličku".
        let spec = SKShapeNode(circleOfRadius: radius * 0.34)
        spec.fillColor = SKColor(white: 1, alpha: 0.95)
        spec.strokeColor = .clear
        spec.blendMode = .add
        spec.position = CGPoint(x: -radius * 0.32, y: radius * 0.34)
        spec.name = "spec"
        ballNode.addChild(spec)

        // Ohon: vyplněný pruh, co se od kuličky zužuje do špičky (viz renderTrail).
        trailNode.fillColor = Palette.ballGlow
        trailNode.strokeColor = .clear
        trailNode.blendMode = .add
        trailNode.alpha = 0.38

        lastBallRadius = ArenaRules.ballRadius
    }

    private func ballCorePath(radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2),
               transform: nil)
    }

    private func ballGlowTexture(radius: CGFloat) -> SKTexture {
        radialTexture(diameter: radius * 3.4,
                      colors: [Palette.ball, Palette.ballCore, Palette.ballGlow, .clear],
                      locations: [0, 0.24, 0.52, 1])
    }

    /// Překreslí kuličku, když se změnil poloměr (ladicí panel). Levné, běží jen
    /// při skutečné změně, takže je velikost kuličky živá bez restartu.
    private func refreshBallSizeIfNeeded() {
        guard abs(ArenaRules.ballRadius - lastBallRadius) > 0.01 else { return }
        let radius = viewport.length(ArenaRules.ballRadius)
        ballNode.path = ballCorePath(radius: radius)
        if let halo = ballNode.childNode(withName: "halo") as? SKShapeNode {
            halo.path = CGPath(ellipseIn: CGRect(x: -radius * 1.9, y: -radius * 1.9,
                                                 width: radius * 3.8, height: radius * 3.8),
                               transform: nil)
        }
        if let glow = ballNode.childNode(withName: "glow") as? SKSpriteNode {
            glow.texture = ballGlowTexture(radius: radius)
            glow.size = CGSize(width: radius * 3.4, height: radius * 3.4)
        }
        if let spec = ballNode.childNode(withName: "spec") as? SKShapeNode {
            spec.path = CGPath(ellipseIn: CGRect(x: -radius * 0.34, y: -radius * 0.34,
                                                 width: radius * 0.68, height: radius * 0.68),
                               transform: nil)
            spec.position = CGPoint(x: -radius * 0.32, y: radius * 0.34)
        }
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
                goalTap.impactOccurred()
                SoundKit.shared.goal()
                concede(player: owner)
            case .bouncedOffWall(let point, let speed):
                let strength = min(speed / ArenaRules.maxSpeed, 1.4)
                SoundKit.shared.wallTick(strength: Float(min(1, strength)))
                spark(at: point, color: Palette.wall, strength: strength)
            case .bouncedOffStroke(let point, _):
                strokeTap.impactOccurred()
                SoundKit.shared.strokeBounce()
                spark(at: point, color: Palette.bounce, strength: 1)
            case .railed(let point, _):
                strokeTap.impactOccurred()
                SoundKit.shared.railCatch()
                spark(at: point, color: Palette.rail, strength: 0.8)
            case .railLaunched(let point, let speed):
                railTap.impactOccurred()
                SoundKit.shared.railLaunch(speed01: Float(min(1, speed / StrokeRules.railMaxSpeed)))
                spark(at: point, color: Palette.rail, strength: 1.4)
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

        // Zpomalený čas u branky se pozná i očima — kulička se rozzáří a u okrajů
        // narudne. `alarm` je 0 v klidu, 1 když je čas maximálně zpomalený u branky.
        // Jmenovatel hlídá dělení nulou: posuvník umí slow-mo vytáhnout až na 1,0.
        let scale = simulation.timeScale(for: state.ball)
        let denom = 1 - ArenaRules.slowMotionScale
        let alarm: CGFloat = denom > 0.001
            ? CGFloat(max(0, min(1, 1 - (scale - ArenaRules.slowMotionScale) / denom)))
            : 0
        let glow = CGFloat(VisualTuning.glowScale)
        ballNode.glowWidth = viewport.length(ArenaRules.ballRadius) * (0.3 + alarm * 1.2) * glow
        if let halo = ballNode.childNode(withName: "halo") as? SKShapeNode {
            halo.alpha = (0.16 + alarm * 0.26) * glow
        }
        dangerNode.alpha = alarm * 0.35

        // Hudba dýchá s hrou: čím rychlejší kulička nebo blíž gólu, tím hlasitěji.
        let speedNorm = Float(min(1, state.ball.speed / StrokeRules.railMaxSpeed))
        SoundKit.shared.setIntensity(max(Float(alarm), speedNorm))

        renderServe()
        renderTrail()
        renderStrokes()
        renderInk()
    }

    /// Odpočet výhozu: prstenec se stahuje ke kuličce a ta pod ním „tepe".
    /// Kreslí se z čísel stavu (žádné akce), takže je stejný u hosta i klientů.
    private func renderServe() {
        let remaining = state.serveUntil - state.time
        guard remaining > 0 else {
            serveRing.isHidden = true
            ballNode.setScale(1)
            return
        }

        let f = max(0, min(1, remaining / max(0.001, ArenaRules.serveFreezeSeconds)))
        let r = viewport.length(ArenaRules.ballRadius) * (2.2 + 4 * CGFloat(f))
        serveRing.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r),
                                transform: nil)
        serveRing.position = ballNode.position
        serveRing.alpha = 0.12 + 0.5 * (1 - CGFloat(f))
        serveRing.isHidden = false
        ballNode.setScale(1 + 0.10 * sin((1 - f) * .pi * 4))
    }

    /// Překreslí ukazatele inkoustu — jen když se hodnota reálně pohnula.
    private func renderInk() {
        for (owner, bar) in inkBars {
            guard state.ink.indices.contains(owner),
                  let anchor = inkBarAnchors[owner] else { continue }

            let fraction = state.ink[owner].fraction
            if abs(fraction - (lastInkFraction[owner] ?? -1)) > 0.005 {
                bar.path = inkBarPath(center: anchor.center, along: anchor.along,
                                      fraction: fraction)
                lastInkFraction[owner] = fraction
            }

            let flashing = (inkFlashUntil[owner] ?? 0) > state.time
            bar.strokeColor = flashing ? Palette.goal
                            : fraction < 0.25 ? Palette.rail
                            : Palette.ballGlow
        }
    }

    /// Kometí ohon: vyplněný pruh, který je u kuličky nejširší a do ocasu se
    /// zužuje do špičky. Dává pohybu švih a „rychlost" mnohem víc než čára stálé
    /// tloušťky. Aditivně, takže přes tmavou desku svítí.
    private func renderTrail() {
        let maxTrail = max(3, VisualTuning.trailLength)

        // Přeskok přes spáru mezi telefony — ohon začni znovu, ať se netáhne přes mrtvou zónu.
        if let last = trail.last, state.ball.position.distance(to: last) > 40 {
            trail.removeAll()
        }
        trail.append(state.ball.position)
        if trail.count > maxTrail { trail.removeFirst(trail.count - maxTrail) }

        guard trail.count >= 3 else { trailNode.path = nil; return }

        let pts = trail.map { viewport.point($0) }
        let n = pts.count
        let headHalf = viewport.length(ArenaRules.ballRadius * 1.15)

        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for i in 0..<n {
            let prev = pts[max(0, i - 1)]
            let next = pts[min(n - 1, i + 1)]
            let tx = next.x - prev.x, ty = next.y - prev.y
            let len = max(0.0001, hypot(tx, ty))
            let nx = -ty / len, ny = tx / len          // normála k pohybu
            let half = headHalf * CGFloat(i) / CGFloat(n - 1)   // 0 = ocas, max = hlava
            left.append(CGPoint(x: pts[i].x + nx * half, y: pts[i].y + ny * half))
            right.append(CGPoint(x: pts[i].x - nx * half, y: pts[i].y - ny * half))
        }

        let path = CGMutablePath()
        path.move(to: left[0])
        for p in left.dropFirst() { path.addLine(to: p) }
        for p in right.reversed() { path.addLine(to: p) }
        path.closeSubpath()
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
            // Čára, po které kulička právě jede, svítí naplno — je „aktivní".
            let ridden = state.riding?.strokeID == stroke.id
            node.alpha = ridden ? 1 : CGFloat(stroke.remainingLife(at: state.time))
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
        node.lineWidth = viewport.length(1.3)
        node.lineCap = .round
        node.lineJoin = .round
        node.glowWidth = viewport.length(0.8)
        node.blendMode = .add
        node.zPosition = 5

        strokeNodes[stroke.id] = node
        strokesNode.addChild(node)
        return node
    }

    private func spark(at world: Vec2, color: SKColor, strength: CGFloat) {
        let base = viewport.length(ArenaRules.ballRadius)
        let origin = viewport.point(world)

        // Rozpínavý prstenec v místě dotyku — decentní, žádný ohňostroj.
        let ring = SKShapeNode(circleOfRadius: base * 0.5 * strength)
        ring.position = origin
        ring.strokeColor = color
        ring.lineWidth = 1.0
        ring.glowWidth = base * 0.35
        ring.blendMode = .add
        ring.zPosition = 9
        worldNode.addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 2.0 * strength, duration: 0.20),
                    .fadeOut(withDuration: 0.20)]),
            .removeFromParent()
        ]))

        // Tři střepiny, co odletí do stran — náznak nárazu, ne exploze.
        let shards = 3
        for k in 0..<shards {
            let angle = CGFloat(k) / CGFloat(shards) * .pi * 2 + CGFloat.random(in: -0.5...0.5)
            let dir = CGVector(dx: cos(angle), dy: sin(angle))
            let shard = SKShapeNode()
            let p = CGMutablePath()
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: dir.dx * base * 0.7, y: dir.dy * base * 0.7))
            shard.path = p
            shard.position = origin
            shard.strokeColor = color
            shard.lineWidth = 0.9
            shard.lineCap = .round
            shard.glowWidth = base * 0.2
            shard.blendMode = .add
            shard.zPosition = 9
            worldNode.addChild(shard)

            let fly = CGFloat.random(in: 1.2...2.0) * strength
            shard.run(.sequence([
                .group([.move(by: CGVector(dx: dir.dx * base * fly, dy: dir.dy * base * fly),
                              duration: 0.22),
                        .fadeOut(withDuration: 0.22)]),
                .removeFromParent()
            ]))
        }
    }

    private func concede(player index: Int) {
        guard state.lives.indices.contains(index) else { return }
        state.lives[index] = max(0, state.lives[index] - 1)
        onLivesChanged?(state.lives)

        // Comeback: kdo dostal gól, dostane hned kus inkoustu — další výměnu
        // začíná s municí, spirála proher se brzdí.
        if state.ink.indices.contains(index) {
            state.ink[index].grant(StrokeRules.inkCapacity * StrokeRules.comebackInkFraction)
        }

        goalNodes[index]?.run(.sequence([
            .scale(to: 1.6, duration: 0.1),
            .scale(to: 1.0, duration: 0.25)
        ]))

        // Rudý záblesk přes celou scénu — vlastní uzel, ať nekoliduje s alfou
        // viněty, kterou každý snímek přepisuje render().
        let flash = SKSpriteNode(texture: dangerNode.texture, size: dangerNode.size)
        flash.position = dangerNode.position
        flash.blendMode = .add
        flash.zPosition = 60
        flash.alpha = 0.75
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.5), .removeFromParent()]))

        // Krátké zatřesení celým hřištěm — gól je rána, má být cítit i v obraze.
        // Posuny se sčítají na nulu, hřiště skončí přesně tam, kde bylo.
        let a = viewport.length(1.2)
        worldNode.run(.sequence([
            .moveBy(x: 0, y: -a, duration: 0.05),
            .moveBy(x: a * 0.7, y: a * 1.4, duration: 0.06),
            .moveBy(x: -a * 0.7, y: -a * 0.4, duration: 0.09),
        ]))

        // Nové rozehrání ze středu, směrem pryč od toho, kdo dostal gól.
        // Kulička chvíli stojí (výhoz) — oba se nadechnou a přečtou skóre.
        let goal = simulation.geometry.goals.first { $0.ownerIndex == index }
        let away = goal.map { -$0.outward } ?? Vec2(0, 1)

        state.ball = Ball(position: startPosition(),
                          velocity: away * ArenaRules.launchSpeed)
        state.strokes.removeAll()
        state.resetRally()   // síla kuličky zase od klidu
        state.serveUntil = state.time + ArenaRules.serveFreezeSeconds
        trail.removeAll()
    }

    /// Střed hřiště, ale u větrníku posunutý mimo ostrov, ať kulička nezačne v něm.
    private func startPosition() -> Vec2 {
        guard let island = table.island else { return table.bounds.center }
        return table.bounds.center + Vec2(island.width * 0.9, 0)
    }

    // MARK: - Kreslení prstem

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let start = viewport.world(touch.location(in: self))

            let node = SKShapeNode()
            node.strokeColor = SKColor(white: 1, alpha: 0.6)
            node.lineWidth = viewport.length(1.0)
            node.lineCap = .round
            node.lineJoin = .round
            node.glowWidth = viewport.length(0.5)
            node.blendMode = .add
            node.zPosition = 6
            worldNode.addChild(node)

            // U sdílené obrazovky určí vlastníka to, u které branky hráč kreslí.
            activeDraws[ObjectIdentifier(touch)] = DrawInProgress(
                points: [start],
                node: node,
                owner: sharedScreen ? ownerNearest(to: start) : localPlayer
            )
        }
    }

    /// Hráč, k jehož brance má bod nejblíž — čí polovinu pole hráč brání.
    private func ownerNearest(to point: Vec2) -> Int {
        simulation.geometry.goals
            .min { $0.center.distance(to: point) < $1.center.distance(to: point) }?
            .ownerIndex ?? localPlayer
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard var draw = activeDraws[ObjectIdentifier(touch)] else { continue }
            draw.points.append(viewport.world(touch.location(in: self)))

            // Náhled se kreslí syrový, ať prst nemá zpoždění. Uklidí se při dotažení.
            let path = CGMutablePath()
            path.move(to: viewport.point(draw.points[0]))
            for point in draw.points.dropFirst() {
                path.addLine(to: viewport.point(point))
            }
            draw.node.path = path
            activeDraws[ObjectIdentifier(touch)] = draw
        }
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            finishDrawing(for: touch)
        }
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            if let draw = activeDraws.removeValue(forKey: ObjectIdentifier(touch)) {
                draw.node.removeFromParent()
            }
        }
    }

    private func finishDrawing(for touch: UITouch) {
        guard let draw = activeDraws.removeValue(forKey: ObjectIdentifier(touch)) else { return }

        let simplified = StrokeRules.simplify(draw.points)
        guard simplified.count >= 2 else { draw.node.removeFromParent(); return }

        let kind = StrokeRules.classify(points: simplified)
        let stroke = Stroke(id: nextStrokeID,
                            ownerIndex: draw.owner,
                            kind: kind,
                            points: simplified,
                            bornAt: state.time,
                            lifetime: StrokeRules.lifetime)

        guard stroke.length >= StrokeRules.minimumLength else {
            draw.node.removeFromParent()
            return
        }

        // Na inkoust, který hráč nemá, se čára nenakreslí. Tohle je jediná brzda
        // proti zaplevelení pole čárami. Svod stojí 1,5× délky (inkCost).
        // Odmítnutí si náhledový uzel uklidí samo (červené bliknutí).
        guard state.ink.indices.contains(draw.owner),
              state.ink[draw.owner].spend(stroke.inkCost) else {
            refuseDrawing(draw)
            return
        }

        draw.node.removeFromParent()
        nextStrokeID += 1
        state.strokes.append(stroke)
    }

    /// Došel inkoust — tah červeně blikne a rozbliká se i ukazatel u branky,
    /// ať hráč ví, proč se nic nestalo a kde se dívat.
    private func refuseDrawing(_ draw: DrawInProgress) {
        inkFlashUntil[draw.owner] = state.time + 0.6
        draw.node.strokeColor = Palette.goal
        draw.node.run(.sequence([.fadeOut(withDuration: 0.25), .removeFromParent()]))
    }
}
