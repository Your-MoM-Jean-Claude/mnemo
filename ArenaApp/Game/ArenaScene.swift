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
    /// Totem každé branky (sloupy, brána, obětní kruh). Hýbe se a mění šířku
    /// podle odměn od zlatonky — viz `renderGoals()`.
    private var goalTotems: [Int: SKNode] = [:]
    private var strokeNodes: [UInt64: SKShapeNode] = [:]

    /// Zlatonka: malý poletující bod, který dává odměnu.
    private let snitchNode = SKNode()

    /// Stín kuličky na desce. **V pohledu kolmo shora je stín jediná věc,
    /// která prozradí výšku** — bez něj by letící kulička vypadala jen jako
    /// větší kulička. Odsazení stínu i jeho rozostření rostou s výškou,
    /// přesně jak by to udělalo šikmé světlo nad stolem.
    private let ballShadow = SKShapeNode()

    /// Prstenec odpočtu výhozu — stahuje se ke kuličce, než vyletí.
    private let serveRing = SKShapeNode()

    /// Obří číslice v pozadí desky (skóre + inkoust) a ztmavení okrajů.
    private let backgroundNumbers = SKNode()
    private let vignetteNode = SKSpriteNode()
    private var livesLabels: [Int: SKLabelNode] = [:]
    private var inkLabels: [Int: SKLabelNode] = [:]
    private var lastShownLives: [Int] = []

    /// Pálkovací režim: kroužek pod prstem, kterým se odpaluje.
    private var paddleNodes: [ObjectIdentifier: SKShapeNode] = [:]

    /// Kaňky hozené soupeřům přes výhled.
    private var blotNodes: [UInt64: SKNode] = [:]
    private var nextBlotID: UInt64 = 1

    /// Pás s kartami před každým hráčem: uzly karet a jejich zásahové plochy.
    private var cardNodes: [Int: [SabotageCard: SKNode]] = [:]
    private var cardHitAreas: [(player: Int, card: SabotageCard, rect: Rect)] = []


    /// Prak: náhled dráhy (tečkovaná), gumy praku a prstenec nabité kuličky.
    private let aimPathNode = SKShapeNode()
    private let aimBandNode = SKShapeNode()
    private let slingReadyRing = SKShapeNode()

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

    /// Jak dlouho po gólu hra stojí, než se rozehraje. Zmrazení dává gólu váhu.
    private static let goalFreezeSeconds: TimeInterval = 0.55

    /// Do kdy (systémový čas) se nekroká simulace — oslava gólu.
    private var freezeUntil: TimeInterval = 0

    /// Tepání kuličky při výhozu. Vlastní ho `renderServe`, používá
    /// `renderHeight` — jinak by si oba kroky přepisovaly měřítko.
    private var servePulse: CGFloat = 1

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

    /// Čím hráč hraje. Volí se před zápasem; fyzika i renderer jsou stejné.
    public enum ControlMode {
        /// Kreslí čáry: rovná odrazí, oblouk sveze.
        case draw
        /// Odpaluje kuličku prstem jako pálkou.
        case paddle
        /// Prak à la Angry Birds: přidrž, natáhni, zamiř, pusť.
        case sling
        /// Obojí naráz: čáry na obranu, prak na útok. Pozná se podle toho,
        /// kde prst začne — u kuličky prak, jinde čára.
        case combined
    }

    /// Jak blízko kuličky musí prst začít, aby to byl prak a ne čára (mm).
    private static let slingGrabRadius: Double = 18

    private var controlMode: ControlMode = .draw

    /// Poslední poloha každého prstu ve světě — z ní se počítá švih při odpalu.
    private var fingerHistory: [ObjectIdentifier: (point: Vec2, time: TimeInterval)] = [:]

    /// Rozdělané míření prakem. Drží se jen jedno — prak je jeden.
    private struct Aim {
        let touch: ObjectIdentifier
        let player: Int
        let origin: Vec2       // kde prst začal táhnout
        var direction: Vec2    // kam kulička poletí (opak natažení)
        var pull: Double       // jak daleko je natažené (mm)
    }

    private var aim: Aim?

    // MARK: - Hmat

    /// Odrazy a góly jsou cítit do ruky — telefon leží na stole mezi hráči,
    /// takže vibrace slyší/cítí oba. Zdi se vynechávají, bzučely by pořád.
    private let strokeTap = UIImpactFeedbackGenerator(style: .light)
    private let railTap = UIImpactFeedbackGenerator(style: .medium)
    private let goalTap = UIImpactFeedbackGenerator(style: .heavy)

    // MARK: - Vzhled

    private enum Palette {
        // ### Vizuální směr: tekuté sklo, ne neon
        //
        // Neon svítí *sám ze sebe* — proto vypadá lacině, jakmile ho je víc
        // než pár čar. Sklo místo toho **jen odráží a láme světlo, které
        // dopadá odjinud**, a to je celý rozdíl. Prakticky to znamená:
        //
        // - materiál je **bílý s nízkou průhledností**, ne barevný a svítící,
        // - hranu dělá **světlý lem nahoře a tmavý dole** (tak vypadá čočka),
        // - barva je jen **akcent na dvou místech** (branka, kulička),
        // - `blendMode = .add` jen tam, kde má něco opravdu zářit.
        //
        // Barvy jsou proto skoro neutrální; charakter dělá vrstvení a lemy.
        static let background  = SKColor(red: 0.055, green: 0.058, blue: 0.070, alpha: 1)

        // Deska: mléčné sklo, nasvícené od středu.
        static let floorCore   = SKColor(red: 0.120, green: 0.126, blue: 0.145, alpha: 1)
        static let floorEdge   = SKColor(red: 0.072, green: 0.076, blue: 0.090, alpha: 1)

        // Rám ze skla: tělo je průsvitná bílá, lem nahoře světlý (odlesk),
        // dole tmavý (stín) — teprve tím se z plochy stane hmota.
        static let glass       = SKColor(white: 1.00, alpha: 0.085)
        static let glassEdge   = SKColor(white: 1.00, alpha: 0.42)
        static let glassShade  = SKColor(red: 0.02, green: 0.02, blue: 0.03, alpha: 0.55)
        static let wallBody    = SKColor(red: 0.145, green: 0.152, blue: 0.176, alpha: 1)
        static let wallLip     = SKColor(white: 1.00, alpha: 0.30)
        static let wall        = SKColor(white: 1.00, alpha: 0.72)
        static let wallGlow    = SKColor(red: 0.62, green: 0.72, blue: 0.88, alpha: 1)
        static let island      = SKColor(white: 1.00, alpha: 0.55)

        // Kulička: skleněná perla — bílé jádro, teplý lem, ostrý odlesk.
        static let ball        = SKColor(red: 1.00, green: 0.99, blue: 0.97, alpha: 1)
        static let ballCore    = SKColor(red: 1.00, green: 0.94, blue: 0.84, alpha: 1)
        static let ballGlow    = SKColor(red: 1.00, green: 0.82, blue: 0.55, alpha: 1)

        // Nástroje hráče: mléčné sklo s lehkým nádechem, ne barevné neony.
        static let bounce      = SKColor(red: 0.78, green: 0.88, blue: 1.00, alpha: 1)
        static let rail        = SKColor(red: 1.00, green: 0.84, blue: 0.62, alpha: 1)

        // Jediná sytá barva ve scéně — proto branku oko najde okamžitě.
        static let goal        = SKColor(red: 1.00, green: 0.42, blue: 0.46, alpha: 1)
        static let goalDim     = SKColor(white: 1.00, alpha: 0.28)
        static let danger      = SKColor(red: 1.00, green: 0.30, blue: 0.36, alpha: 1)

        static let ink         = SKColor(red: 1.00, green: 0.86, blue: 0.62, alpha: 1)
        static let seam        = SKColor(white: 1, alpha: 0.05)

        /// Zlatonka: jediná chladná zeleň ve scéně — nedá se splést s ničím.
        static let snitch      = SKColor(red: 0.70, green: 1.00, blue: 0.80, alpha: 1)

        /// Hořící kulička při sérii gólů.
        static let streak      = SKColor(red: 1.00, green: 0.58, blue: 0.36, alpha: 1)

        /// Barva hráče (návrh: „každý telefon dostane velké číslo a barvu").
        /// Tlumené, skleněné tóny — sytost drží jen branka, deska dostane
        /// sotva znatelný nádech, podle kterého se pozná, čí je který telefon.
        static let players: [SKColor] = [
            SKColor(red: 1.00, green: 0.45, blue: 0.47, alpha: 1),   // 1 korál
            SKColor(red: 0.45, green: 0.72, blue: 1.00, alpha: 1),   // 2 led
            SKColor(red: 1.00, green: 0.76, blue: 0.36, alpha: 1),   // 3 jantar
            SKColor(red: 0.45, green: 0.92, blue: 0.70, alpha: 1),   // 4 máta
            SKColor(red: 0.76, green: 0.58, blue: 1.00, alpha: 1),   // 5 šeřík
            SKColor(red: 0.40, green: 0.88, blue: 0.92, alpha: 1),   // 6 tyrkys
            SKColor(red: 1.00, green: 0.55, blue: 0.80, alpha: 1),   // 7 růže
            SKColor(red: 0.86, green: 0.84, blue: 0.62, alpha: 1),   // 8 písek
        ]

        static func player(_ index: Int) -> SKColor {
            players[((index % players.count) + players.count) % players.count]
        }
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
        sharedScreen: Bool = false,
        controlMode: ControlMode = .draw
    ) {
        self.table = table
        self.viewport = viewport
        // Zóny = displeje hráčů. Podle nich se dobíjí prak („dokud kulička
        // neopustí tvůj telefon").
        self.simulation = Simulation(geometry: geometry,
                                     goalsAreSolid: sandbox,
                                     zones: table.seats.map(\.screenRect))
        self.state = state
        self.localPlayer = localPlayer
        self.isAuthoritative = isAuthoritative
        self.sharedScreen = sharedScreen
        self.controlMode = controlMode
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

        // Prak: náhled dráhy, gumy a prstenec „máš nabito".
        aimPathNode.strokeColor = SKColor.white.withAlphaComponent(0.55)
        aimPathNode.lineWidth = 1.2
        aimPathNode.lineCap = .round
        aimPathNode.blendMode = .add
        aimPathNode.zPosition = 7
        aimPathNode.isHidden = true
        worldNode.addChild(aimPathNode)

        aimBandNode.lineWidth = viewport.length(0.9)
        aimBandNode.lineCap = .round
        aimBandNode.blendMode = .add
        aimBandNode.zPosition = 8
        aimBandNode.isHidden = true
        worldNode.addChild(aimBandNode)

        slingReadyRing.fillColor = .clear
        slingReadyRing.strokeColor = Palette.bounce.withAlphaComponent(0.6)
        slingReadyRing.lineWidth = 1.1
        slingReadyRing.blendMode = .add
        slingReadyRing.zPosition = 7
        slingReadyRing.isHidden = true
        worldNode.addChild(slingReadyRing)

        buildFloor()
        buildBackgroundNumbers()
        buildStaticGeometry()
        buildBall()
        buildSnitch()
        buildDangerVignette()

        buildCardBands()
        buildVignette()
        addChild(vignetteNode)

        if viewport.isGodView {
            buildPhoneOutlines()
        }
    }

    /// Hrací deska — **zapuštěná plocha**, ne čára ve tmě.
    ///
    /// Tři vrstvy dělají hloubku: nasvícení od středu (gradient), zatmavení
    /// u okrajů (jako by světlo nedosáhlo do rohů) a vlasová světlá linka
    /// na horní hraně zapuštění. Odtud pochází dojem, že je aréna vyfrézovaná
    /// do desky, a ne nakreslená.
    private func buildFloor() {
        let bounds = simulation.geometry.bounds
        let originPt = viewport.point(bounds.origin)
        let w = viewport.length(bounds.width)
        let h = viewport.length(bounds.height)
        let rect = CGRect(x: originPt.x, y: originPt.y, width: w, height: h)
        let radius = viewport.length(4)

        let crop = SKCropNode()
        let mask = SKShapeNode(rect: rect, cornerRadius: radius)
        mask.fillColor = .white
        mask.strokeColor = .clear
        crop.maskNode = mask
        floorNode.addChild(crop)

        // Nasvícení od středu — plocha „žije" i když se nic nehýbe.
        let tex = radialTexture(diameter: max(w, h) * 1.25,
                                colors: [Palette.floorCore, Palette.floorCore, Palette.floorEdge],
                                locations: [0, 0.35, 1])
        let floor = SKSpriteNode(texture: tex,
                                 size: CGSize(width: w * 1.25, height: h * 1.25))
        floor.position = CGPoint(x: rect.midX, y: rect.midY)
        crop.addChild(floor)

        // Nádech barvy hráče na jeho displeji — měkké světlo zpod skla,
        // nejsilnější u jeho okraje stolu. Jen identita, ne výzdoba:
        // alfa je nízko, aby kulička zůstala nejjasnější věcí na desce.
        for seat in table.seats {
            let screen = seat.screenRect
            let span = max(screen.width, screen.height)
            let tint = Palette.player(seat.index)
            let glowSize = viewport.length(span * 1.15)
            let wash = SKSpriteNode(texture: radialTexture(
                diameter: glowSize,
                colors: [tint.withAlphaComponent(0.55), tint.withAlphaComponent(0.12), .clear],
                locations: [0, 0.45, 1]))
            wash.size = CGSize(width: glowSize, height: glowSize)
            let anchor = screen.center + seat.seatDirection * (min(screen.width, screen.height) * 0.35)
            wash.position = viewport.point(anchor)
            wash.alpha = 0.10
            wash.blendMode = .add
            wash.zPosition = 0.5
            crop.addChild(wash)
        }

        backgroundNumbers.zPosition = 1
        crop.addChild(backgroundNumbers)

        // Vnitřní stín u hran: světlo do rohů nedosáhne.
        let innerShadow = SKShapeNode(rect: rect.insetBy(dx: viewport.length(0.6),
                                                         dy: viewport.length(0.6)),
                                      cornerRadius: radius)
        innerShadow.fillColor = .clear
        innerShadow.strokeColor = SKColor.black.withAlphaComponent(0.55)
        innerShadow.lineWidth = viewport.length(3.5)
        innerShadow.zPosition = 2
        crop.addChild(innerShadow)

        // Skleněný lem desky: světlá linka nahoře, tmavá pod ní. Právě tenhle
        // pár dělá dojem tloušťky — u tekutého skla je hrana všechno.
        let lipShade = SKShapeNode(rect: rect.offsetBy(dx: 0, dy: -1),
                                   cornerRadius: radius)
        lipShade.fillColor = .clear
        lipShade.strokeColor = Palette.glassShade
        lipShade.lineWidth = 1.6
        lipShade.zPosition = 3
        floorNode.addChild(lipShade)

        let lip = SKShapeNode(rect: rect, cornerRadius: radius)
        lip.fillColor = .clear
        lip.strokeColor = Palette.wallLip
        lip.lineWidth = 1.0
        lip.zPosition = 4
        floorNode.addChild(lip)
    }

    /// Obří číslice v pozadí desky: skóre a zásoba inkoustu, každá otočená
    /// ke svému hráči. Typografie jako součást hřiště — hráč vidí, jak na tom
    /// je, aniž by kamkoli koukal. Vzor: Threes / Two Dots.
    private func buildBackgroundNumbers() {
        for player in state.lives.indices {
            // **Kotvou je hráčův displej, ne zlomek arény.** Dřív se číslo
            // sázelo na `bounds.center + outward * (výška × 0,22)`, což je
            // s telefonem zarovnané jen náhodou — v God View, kde jsou obrysy
            // telefonů vidět, to bilo do očí. Střed sedadla sedí vždycky
            // a funguje i pro větrník a kříž.
            guard let seat = table.seats.first(where: { $0.index == player }) else { continue }
            let screen = seat.screenRect
            let outward = seat.seatDirection
            let rotation = labelRotation(for: outward)

            // Delší strana displeje po natočení — podle ní se škáluje písmo,
            // ať je číslo stejně velké na mini i na Pro Maxu.
            let span = min(screen.width, screen.height)

            let lives = SKLabelNode(text: "\(state.lives[player])")
            lives.fontName = "AvenirNext-Heavy"
            lives.fontSize = viewport.length(span * 0.62)
            lives.fontColor = SKColor.white
            lives.alpha = 0.06
            lives.horizontalAlignmentMode = .center
            lives.verticalAlignmentMode = .center
            lives.position = viewport.point(screen.center)
            lives.zRotation = rotation
            backgroundNumbers.addChild(lives)
            livesLabels[player] = lives

            // Inkoust sedí pod číslem, směrem k hráči (tedy ven ze hřiště).
            let ink = SKLabelNode(text: "100")
            ink.fontName = "AvenirNext-DemiBold"
            ink.fontSize = viewport.length(span * 0.16)
            ink.fontColor = Palette.ink
            ink.alpha = 0.20
            ink.horizontalAlignmentMode = .center
            ink.verticalAlignmentMode = .center
            ink.position = viewport.point(screen.center + outward * (span * 0.42))
            ink.zRotation = rotation
            backgroundNumbers.addChild(ink)
            inkLabels[player] = ink

            // Číslo hráče v jeho barvě, nad životy (směrem do středu stolu).
            // Podle něj hráči pokládají telefony podle schématu.
            let tag = SKLabelNode(text: "HRÁČ \(player + 1)")
            tag.fontName = "AvenirNext-Bold"
            tag.fontSize = viewport.length(span * 0.11)
            tag.fontColor = Palette.player(player)
            tag.alpha = 0.42
            tag.horizontalAlignmentMode = .center
            tag.verticalAlignmentMode = .center
            tag.position = viewport.point(screen.center - outward * (span * 0.40))
            tag.zRotation = rotation
            backgroundNumbers.addChild(tag)
        }
    }

    /// O kolik otočit text, aby ho hráč u téhle hrany četl zpříma.
    private func labelRotation(for outward: Vec2) -> CGFloat {
        if abs(outward.x) > abs(outward.y) {
            return outward.x > 0 ? -.pi / 2 : .pi / 2
        }
        return outward.y > 0 ? .pi : 0
    }

    /// Ztmavení okrajů obrazovky. Drží oko uprostřed a dává scéně „objektiv".
    private func buildVignette() {
        let w = size.width * 1.4
        let h = size.height * 1.4
        vignetteNode.texture = radialTexture(diameter: max(w, h),
                                             colors: [.clear, .clear, SKColor.black],
                                             locations: [0, 0.42, 1])
        vignetteNode.size = CGSize(width: w, height: h)
        vignetteNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        vignetteNode.alpha = 0.55
        vignetteNode.zPosition = 40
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
        buildWallBody(segments: simulation.geometry.walls, color: Palette.wallBody)

        // Vnitřní hrana rámu — tenká světlá linka, kde se láme světlo.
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
            fill.fillColor = Palette.wallBody
            wallsNode.addChild(fill)
            for layer in wallLayers(path: islandPath, color: Palette.island, glow: Palette.wallGlow) {
                wallsNode.addChild(layer)
            }
        }

        for goal in simulation.geometry.goals {
            buildGoal(goal)
            buildInkBar(for: goal)
        }
    }

    /// Tělo rámu: každý úsek zdi se vytáhne **ven** z hřiště na plochu.
    /// Tohle je ten rozdíl mezi „čáry ve tmě" a „aréna vyfrézovaná do desky" —
    /// zeď má tělo, které něco zastiňuje, ne jen svítící obrys.
    ///
    /// Každý úsek je vlastní čtyřúhelník (vlastní uzel): překryvy se v plné
    /// výplni neprojeví a nezáleží na orientaci, takže odpadá řešení dírek
    /// v samoprotínající cestě.
    private func buildWallBody(segments: [Segment], color: SKColor) {
        let center = simulation.geometry.bounds.center
        let thickness = 14.0   // mm ven; přesah za desku schová pozadí

        for segment in segments {
            // Ven = ta kolmice úsečky, která míří pryč od středu hřiště.
            var outward = segment.normal
            if outward.dot(center - (segment.a + segment.b) / 2) > 0 {
                outward = -outward
            }

            let quad = CGMutablePath()
            quad.move(to: viewport.point(segment.a))
            quad.addLine(to: viewport.point(segment.b))
            quad.addLine(to: viewport.point(segment.b + outward * thickness))
            quad.addLine(to: viewport.point(segment.a + outward * thickness))
            quad.closeSubpath()

            // Sklo: tělo je průsvitné a pod ním prosvítá tmavší podklad,
            // takže rám působí jako hmota položená na desce, ne jako nátěr.
            let body = SKShapeNode(path: quad)
            body.fillColor = color
            body.strokeColor = color      // zacelí vlasové mezery mezi úseky
            body.lineWidth = 0.5
            body.zPosition = -1
            wallsNode.addChild(body)

            let sheet = SKShapeNode(path: quad)
            sheet.fillColor = Palette.glass
            sheet.strokeColor = .clear
            sheet.zPosition = -0.5
            wallsNode.addChild(sheet)
        }
    }

    /// Branka = **díra v rámu**, ze které dýchá barva. Žádná čára přes ústí:
    /// právě ta dělala z branky „další zeď". Kreslí se jen dva sloupky na
    /// koncích a světlo vytékající z otvoru ven.
    private func buildGoal(_ goal: Goal) {
        // Na sdíleném telefonu jsou „moje" obě branky (sedí u něj oba hráči)
        // a v God View svítí všechny — je to vývojářský pohled na celý stůl.
        let isMine = sharedScreen || viewport.isGodView || goal.ownerIndex == localPlayer
        // Branka nese barvu svého hráče — cizí jen tlumeně, ať oko najde svou.
        let ownerColor = Palette.player(goal.ownerIndex)
        let color = isMine ? ownerColor : ownerColor.withAlphaComponent(0.45)

        // Celý totem visí v jednom uzlu: **odměny od zlatonky s brankou hýbou
        // a mění jí šířku**, takže `renderGoals()` mu každý snímek přenastaví
        // polohu i měřítko. Uvnitř se proto počítá v lokálních souřadnicích,
        // kde osa X vede podél zdi a osa Y do hřiště.
        let totem = SKNode()
        totem.zPosition = 2
        // Lokální osa +Y musí mířit **do hřiště** (tedy proti `outward`),
        // aby sloupy stály na desce a ne za hranou stolu.
        totem.zRotation = atan2(CGFloat(goal.outward.x), CGFloat(-goal.outward.y))
        wallsNode.addChild(totem)

        let width = viewport.length(ArenaRules.goalWidth)

        // Světelná brána mezi sloupy — z otvoru dýchá barva.
        let gate = SKSpriteNode(texture: radialTexture(
            diameter: width * 2.2,
            colors: [color.withAlphaComponent(0.62), color.withAlphaComponent(0.18), .clear],
            locations: [0, 0.42, 1]))
        gate.size = CGSize(width: width * 2.2, height: width * 2.2)
        gate.blendMode = .add
        gate.alpha = isMine ? 0.95 : 0.45
        gate.zPosition = -1
        gate.name = "gate"
        totem.addChild(gate)

        // Obětní kruh na zemi před branou — zároveň ochranné pásmo kreslení.
        let ring = SKShapeNode(circleOfRadius: viewport.length(ArenaRules.noDrawRadius))
        ring.fillColor = color.withAlphaComponent(0.04)
        ring.strokeColor = color.withAlphaComponent(0.20)
        ring.lineWidth = 1
        ring.zPosition = -2
        ring.name = "ring"
        totem.addChild(ring)

        // Dva vytesané sloupy: tělo, ryté zářezy, hlavice s okem. Teprve tím
        // se z čárky stane totem, ke kterému se hraje.
        for side in [-1.0, 1.0] {
            let pillar = SKNode()
            pillar.position = CGPoint(x: width / 2 * CGFloat(side), y: 0)
            pillar.name = "pillar"
            totem.addChild(pillar)

            let bodyWidth = viewport.length(2.4)
            let bodyHeight = viewport.length(8)

            let body = SKShapeNode(rect: CGRect(x: -bodyWidth / 2, y: -bodyHeight * 0.12,
                                                width: bodyWidth, height: bodyHeight),
                                   cornerRadius: bodyWidth * 0.3)
            body.fillColor = Palette.wallBody
            body.strokeColor = color.withAlphaComponent(0.7)
            body.lineWidth = 1
            pillar.addChild(body)

            let carvings = CGMutablePath()
            for step in 1...3 {
                let y = bodyHeight * (0.08 + 0.19 * CGFloat(step))
                carvings.move(to: CGPoint(x: -bodyWidth * 0.3, y: y))
                carvings.addLine(to: CGPoint(x: bodyWidth * 0.3, y: y))
            }
            let notches = SKShapeNode(path: carvings)
            notches.strokeColor = color.withAlphaComponent(0.5)
            notches.lineWidth = 0.8
            notches.blendMode = .add
            pillar.addChild(notches)

            // Hlavice: kosočtverec s okem — modla nad sloupem.
            let crownSize = bodyWidth * 0.9
            let crownY = bodyHeight * 0.78
            let crown = CGMutablePath()
            crown.move(to: CGPoint(x: 0, y: crownY + crownSize))
            crown.addLine(to: CGPoint(x: crownSize, y: crownY))
            crown.addLine(to: CGPoint(x: 0, y: crownY - crownSize))
            crown.addLine(to: CGPoint(x: -crownSize, y: crownY))
            crown.closeSubpath()

            let head = SKShapeNode(path: crown)
            head.fillColor = color.withAlphaComponent(0.8)
            head.strokeColor = color
            head.lineWidth = 1
            head.glowWidth = viewport.length(isMine ? 0.6 : 0.2)
            head.blendMode = .add
            pillar.addChild(head)

            let eye = SKShapeNode(circleOfRadius: crownSize * 0.26)
            eye.fillColor = SKColor.white.withAlphaComponent(0.85)
            eye.strokeColor = .clear
            eye.blendMode = .add
            eye.position = CGPoint(x: 0, y: crownY)
            pillar.addChild(eye)
        }

        // Vlastní branka pomalu „dýchá", ať ji hráč najde očima.
        if isMine {
            gate.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.55, duration: 1.2),
                .fadeAlpha(to: 0.95, duration: 1.2)
            ])))
        }

        goalTotems[goal.ownerIndex] = totem
    }

    /// Přesune a přeškáluje totemy podle toho, kde branky právě jsou.
    /// Odměna od zlatonky s nimi hýbe i je rozšiřuje — a hráč to musí vidět.
    private func renderGoals() {
        for (goal, mouth) in simulation.currentGoals(state) {
            guard let totem = goalTotems[goal.ownerIndex] else { continue }
            let center = (mouth.a + mouth.b) / 2
            totem.position = viewport.point(center)

            // Sloupy odjedou od sebe podle skutečné šířky vrat.
            let scale = CGFloat(mouth.length / ArenaRules.goalWidth)
            for child in totem.children where child.name == "pillar" {
                let side: CGFloat = child.position.x < 0 ? -1 : 1
                child.position = CGPoint(
                    x: side * viewport.length(ArenaRules.goalWidth) / 2 * scale,
                    y: child.position.y)
            }
            if let gate = totem.childNode(withName: "gate") as? SKSpriteNode {
                gate.xScale = scale
            }
        }
    }

    /// Zlatonka: jádro s očima, kolem něj tepající svatozář. Vlastní uzel,
    /// protože poletuje po vlastní dráze a musí být vidět i přes totem.
    private func buildSnitch() {
        let radius = viewport.length(ArenaRules.snitchRadius)

        let halo = SKShapeNode(circleOfRadius: radius * 2.6)
        halo.fillColor = Palette.snitch.withAlphaComponent(0.20)
        halo.strokeColor = .clear
        halo.blendMode = .add
        halo.run(.repeatForever(.sequence([
            .group([.scale(to: 1.25, duration: 0.5), .fadeAlpha(to: 0.5, duration: 0.5)]),
            .group([.scale(to: 1.0, duration: 0.5), .fadeAlpha(to: 1.0, duration: 0.5)])
        ])))
        snitchNode.addChild(halo)

        let core = SKShapeNode(circleOfRadius: radius)
        core.fillColor = Palette.snitch
        core.strokeColor = SKColor.white.withAlphaComponent(0.9)
        core.lineWidth = 0.8
        core.glowWidth = radius * 1.2
        core.blendMode = .add
        snitchNode.addChild(core)

        // Křidélka: dva obloučky po stranách, které se třepetají.
        for side in [-1.0, 1.0] {
            let wing = CGMutablePath()
            wing.move(to: .zero)
            wing.addQuadCurve(to: CGPoint(x: radius * 2.4 * CGFloat(side), y: 0),
                              control: CGPoint(x: radius * 1.2 * CGFloat(side), y: radius * 1.6))
            let node = SKShapeNode(path: wing)
            node.strokeColor = Palette.snitch.withAlphaComponent(0.85)
            node.lineWidth = 1
            node.blendMode = .add
            node.run(.repeatForever(.sequence([
                .scaleY(to: 0.35, duration: 0.09),
                .scaleY(to: 1.0, duration: 0.09)
            ])))
            snitchNode.addChild(node)
        }

        snitchNode.zPosition = 11
        snitchNode.isHidden = true
        worldNode.addChild(snitchNode)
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
        // Hrana skla, ne neon: **tmavý stín kousek pod hranou** a nad ním
        // **tenký světlý lem**. Ten posun o zlomek milimetru je celý trik —
        // oko z něj přečte tloušťku a lom světla, aniž by cokoli svítilo.
        let shade = SKShapeNode(path: path)
        shade.strokeColor = Palette.glassShade
        shade.lineWidth = viewport.length(0.9)
        shade.lineCap = .round
        shade.lineJoin = .round
        shade.position = CGPoint(x: 0, y: -viewport.length(0.5))

        let edge = SKShapeNode(path: path)
        edge.strokeColor = Palette.glassEdge
        edge.lineWidth = viewport.length(0.45)
        edge.lineCap = .round
        edge.lineJoin = .round

        // Jediná svítící vrstva, velmi slabá — sklo se lehce třpytí,
        // ale nesvítí samo od sebe.
        let sheen = SKShapeNode(path: path)
        sheen.strokeColor = glow
        sheen.lineWidth = viewport.length(0.25)
        sheen.lineCap = .round
        sheen.lineJoin = .round
        sheen.glowWidth = viewport.length(0.5)
        sheen.blendMode = .add
        sheen.alpha = 0.22

        return [shade, edge, sheen]
    }

    private func buildBall() {
        let radius = viewport.length(ArenaRules.ballRadius)

        // Stín leží pod vším ostatním, ale nad podlahou.
        ballShadow.path = CGPath(ellipseIn: CGRect(x: -radius, y: -radius,
                                                   width: radius * 2, height: radius * 2),
                                 transform: nil)
        ballShadow.fillColor = SKColor.black.withAlphaComponent(0.55)
        ballShadow.strokeColor = .clear
        ballShadow.zPosition = 4
        worldNode.addChild(ballShadow)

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
            label.fontColor = Palette.player(seat.index).withAlphaComponent(0.35)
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

        // Oslava gólu: hra na okamžik stojí, ale renderer běží dál (střepy
        // musí doletět).
        if currentTime < freezeUntil {
            render()
            return
        }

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
                celebrateGoal(against: owner)
            case .snitchAppeared(let at):
                SoundKit.shared.railCatch()
                spark(at: at, color: Palette.snitch, strength: 1.2)
            case .snitchCaught(_, let reward, let at):
                goalTap.impactOccurred()
                SoundKit.shared.railLaunch(speed01: 1)
                for _ in 0..<3 {
                    spark(at: at, color: Palette.snitch, strength: 1.6)
                }
                announce(reward.headline, color: Palette.snitch,
                         size: 0.055, hold: 1.1)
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
            case .cardPlayed(_, let card, let target):
                goalTap.impactOccurred()
                SoundKit.shared.railLaunch(speed01: 0.8)
                // Kaňka se jen nabila do ruky — ohlásí se až dopadem.
                if target != nil {
                    announce(card.title, color: Palette.goal, size: 0.075, hold: 0.9)
                }
            case .sabotageEnded:
                break
            case .landed(let point, let impact):
                // Dopad na desku: prstenec prachu tím větší, čím tvrdší dopad.
                let strength = CGFloat(min(1.3, impact / ArenaRules.railLaunchLift))
                guard strength > 0.25 else { break }
                strokeTap.impactOccurred()
                SoundKit.shared.wallTick(strength: Float(strength))
                spark(at: point, color: Palette.wall, strength: strength)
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
        renderHeight()      // až po výhozu: měřítko kuličky vlastní tenhle krok
        renderTrail()
        renderStrokes()
        renderInk()
        renderBackgroundNumbers()
        renderAim()
        renderGoals()
        renderSnitch()
        renderStreak()
        renderBlots()
        renderCards()
    }

    /// Výška kuličky v pohledu shora: kulička se zvětší (je blíž oku) a její
    /// stín se od ní odsune, zvětší a rozostří. Tyhle dvě věci dohromady jsou
    /// jediné, co divákovi kolmo shora prozradí, že je kulička ve vzduchu —
    /// a fungují stejně dobře na jednom telefonu jako na čtyřech.
    private func renderHeight() {
        let radius = viewport.length(ArenaRules.ballRadius)
        // Normalizovaná výška: 0 na desce, 1 ve vrcholu typického oblouku.
        let peak = ArenaRules.railLaunchLift * ArenaRules.railLaunchLift
            / (2 * ArenaRules.gravity)
        let height = CGFloat(max(0, min(1, state.ball.z / max(1, peak))))

        // Kulička nahoře je blíž oku → větší. Tepání výhozu se přinásobí.
        let lift = (1 + 0.42 * height) * servePulse
        ballNode.xScale = lift
        ballNode.yScale = lift

        // Stín zůstává na desce, uhýbá od kuličky a bledne.
        ballShadow.position = CGPoint(
            x: ballNode.position.x + radius * 1.5 * height,
            y: ballNode.position.y - radius * 1.5 * height)
        let spread = 1 + 0.9 * height
        ballShadow.xScale = spread
        ballShadow.yScale = spread
        ballShadow.alpha = 0.55 - 0.3 * height
        ballShadow.isHidden = ballNode.isHidden
    }

    // MARK: - Pás se škodicími kartami

    /// Postaví před každého hráče pruh s kartami. Leží na **jeho** displeji
    /// (na soupeřův nikdo nedosáhne) a hrací plocha je o něj menší.
    private func buildCardBands() {
        for seat in table.seats {
            let band = table.cardBand(for: seat)
            let rotation = labelRotation(for: seat.seatDirection)

            // Podklad pásu — matné sklo, ať je jasné, že se tam nehraje.
            let rect = worldRect(band)
            let plate = SKShapeNode(rect: rect, cornerRadius: viewport.length(2))
            plate.fillColor = SKColor(white: 1, alpha: 0.035)
            plate.strokeColor = SKColor(white: 1, alpha: 0.10)
            plate.lineWidth = 1
            plate.zPosition = 20
            worldNode.addChild(plate)

            var nodes: [SabotageCard: SKNode] = [:]
            let cards = SabotageCard.allCases
            let along = seat.seatDirection.perpendicular

            for (index, card) in cards.enumerated() {
                // Karty se rozloží podél pásu; střed pásu je střed nabídky.
                let offset = (Double(index) - Double(cards.count - 1) / 2)
                    * (bandSpan(band, along: along) / Double(cards.count))
                let center = band.center + along * offset

                let node = makeCardNode(card, rotation: rotation)
                node.position = viewport.point(center)
                node.zPosition = 21
                worldNode.addChild(node)
                nodes[card] = node

                // Zásahová plocha pro dotek — počítá se ve světě, takže sedí
                // i na otočeném telefonu.
                let size = bandSpan(band, along: along) / Double(cards.count)
                cardHitAreas.append((seat.index, card,
                                     Rect(centeredAt: center,
                                          size: Vec2(abs(along.x) > abs(along.y) ? size : ArenaRules.cardBandDepth,
                                                     abs(along.x) > abs(along.y) ? ArenaRules.cardBandDepth : size))))
            }
            cardNodes[seat.index] = nodes
        }
    }

    /// Délka pásu podél jeho delší osy.
    private func bandSpan(_ band: Rect, along: Vec2) -> Double {
        abs(along.x) > abs(along.y) ? band.width : band.height
    }

    private func worldRect(_ rect: Rect) -> CGRect {
        let origin = viewport.point(rect.origin)
        return CGRect(x: origin.x, y: origin.y,
                      width: viewport.length(rect.width),
                      height: viewport.length(rect.height))
    }

    /// Jedna karta: rámeček, název a proužek nabití.
    private func makeCardNode(_ card: SabotageCard, rotation: CGFloat) -> SKNode {
        let node = SKNode()
        node.zRotation = rotation

        let width = viewport.length(ArenaRules.cardBandDepth * 0.78)
        let height = viewport.length(ArenaRules.cardBandDepth * 0.62)

        let frame = SKShapeNode(rect: CGRect(x: -width / 2, y: -height / 2,
                                             width: width, height: height),
                                cornerRadius: height * 0.22)
        frame.fillColor = SKColor(white: 1, alpha: 0.05)
        frame.strokeColor = SKColor(white: 1, alpha: 0.18)
        frame.lineWidth = 1
        frame.name = "frame"
        node.addChild(frame)

        let title = SKLabelNode(text: card.title)
        title.fontName = "AvenirNext-Bold"
        title.fontSize = height * 0.34
        title.fontColor = SKColor(white: 1, alpha: 0.75)
        title.horizontalAlignmentMode = .center
        title.verticalAlignmentMode = .center
        title.position = CGPoint(x: 0, y: height * 0.12)
        node.addChild(title)

        // Proužek nabití pod názvem — plní se, jak roste přebytek inkoustu.
        let barWidth = width * 0.72
        let track = SKShapeNode(rect: CGRect(x: -barWidth / 2, y: -height * 0.3,
                                             width: barWidth, height: height * 0.1),
                                cornerRadius: height * 0.05)
        track.fillColor = SKColor(white: 1, alpha: 0.08)
        track.strokeColor = .clear
        node.addChild(track)

        let fill = SKShapeNode(rect: CGRect(x: -barWidth / 2, y: -height * 0.3,
                                            width: barWidth, height: height * 0.1),
                               cornerRadius: height * 0.05)
        fill.fillColor = Palette.ink
        fill.strokeColor = .clear
        fill.name = "charge"
        fill.xScale = 0
        node.addChild(fill)

        return node
    }

    /// Karty žijí: proužek ukazuje nabití, vybraná karta svítí, nedostupná
    /// je zašlá. Hráč tak vidí, na co má, aniž by cokoli četl.
    private func renderCards() {
        for (player, cards) in cardNodes {
            guard state.cardCharge.indices.contains(player) else { continue }
            let charge = state.cardCharge[player]
            let selected = state.selectedCard[player]

            for (card, node) in cards {
                let ready = charge >= card.cost
                if let fill = node.childNode(withName: "charge") as? SKShapeNode {
                    fill.xScale = CGFloat(min(1, charge / card.cost))
                    fill.fillColor = ready ? Palette.snitch : Palette.ink
                }
                if let frame = node.childNode(withName: "frame") as? SKShapeNode {
                    frame.strokeColor = selected == card
                        ? Palette.goal
                        : SKColor(white: 1, alpha: ready ? 0.35 : 0.15)
                    frame.lineWidth = selected == card ? 2 : 1
                    frame.fillColor = SKColor(white: 1, alpha: selected == card ? 0.12 : 0.05)
                }
                node.alpha = ready ? 1 : 0.55
            }
        }
    }

    /// Klepnutí do pásu vybere kartu. Vybrat jde jen jedna — nabitých může
    /// být klidně všech pět, ale vystřelí ta zvolená.
    private func trySelectCard(_ touch: UITouch) -> Bool {
        let point = viewport.world(touch.location(in: self))
        guard let hit = cardHitAreas.first(where: { $0.rect.contains(point) }) else {
            return false
        }
        guard state.selectedCard.indices.contains(hit.player) else { return false }

        // Druhé klepnutí na tutéž kartu ji odznačí.
        state.selectedCard[hit.player] = state.selectedCard[hit.player] == hit.card
            ? nil
            : hit.card
        strokeTap.impactOccurred()
        return true
    }

    /// Kaňky: nepravidelné cákance, které soupeři zakryjí výhled a pak stečou.
    /// Vlastní kaňky se házejícímu **nekreslí** — škodit má soupeři, ne sobě.
    private func renderBlots() {
        let live = Set(state.blots.map(\.id))
        for (id, node) in blotNodes where !live.contains(id) {
            node.removeFromParent()
            blotNodes[id] = nil
        }

        for blot in state.blots {
            let node = blotNodes[blot.id] ?? makeBlotNode(blot)
            let life = CGFloat(blot.remainingLife(at: state.time))
            // Stéká: ke konci života se protáhne dolů a vybledne.
            node.alpha = min(1, life * 1.6)
            node.yScale = 1 + (1 - life) * 0.35
        }
    }

    private func makeBlotNode(_ blot: Blot) -> SKNode {
        let node = SKNode()
        node.position = viewport.point(blot.position)
        node.zPosition = 30      // nad hrou, pod hláškami
        node.alpha = 0

        // Vlastní kaňku hráč nevidí — jinak by si škodil sám.
        if !viewport.isGodView, blot.thrownBy == localPlayer {
            node.isHidden = true
        }

        var rng = DeterministicRandom(seed: blot.seed)
        let radius = viewport.length(blot.radius)

        // Hlavní klika plus pár odstřiknutých kapek — nepravidelnost dělá
        // z kolečka cákanec.
        let main = SKShapeNode(circleOfRadius: radius)
        main.fillColor = SKColor(red: 0.02, green: 0.02, blue: 0.04, alpha: 0.93)
        main.strokeColor = .clear
        node.addChild(main)

        for _ in 0..<7 {
            let angle = rng.double(in: 0...(2 * Double.pi))
            let distance = rng.double(in: 0.45...1.15) * Double(radius)
            let size = rng.double(in: 0.22...0.55) * Double(radius)
            let drop = SKShapeNode(circleOfRadius: CGFloat(size))
            drop.fillColor = main.fillColor
            drop.strokeColor = .clear
            drop.position = CGPoint(x: CGFloat(cos(angle) * distance),
                                    y: CGFloat(sin(angle) * distance))
            node.addChild(drop)
        }

        // Skleněný lesk na kaňce, ať sedí do zbytku vzhledu.
        let sheen = SKShapeNode(circleOfRadius: radius * 0.55)
        sheen.fillColor = SKColor(white: 1, alpha: 0.07)
        sheen.strokeColor = .clear
        sheen.position = CGPoint(x: -radius * 0.25, y: radius * 0.3)
        node.addChild(sheen)

        node.run(.fadeIn(withDuration: 0.12))
        blotNodes[blot.id] = node
        worldNode.addChild(node)
        return node
    }

    /// Zlatonka poletuje po dráze, kterou počítá jádro — renderer ji jen
    /// posadí na místo a natočí po směru letu.
    private func renderSnitch() {
        guard state.snitch.isAlive else {
            snitchNode.isHidden = true
            return
        }

        let bounds = simulation.geometry.bounds
        let now = state.snitch.position(at: state.time, in: bounds)
        let ahead = state.snitch.position(at: state.time + 0.05, in: bounds)

        snitchNode.position = viewport.point(now)
        let motion = ahead - now
        if motion.length > 1e-6 {
            snitchNode.zRotation = atan2(CGFloat(motion.y), CGFloat(motion.x))
        }
        snitchNode.isHidden = false
    }

    /// Série gólů: kulička hoří. Barva a ohon se přelijí do ohnivé, ať je
    /// z druhé strany stolu jasné, že soupeř jede.
    private func renderStreak() {
        let burning = state.streakCount >= ArenaRules.streakThreshold
        let color = burning ? Palette.streak : Palette.ballGlow
        trailNode.fillColor = color
        trailNode.alpha = burning ? 0.55 : 0.38
        if let halo = ballNode.childNode(withName: "halo") as? SKShapeNode {
            halo.fillColor = color.withAlphaComponent(burning ? 0.28 : 0.16)
        }
    }

    /// Obří číslice v pozadí: skóre a inkoust v procentech. Přepisuje se jen
    /// při skutečné změně — `SKLabelNode` si při každém `text =` přestavuje
    /// texturu, což by každý snímek bylo zbytečně drahé.
    private func renderBackgroundNumbers() {
        if lastShownLives != state.lives {
            for (player, label) in livesLabels where state.lives.indices.contains(player) {
                label.text = "\(state.lives[player])"
            }
            lastShownLives = state.lives
        }

        for (player, label) in inkLabels where state.ink.indices.contains(player) {
            let percent = Int((state.ink[player].fraction * 100).rounded())
            if label.text != "\(percent)" {
                label.text = "\(percent)"
            }
        }
    }

    /// Odpočet výhozu: prstenec se stahuje ke kuličce a ta pod ním „tepe".
    /// Kreslí se z čísel stavu (žádné akce), takže je stejný u hosta i klientů.
    private func renderServe() {
        let remaining = state.serveUntil - state.time
        guard remaining > 0 else {
            serveRing.isHidden = true
            servePulse = 1
            return
        }

        let f = max(0, min(1, remaining / max(0.001, ArenaRules.serveFreezeSeconds)))
        let r = viewport.length(ArenaRules.ballRadius) * (2.2 + 4 * CGFloat(f))
        serveRing.path = CGPath(ellipseIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r),
                                transform: nil)
        serveRing.position = ballNode.position
        serveRing.alpha = 0.12 + 0.5 * (1 - CGFloat(f))
        serveRing.isHidden = false
        // Měřítko kuličky nastavuje `renderHeight` — tady se jen řekne, jak
        // moc má při výhozu tepat, ať se ty dvě věci nepřetahují.
        servePulse = 1 + 0.10 * sin((1 - f) * .pi * 4)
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

        goalTotems[index]?.run(.sequence([
            .scale(to: 1.35, duration: 0.1),
            .scale(to: 1.0, duration: 0.3)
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

        // Nový začátek: kulička ze středu **náhodným směrem**, aby žádné
        // rozehrání nikoho systematicky nezvýhodňovalo. Chvíli stojí (výhoz),
        // takže oba stihnou přečíst skóre a připravit se.
        let angle = Double.random(in: 0..<(2 * .pi))
        state.ball = Ball(position: startPosition(),
                          velocity: Vec2(cos(angle), sin(angle)) * ArenaRules.launchSpeed)
        state.strokes.removeAll()
        state.blots.removeAll()
        state.resetRally()   // síla kuličky zase od klidu (a konec odměn)
        state.serveUntil = state.time + ArenaRules.serveFreezeSeconds
        trail.removeAll()
        ballNode.isHidden = false   // po roztříštění se kulička zase složí
    }

    /// Gól musí být **zážitek, ne oznámení.** Pořadí je celý vtip:
    /// kulička v místě průletu ztuhne a roztříští se na střepy, hra na okamžik
    /// zamrzne (hráči stihnou zpracovat, co se stalo), a teprve pak přiletí
    /// nápis. Kdyby se všechno dělo naráz, splyne to v blik.
    private func celebrateGoal(against loser: Int) {
        shatterBall(at: state.ball.position)

        // Zmrazení: `update()` po tuhle dobu nekroká simulaci.
        freezeUntil = lastUpdate + Self.goalFreezeSeconds

        run(.sequence([
            .wait(forDuration: Self.goalFreezeSeconds),
            .run { [weak self] in
                guard let self else { return }
                self.announce("GÓL", color: Palette.goal, size: 0.13, hold: 0.55)
                self.concede(player: loser)
            }
        ]))
    }

    /// Kulička se v místě gólu rozprskne na střepy. Bez tohohle gól jen
    /// „zmizí" a hráč pořád neví, jestli to prošlo.
    private func shatterBall(at world: Vec2) {
        let base = viewport.length(ArenaRules.ballRadius)
        let origin = viewport.point(world)

        for k in 0..<10 {
            let angle = CGFloat(k) / 10 * .pi * 2 + CGFloat.random(in: -0.3...0.3)
            let shard = SKShapeNode(circleOfRadius: base * CGFloat.random(in: 0.2...0.45))
            shard.position = origin
            shard.fillColor = Palette.ballGlow
            shard.strokeColor = .clear
            shard.blendMode = .add
            shard.zPosition = 12
            worldNode.addChild(shard)

            let distance = base * CGFloat.random(in: 4...9)
            shard.run(.sequence([
                .group([
                    .move(by: CGVector(dx: cos(angle) * distance,
                                       dy: sin(angle) * distance), duration: 0.5),
                    .fadeOut(withDuration: 0.5),
                    .scale(to: 0.2, duration: 0.5)
                ]),
                .removeFromParent()
            ]))
        }

        // Rázová vlna z místa gólu.
        let wave = SKShapeNode(circleOfRadius: base)
        wave.position = origin
        wave.fillColor = .clear
        wave.strokeColor = Palette.goal
        wave.lineWidth = 2
        wave.blendMode = .add
        wave.zPosition = 12
        worldNode.addChild(wave)
        wave.run(.sequence([
            .group([.scale(to: 9, duration: 0.45), .fadeOut(withDuration: 0.45)]),
            .removeFromParent()
        ]))

        ballNode.isHidden = true
        trailNode.path = nil
    }

    /// Hláška přes hřiště, čitelná z obou stran stolu (telefon leží mezi hráči).
    private func announce(_ text: String, color: SKColor,
                          size fraction: CGFloat, hold: TimeInterval) {
        for flip in [false, true] {
            let label = SKLabelNode(text: text)
            label.fontName = "AvenirNext-Heavy"
            label.fontSize = min(size.width, size.height) * fraction
            label.fontColor = color
            label.horizontalAlignmentMode = .center
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: size.width / 2,
                                     y: size.height / 2 + (flip ? 1 : -1) * size.height * 0.16)
            label.zRotation = flip ? .pi : 0
            label.zPosition = 70
            label.setScale(0.7)
            label.alpha = 0
            addChild(label)

            label.run(.sequence([
                .group([.fadeIn(withDuration: 0.12),
                        .scale(to: 1.0, duration: 0.22)]),
                .wait(forDuration: hold),
                .group([.fadeOut(withDuration: 0.3),
                        .scale(to: 1.12, duration: 0.3)]),
                .removeFromParent()
            ]))
        }
    }

    /// Střed hřiště, ale u větrníku posunutý mimo ostrov, ať kulička nezačne v něm.
    private func startPosition() -> Vec2 {
        table.servePoint
    }

    // MARK: - Kreslení prstem

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Pás s kartami je mimo hřiště, takže má přednost před vším ostatním.
        if let touch = touches.first, trySelectCard(touch) { return }

        // Nabitá kaňka: první klepnutí do hřiště ji vystřelí tam, kam mířím.
        if let touch = touches.first, tryLaunchArmedBlot(touch) { return }

        switch controlMode {
        case .paddle:
            beginPaddles(touches)
            return
        case .sling:
            beginAim(touches)
            return
        case .combined:
            // Prst u kuličky = prak, jinde = kreslení. Zbylé prsty spadnou
            // do kreslení, takže se dá bránit i během míření.
            let grabbing = touches.filter { isGrabbingBall($0) }
            if !grabbing.isEmpty, aim == nil {
                beginAim(grabbing)
                let rest = touches.subtracting(grabbing)
                if !rest.isEmpty { beginDrawing(rest) }
                return
            }
        case .draw:
            break
        }

        beginDrawing(touches)
    }

    /// Vystřelí kaňku, kterou má hráč nabitou z karty.
    ///
    /// **Dřív to byl dvojklep na soupeřovu polovinu — a to byl nesmysl:**
    /// v ostré hře má každý svůj telefon a na soupeřův nedosáhne. Teď kaňku
    /// odemkne karta a hráč ji vystřelí ze svého displeje kamkoli po stole;
    /// zůstane tam do nejbližšího gólu.
    private func tryLaunchArmedBlot(_ touch: UITouch) -> Bool {
        guard isAuthoritative else { return false }

        let point = viewport.world(touch.location(in: self))
        guard let shooter = state.blotArmed.indices.first(where: { state.blotArmed[$0] })
        else { return false }

        // Kaňka nemá smysl na vlastní polovině — hází se soupeři.
        guard ownerNearest(to: point) != shooter else { return false }

        state.blots.append(Blot(id: nextBlotID, thrownBy: shooter, position: point,
                                radius: BlotRules.radius, bornAt: state.time,
                                seed: UInt64.random(in: 1...9_999_999)))
        state.blotArmed[shooter] = false
        nextBlotID += 1
        goalTap.impactOccurred()
        SoundKit.shared.strokeBounce()
        return true
    }

    /// Krátce zvýrazní, že na akci nezbyl inkoust.
    private func flashInkShortage(for player: Int) {
        inkFlashUntil[player] = state.time + 0.6
    }

    /// Je tenhle dotek pokus chytit kuličku do praku?
    private func isGrabbingBall(_ touch: UITouch) -> Bool {
        let point = viewport.world(touch.location(in: self))
        return point.distance(to: state.ball.position) < Self.slingGrabRadius
    }

    private func beginDrawing(_ touches: Set<UITouch>) {
        for touch in touches {
            let start = viewport.world(touch.location(in: self))
            let owner = sharedScreen ? ownerNearest(to: start) : localPlayer

            // Karta „mráz" hráči na chvíli kreslení zakáže.
            guard ArenaRules.mayDraw(player: owner, state: state) else {
                flashInkShortage(for: owner)
                continue
            }

            // Před brankou se kreslit nesmí — tah tam ani nezačne.
            guard ArenaRules.mayDraw(at: start, goals: simulation.geometry.goals) else {
                flashNoDrawZone(near: start)
                continue
            }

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
        switch controlMode {
        case .paddle:
            movePaddles(touches)
            return
        case .sling:
            moveAim(touches)
            return
        case .combined:
            // Prst, který drží prak, míří; ostatní kreslí.
            if let current = aim,
               touches.contains(where: { ObjectIdentifier($0) == current.touch }) {
                moveAim(touches)
            }
        case .draw:
            break
        }

        for touch in touches {
            guard var draw = activeDraws[ObjectIdentifier(touch)] else { continue }
            let point = viewport.world(touch.location(in: self))

            // Tah, který zajede před branku, se tam ukončí — nedá se „prokreslit".
            guard ArenaRules.mayDraw(at: point, goals: simulation.geometry.goals) else {
                flashNoDrawZone(near: point)
                finishDrawing(for: touch)
                continue
            }
            draw.points.append(point)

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
        switch controlMode {
        case .paddle:
            endPaddles(touches)
            return
        case .sling:
            releaseAim(touches)
            return
        case .combined:
            if let current = aim,
               touches.contains(where: { ObjectIdentifier($0) == current.touch }) {
                releaseAim(touches)
                return
            }
        case .draw:
            break
        }
        for touch in touches {
            finishDrawing(for: touch)
        }
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        switch controlMode {
        case .paddle:
            endPaddles(touches)
            return
        case .sling:
            cancelAim(touches)
            return
        case .combined:
            cancelAim(touches)
        case .draw:
            break
        }
        for touch in touches {
            if let draw = activeDraws.removeValue(forKey: ObjectIdentifier(touch)) {
                draw.node.removeFromParent()
            }
        }
    }

    // MARK: - Pálkovací režim

    /// Prst se stane pálkou: pod ním svítí kroužek, kterým se odpaluje.
    private func beginPaddles(_ touches: Set<UITouch>) {
        for touch in touches {
            let point = viewport.world(touch.location(in: self))
            fingerHistory[ObjectIdentifier(touch)] = (point, touch.timestamp)

            let ring = SKShapeNode(circleOfRadius: viewport.length(ArenaRules.paddleReach))
            ring.position = viewport.point(point)
            ring.fillColor = Palette.bounce.withAlphaComponent(0.06)
            ring.strokeColor = Palette.bounce.withAlphaComponent(0.55)
            ring.lineWidth = 1.2
            ring.glowWidth = viewport.length(0.4)
            ring.blendMode = .add
            ring.zPosition = 6
            worldNode.addChild(ring)
            paddleNodes[ObjectIdentifier(touch)] = ring
        }
    }

    /// Pohyb prstu = švih. Rychlost se počítá z posunu mezi snímky; když prst
    /// mine kuličku, nic se nestane — trefit se je celá dovednost režimu.
    private func movePaddles(_ touches: Set<UITouch>) {
        for touch in touches {
            let key = ObjectIdentifier(touch)
            let point = viewport.world(touch.location(in: self))
            paddleNodes[key]?.position = viewport.point(point)

            guard let previous = fingerHistory[key] else {
                fingerHistory[key] = (point, touch.timestamp)
                continue
            }

            let dt = max(1.0 / 240, touch.timestamp - previous.time)
            let motion = (point - previous.point) / dt      // mm/s
            fingerHistory[key] = (point, touch.timestamp)

            guard isAuthoritative,
                  simulation.strike(&state, at: point, motion: motion) else { continue }

            railTap.impactOccurred()
            SoundKit.shared.strokeBounce()
            spark(at: point, color: Palette.bounce, strength: 1.2)
            paddleNodes[key]?.run(.sequence([
                .scale(to: 1.45, duration: 0.07),
                .scale(to: 1.0, duration: 0.14)
            ]))
        }
    }

    private func endPaddles(_ touches: Set<UITouch>) {
        for touch in touches {
            let key = ObjectIdentifier(touch)
            fingerHistory[key] = nil
            if let ring = paddleNodes.removeValue(forKey: key) {
                ring.run(.sequence([.fadeOut(withDuration: 0.15), .removeFromParent()]))
            }
        }
    }

    // MARK: - Prak (režim Angry Birds)

    /// Přidržení = natažení praku. Střílet smí jen ten, kdo má kuličku na svém
    /// displeji a ještě nevystřelil — kontrolu vlastní jádro (`canSling`).
    private func beginAim(_ touches: Set<UITouch>) {
        guard aim == nil, let touch = touches.first else { return }

        let point = viewport.world(touch.location(in: self))
        let player = sharedScreen ? ownerNearest(to: point) : localPlayer
        guard simulation.canSling(state, player: player) else {
            // Nemáš nabito — krátce ukaž kuličku, ať je vidět, čí je.
            slingReadyRing.run(.sequence([
                .fadeAlpha(to: 0.0, duration: 0.12),
                .fadeAlpha(to: 1.0, duration: 0.12)
            ]))
            return
        }

        aim = Aim(touch: ObjectIdentifier(touch), player: player,
                  origin: point, direction: .zero, pull: 0)
        strokeTap.impactOccurred()
    }

    /// Tah prstem míří: kulička poletí **proti** směru natažení, jako z praku.
    private func moveAim(_ touches: Set<UITouch>) {
        guard var current = aim,
              let touch = touches.first(where: { ObjectIdentifier($0) == current.touch })
        else { return }

        let point = viewport.world(touch.location(in: self))
        let pullVector = current.origin - point          // opačně = jako guma
        current.pull = min(ArenaRules.slingMaxPull, pullVector.length)
        current.direction = pullVector.length > 1e-6 ? pullVector.normalized : .zero
        aim = current
    }

    /// Puštění = výstřel. Krátké cuknutí bez natažení se nepočítá, aby se
    /// prak nevystřílel omylem při doteku.
    private func releaseAim(_ touches: Set<UITouch>) {
        guard let current = aim,
              touches.contains(where: { ObjectIdentifier($0) == current.touch })
        else { return }

        defer { aim = nil }
        guard current.pull > 4, isAuthoritative else { return }

        if simulation.sling(&state, player: current.player,
                            direction: current.direction, pull: current.pull) {
            railTap.impactOccurred()
            SoundKit.shared.railLaunch(
                speed01: Float(current.pull / ArenaRules.slingMaxPull))
            spark(at: state.ball.position, color: Palette.rail,
                  strength: 1.0 + CGFloat(current.pull / ArenaRules.slingMaxPull))
        }
    }

    private func cancelAim(_ touches: Set<UITouch>) {
        if let current = aim,
           touches.contains(where: { ObjectIdentifier($0) == current.touch }) {
            aim = nil
        }
    }

    /// Vykreslí míření: gumu praku od kuličky proti směru letu, tečkovaný
    /// náhled dráhy **i s odrazy** (počítá jádro) a prstenec „máš nabito".
    /// Barva se s natažením mění z chladné na horkou — síla je vidět, ne tušená.
    private func renderAim() {
        guard controlMode == .sling || controlMode == .combined else { return }

        let ballPoint = viewport.point(state.ball.position)

        // Prstenec u kuličky: kdo má právě nabito.
        let ready = state.slingUsed.indices.contains(where: {
            simulation.canSling(state, player: $0)
        })
        if ready, aim == nil {
            let r = viewport.length(ArenaRules.ballRadius) * 2.6
            slingReadyRing.path = CGPath(ellipseIn: CGRect(x: -r, y: -r,
                                                           width: 2 * r, height: 2 * r),
                                         transform: nil)
            slingReadyRing.position = ballPoint
            slingReadyRing.isHidden = false
        } else {
            slingReadyRing.isHidden = true
        }

        guard let current = aim, current.pull > 1 else {
            aimPathNode.isHidden = true
            aimBandNode.isHidden = true
            return
        }

        let power = CGFloat(current.pull / ArenaRules.slingMaxPull)
        let hot = SKColor(red: 1.0, green: 0.85 - 0.45 * power, blue: 0.55 - 0.45 * power,
                          alpha: 1)

        // Guma: od kuličky dozadu, tam kam prst táhne.
        let band = CGMutablePath()
        band.move(to: viewport.point(state.ball.position - current.direction * current.pull))
        band.addLine(to: ballPoint)
        aimBandNode.path = band
        aimBandNode.strokeColor = hot
        aimBandNode.isHidden = false

        // Náhled dráhy včetně odrazů, tečkovaně — délka roste se silou.
        let preview = simulation.predictPath(
            from: state.ball.position,
            direction: current.direction,
            distance: ArenaRules.slingPreviewDistance * Double(0.35 + 0.65 * power))

        guard preview.count >= 2 else {
            aimPathNode.isHidden = true
            return
        }

        let line = CGMutablePath()
        line.move(to: viewport.point(preview[0]))
        for point in preview.dropFirst() {
            line.addLine(to: viewport.point(point))
        }
        aimPathNode.path = line.copy(dashingWithPhase: 0,
                                     lengths: [viewport.length(2.2), viewport.length(2.6)])
        aimPathNode.strokeColor = hot.withAlphaComponent(0.75)
        aimPathNode.isHidden = false
    }

    /// Krátce zvýrazní ochranné pásmo branky, do kterého hráč zajel.
    private func flashNoDrawZone(near point: Vec2) {
        guard let goal = simulation.geometry.goals
            .min(by: { $0.center.distance(to: point) < $1.center.distance(to: point) })
        else { return }

        let radius = viewport.length(ArenaRules.noDrawRadius)
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.position = viewport.point(goal.center)
        ring.fillColor = .clear
        ring.strokeColor = Palette.goal.withAlphaComponent(0.7)
        ring.lineWidth = 1.4
        ring.blendMode = .add
        ring.zPosition = 7
        worldNode.addChild(ring)
        ring.run(.sequence([.fadeOut(withDuration: 0.35), .removeFromParent()]))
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
