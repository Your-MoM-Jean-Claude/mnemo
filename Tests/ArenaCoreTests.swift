import XCTest
@testable import ArenaCore

final class PhoneModelTests: XCTestCase {

    /// Aktivní plocha se dopočítává z pixelů a PPI. Když tenhle test spadne,
    /// je špatně katalog — a kulička bude na spáře skákat.
    func testScreenSizeIsDerivedFromPixelsAndPPI() throws {
        let pro = try XCTUnwrap(PhoneCatalog.model(identifier: "iPhone16,1"))  // 15 Pro
        XCTAssertEqual(pro.screenSize.x, 65.1, accuracy: 0.3)
        XCTAssertEqual(pro.screenSize.y, 141.1, accuracy: 0.3)
    }

    /// Moderní iPhone má rámeček kolem dokola skoro stejný.
    func testModernBezelIsSymmetric() throws {
        let pro = try XCTUnwrap(PhoneCatalog.model(identifier: "iPhone16,1"))
        XCTAssertEqual(pro.bezelHorizontal, pro.bezelVertical, accuracy: 0.3)
        XCTAssertEqual(pro.bezelHorizontal, 2.75, accuracy: 0.5)
    }

    /// Telefon s home buttonem má nahoře a dole obří rámeček. Není to chyba
    /// katalogu — hra s tím musí počítat (velká mrtvá zóna).
    func testHomeButtonPhoneHasHugeVerticalBezel() throws {
        let se = try XCTUnwrap(PhoneCatalog.model(identifier: "iPhone14,6"))  // SE 3
        XCTAssertGreaterThan(se.bezelVertical, 15)
        XCTAssertLessThan(se.bezelHorizontal, 6)
    }

    func testFallbackProducesPlayableModelForUnknownPhone() {
        let unknown = PhoneCatalog.fallback(identifier: "iPhone99,9",
                                            pointSize: Vec2(393, 852),
                                            scale: 3)
        XCTAssertGreaterThan(unknown.screenSize.x, 50)
        XCTAssertGreaterThan(unknown.bezelHorizontal, 0)
        XCTAssertEqual(unknown.confidence, .estimated)
    }
}

final class SeatTests: XCTestCase {

    private func phone() -> PhoneModel {
        PhoneCatalog.model(identifier: "iPhone16,1")!
    }

    /// Převod tam a zpět musí vrátit ten samý bod. Kdyby ne, čáry nakreslené
    /// prstem by se ve světě objevily jinde, než je hráč nakreslil.
    func testWorldScreenRoundTrip() {
        let seat = Seat(index: 0, phone: phone(),
                        center: Vec2(120, -40),
                        bodyRotation: .pi / 2,
                        seatDirection: Vec2(0, -1))

        for point in [Vec2(120, -40), Vec2(100, 0), Vec2(155, -70)] {
            let there = seat.worldToScreen(point)
            let back = seat.screenToWorld(there)
            XCTAssertEqual(back.x, point.x, accuracy: 0.001)
            XCTAssertEqual(back.y, point.y, accuracy: 0.001)
        }
    }

    /// Střed displeje ve světě musí padnout přesně doprostřed obrazovky.
    func testCenterMapsToScreenCenter() {
        let model = phone()
        let seat = Seat(index: 0, phone: model, center: Vec2(-30, 55),
                        bodyRotation: 0, seatDirection: Vec2(0, -1))

        let screen = seat.worldToScreen(seat.center)
        XCTAssertEqual(screen.x, model.pointSize.x / 2, accuracy: 0.001)
        XCTAssertEqual(screen.y, model.pointSize.y / 2, accuracy: 0.001)
    }
}

final class TableLayoutTests: XCTestCase {

    private func phones(_ count: Int) -> [PhoneModel] {
        Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: count)
    }

    /// Souboj: telefony se musí dotýkat těly, jinak kulička propadne stolem.
    func testDuelPhonesTouch() {
        let table = TableBuilder.build(layout: .duel, phones: phones(2))
        let south = table.seats[0].bodyRect
        let north = table.seats[1].bodyRect

        XCTAssertEqual(south.maxY, north.minY, accuracy: 0.001)
    }

    /// Jádro férovosti větrníku: otočením stolu o 90° přejde každý hráč
    /// přesně na místo následujícího. Když tenhle test spadne, hra přestala
    /// být spravedlivá.
    func testPinwheelHasFourfoldRotationalSymmetry() {
        let table = TableBuilder.build(layout: .pinwheel, phones: phones(4))

        for index in 0..<4 {
            let current = table.seats[index].center
            let next = table.seats[(index + 1) % 4].center

            // Otočení o −90°: (x, y) → (y, −x)
            let rotated = Vec2(current.y, -current.x)

            XCTAssertEqual(rotated.x, next.x, accuracy: 0.001)
            XCTAssertEqual(rotated.y, next.y, accuracy: 0.001)
        }
    }

    /// Uprostřed větrníku zbývá čtvercová díra — z té se stane ostrov.
    func testPinwheelIslandIsCenteredSquare() throws {
        let model = PhoneCatalog.model(identifier: "iPhone16,1")!
        let table = TableBuilder.build(layout: .pinwheel, phones: phones(4))
        let island = try XCTUnwrap(table.island)

        let expectedSide = model.bodySize.y - model.bodySize.x  // ≈ 76 mm
        XCTAssertEqual(island.width, expectedSide, accuracy: 0.001)
        XCTAssertEqual(island.height, expectedSide, accuracy: 0.001)
        XCTAssertEqual(island.center.x, 0, accuracy: 0.001)
        XCTAssertEqual(island.center.y, 0, accuracy: 0.001)
    }

    /// Kříž díru nemá — je to souvislý obdélník.
    func testCrossHasNoIsland() {
        let table = TableBuilder.build(layout: .cross, phones: phones(4))
        XCTAssertNil(table.island)
    }

    // MARK: - Céčko (3 hráči)

    /// Horní a dolní telefon se dotýkají a oba se pravou hranou dotýkají
    /// telefonu na výšku.
    func testCeePhonesTouch() {
        let table = TableBuilder.build(layout: .cee, phones: phones(3))
        let top = table.seats[0].bodyRect
        let right = table.seats[1].bodyRect
        let bottom = table.seats[2].bodyRect

        XCTAssertEqual(top.minY, bottom.maxY, accuracy: 0.001)
        XCTAssertEqual(top.maxX, right.minX, accuracy: 0.001)
        XCTAssertEqual(bottom.maxX, right.minX, accuracy: 0.001)
        // Telefon na výšku kryje oba na šířku (stejné modely).
        XCTAssertGreaterThanOrEqual(right.height, top.height + bottom.height - 0.001)
    }

    /// Spoj mezi 1 a 3 je zazděný přes celou šířku až k displeji hráče 2,
    /// jinak by kulička projela z 1 do 3 neviditelně pod rámečky.
    func testCeeSeamBetweenOneAndThreeIsWalled() throws {
        let table = TableBuilder.build(layout: .cee, phones: phones(3))
        let island = try XCTUnwrap(table.island)

        XCTAssertLessThanOrEqual(island.minX, table.playBounds.minX)
        XCTAssertEqual(island.maxX, table.seats[1].screenRect.minX, accuracy: 0.001)
        XCTAssertEqual(island.maxY, table.seats[0].screenRect.minY, accuracy: 0.001)
        XCTAssertEqual(island.minY, table.seats[2].screenRect.maxY, accuracy: 0.001)
        XCTAssertGreaterThan(island.height, 1)
        XCTAssertFalse(island.contains(table.servePoint), "Kulička by začala ve zdi")
    }

    /// Hráči 1 a 3 sedí oba vlevo — pás s kartami se tam smí ukrojit jen jednou.
    func testCeeCutsLeftCardBandOnlyOnce() {
        let table = TableBuilder.build(layout: .cee, phones: phones(3))
        XCTAssertEqual(table.playBounds.minX - table.bounds.minX,
                       ArenaRules.cardBandDepth, accuracy: 0.001)
        XCTAssertEqual(table.bounds.maxX - table.playBounds.maxX,
                       ArenaRules.cardBandDepth, accuracy: 0.001)
    }

    /// Různé modely: stůl se pořád postaví a telefony se dotýkají.
    func testCeeWithMixedModels() {
        let proMax = PhoneCatalog.model(identifier: "iPhone16,2")!
        let mini = PhoneCatalog.model(identifier: "iPhone14,4")!
        let table = TableBuilder.build(layout: .cee, phones: [proMax, mini, proMax])
        XCTAssertEqual(table.seats[0].bodyRect.maxX, table.seats[1].bodyRect.minX, accuracy: 0.001)
        XCTAssertEqual(table.seats[0].bodyRect.minY, table.seats[2].bodyRect.maxY, accuracy: 0.001)
    }

    /// Do každé ze tří branek céčka jde dát gól a kulička neuteče.
    func testCeeEveryGoalCanBeScored() {
        let table = TableBuilder.build(layout: .cee, phones: phones(3))
        let geometry = ArenaBuilder.build(table: table, seed: 42)
        XCTAssertEqual(geometry.goals.count, 3)

        for goal in geometry.goals {
            var simulation = Simulation(geometry: geometry)
            var state = GameState(ball: Ball(position: goal.center - goal.outward * 25,
                                             velocity: goal.outward * 120),
                                  playerCount: 3)
            var scored: Int? = nil
            for _ in 0..<600 {
                for event in simulation.step(&state, dt: 1.0 / 60) {
                    if case .goal(let owner) = event { scored = owner }
                }
                if scored != nil { break }
            }
            XCTAssertEqual(scored, goal.ownerIndex, "Do branky hráče \(goal.ownerIndex) se nedá dát gól")
        }
    }

    /// Kulička puštěná ze startu se 100 s odráží a nikdy neopustí stůl.
    func testCeeBallNeverEscapes() {
        let table = TableBuilder.build(layout: .cee, phones: phones(3))
        var simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 9))
        var state = GameState(ball: Ball(position: table.servePoint,
                                         velocity: Vec2(-ArenaRules.launchSpeed, 13)),
                              playerCount: 3)
        let limit = table.bounds.inset(by: -30)
        for _ in 0..<6000 {
            let events = simulation.step(&state, dt: 1.0 / 60)
            if events.contains(where: { if case .goal = $0 { return true }; return false }) { return }
            XCTAssertTrue(limit.contains(state.ball.position), "Utekla na \(state.ball.position)")
        }
    }
}

final class StrokeTests: XCTestCase {

    // Rozpoznání oblouku je pravidlo Areny; Kulička oblouky vypíná.
    override func setUp() { StrokeRules.allowsRails = true }
    override func tearDown() { StrokeRules.allowsRails = false }

    /// Rovný tah = odraz. Zahnutý = svod. Hra to musí poznat sama z tvaru,
    /// bez přepínače.
    func testStraightStrokeIsBounce() {
        let points = (0...10).map { Vec2(Double($0) * 5, Double($0) * 5) }
        XCTAssertEqual(StrokeRules.classify(points: points), .bounce)
    }

    func testCurvedStrokeIsRail() {
        // Půlkruh — přesně to "U" z návrhu.
        let points = (0...20).map { step -> Vec2 in
            let angle = Double.pi * Double(step) / 20
            return Vec2(cos(angle) * 30, -sin(angle) * 30)
        }
        XCTAssertEqual(StrokeRules.classify(points: points), .rail)
    }

    /// Roztřesený prst vyrobí desítky bodů. Zjednodušení je srazí na pár,
    /// aniž by se tvar ztratil.
    func testSimplifyCollapsesStraightLine() {
        let points = (0...50).map { Vec2(Double($0), 0) }
        let simplified = StrokeRules.simplify(points)
        XCTAssertEqual(simplified.count, 2)
    }

    func testSimplifyKeepsCurveShape() {
        let points = (0...40).map { step -> Vec2 in
            let angle = Double.pi * Double(step) / 40
            return Vec2(cos(angle) * 40, sin(angle) * 40)
        }
        let simplified = StrokeRules.simplify(points)
        XCTAssertGreaterThan(simplified.count, 4)
        XCTAssertLessThan(simplified.count, points.count)
        XCTAssertEqual(StrokeRules.classify(points: simplified), .rail)
    }

    func testInkRefillsSlowly() {
        var tank = InkTank(amount: 0)
        tank.refill(dt: 10)
        XCTAssertEqual(tank.amount, 35, accuracy: 0.001)
        XCTAssertFalse(tank.spend(100))
        XCTAssertTrue(tank.spend(30))
    }
}

final class SimulationTests: XCTestCase {

    private func makeGame() -> (Simulation, GameState) {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        let geometry = ArenaBuilder.build(table: table, seed: 42)

        let ball = Ball(position: table.bounds.center,
                        velocity: Vec2(ArenaRules.launchSpeed, 0))
        return (Simulation(geometry: geometry), GameState(ball: ball, playerCount: 2))
    }

    /// Aréna se ze stejného seedu musí postavit úplně stejně na každém telefonu.
    /// Jinak by každý viděl jinou zeď a hra by se rozpadla.
    func testGeometryIsDeterministicForSameSeed() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)

        let a = ArenaBuilder.build(table: table, seed: 12345)
        let b = ArenaBuilder.build(table: table, seed: 12345)
        let different = ArenaBuilder.build(table: table, seed: 999)

        XCTAssertEqual(a.walls, b.walls)
        XCTAssertNotEqual(a.walls, different.walls)
    }

    /// Každý hráč má právě jednu branku a všechny jsou stejně široké —
    /// i kdyby měl někdo mnohem větší telefon.
    func testEveryPlayerHasOneGoalOfEqualWidth() {
        let (simulation, _) = makeGame()
        XCTAssertEqual(simulation.geometry.goals.count, 2)

        for goal in simulation.geometry.goals {
            XCTAssertEqual(goal.mouth.length, ArenaRules.goalWidth, accuracy: 0.001)
        }
    }

    /// Nejdůležitější test celé fyziky: kulička nesmí propadnout zdí.
    /// Necháme ji sto vteřin lítat a hlídáme, že zůstala v hřišti.
    func testBallNeverEscapesArena() {
        var (simulation, state) = makeGame()
        let arena = simulation.geometry.bounds.inset(by: -30)  // trocha tolerance

        for _ in 0..<6000 {   // 100 s při 60 Hz
            let events = simulation.step(&state, dt: 1.0 / 60)

            if events.contains(where: { if case .goal = $0 { return true }; return false }) {
                // Gól je legitimní konec — kulička odešla brankou, ne zdí.
                return
            }
            XCTAssertTrue(arena.contains(state.ball.position),
                          "Kulička utekla z arény na \(state.ball.position)")
        }
    }

    /// U branky musí čas zpomalit, aby měl hráč šanci zareagovat.
    func testTimeSlowsDownNearGoal() {
        let (simulation, _) = makeGame()
        let goal = simulation.geometry.goals[0]

        let near = Ball(position: goal.center - goal.outward * 5, velocity: .zero)
        XCTAssertLessThan(simulation.timeScale(for: near), 0.5)
    }

    /// Regrese: uprostřed hřiště musí čas běžet **naplno**.
    ///
    /// Původně měl dosah zpomalení pevných 95 mm — jenže duelová aréna je celá
    /// vysoká jen ~136 mm, takže zóna pokryla i její střed a hra běžela
    /// v trvalém slow-motion. Dosah se teď odvozuje z velikosti arény.
    func testTimeRunsFullSpeedAtCenterOfEveryLayout() {
        let phone = PhoneCatalog.model(identifier: "iPhone16,1")!

        for layout in TableLayout.allCases {
            let count = layout.playerRange.lowerBound
            let table = TableBuilder.build(layout: layout,
                                           phones: Array(repeating: phone, count: count))
            let simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 7))

            let center = Ball(position: table.bounds.center, velocity: .zero)
            XCTAssertEqual(simulation.timeScale(for: center), 1.0, accuracy: 0.001,
                           "V rozložení \(layout) běží střed hřiště ve zpomalení")
        }
    }

    /// Kulička musí být pomalejší než aréna je malá. Přelet duelového hřiště
    /// nesmí trvat míň než zhruba třetinu sekundy, jinak hráč nestihne kreslit.
    func testBallCrossesArenaSlowlyEnoughToReactTo() {
        let (simulation, _) = makeGame()
        let height = simulation.geometry.bounds.height
        let crossingTime = height / ArenaRules.launchSpeed

        XCTAssertGreaterThan(crossingTime, 0.35,
                             "Kulička přeletí arénu za \(crossingTime) s — nikdo nestihne zareagovat")
    }

    /// Sandbox (God View): branky jsou zapečetěné. Kulička nesmí dát gól ani
    /// vypadnout ven, i když u telefonu nikdo nebrání. Regrese na „branky
    /// střílejí samy".
    func testSandboxNeverScoresAndKeepsBallIn() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        let geometry = ArenaBuilder.build(table: table, seed: 3, sealGoals: true)
        var simulation = Simulation(geometry: geometry, goalsAreSolid: true)

        var state = GameState(ball: Ball(position: table.bounds.center,
                                         velocity: Vec2(ArenaRules.launchSpeed, 40)),
                              playerCount: 2)
        let arena = table.bounds.inset(by: -20)

        for _ in 0..<6000 {   // 100 s
            let events = simulation.step(&state, dt: 1.0 / 60)
            for event in events {
                if case .goal = event {
                    XCTFail("Sandbox dal gól — branky nejsou zapečetěné")
                }
            }
            XCTAssertTrue(arena.contains(state.ball.position),
                          "Kulička v sandboxu utekla na \(state.ball.position)")
        }
    }

    /// God View nově staví zeď S dírami pro branky (ať vypadají jako brány,
    /// ne jako zastavěné zdivem) a spoléhá jen na `goalsAreSolid`. I tahle
    /// kombinace musí kuličku stoprocentně udržet uvnitř.
    func testSandboxWithOpenWallsKeepsBallInViaSolidGoals() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        let geometry = ArenaBuilder.build(table: table, seed: 3, sealGoals: false)
        var simulation = Simulation(geometry: geometry, goalsAreSolid: true)

        var state = GameState(ball: Ball(position: table.bounds.center,
                                         velocity: Vec2(ArenaRules.launchSpeed, 40)),
                              playerCount: 2)
        let arena = table.bounds.inset(by: -20)

        for _ in 0..<6000 {   // 100 s
            let events = simulation.step(&state, dt: 1.0 / 60)
            for event in events {
                if case .goal = event {
                    XCTFail("Sandbox s otevřenými zdmi dal gól")
                }
            }
            XCTAssertTrue(arena.contains(state.ball.position),
                          "Kulička utekla dírou branky na \(state.ball.position)")
        }
    }

    /// Branka musí být **díra mezi zdmi**, ne čára vedle zdi. Regrese na
    /// „zdi nejsou dotažené k brance": v ústí branky nesmí ležet žádný kus
    /// zdi a zároveň k oběma sloupkům musí zeď doběhnout natěsno.
    func testGoalIsAGapWithWallsRunningUpToIt() {
        let (simulation, _) = makeGame()
        let walls = simulation.geometry.walls

        for goal in simulation.geometry.goals {
            // V otvoru nesmí být zeď — vrata se v něm musí umět posunout.
            for segment in walls {
                XCTAssertGreaterThan(segment.distance(to: goal.holeCenter), 1,
                                     "Zeď vede přes otvor branky \(goal.ownerIndex)")
            }

            // K oběma okrajům otvoru musí zeď doběhnout (mezera pod 0,5 mm).
            for post in [goal.hole.a, goal.hole.b] {
                let nearest = walls
                    .flatMap { [$0.a, $0.b] }
                    .map { $0.distance(to: post) }
                    .min() ?? .infinity
                XCTAssertLessThan(nearest, 0.5,
                                  "Zeď nedobíhá k okraji otvoru branky \(goal.ownerIndex)")
            }
        }
    }

    /// **Branka musí být průchozí.** Kulička namířená přímo do ústí musí dát
    /// gól — ne se od něj odrazit. Regrese na „branka pořád není branka".
    func testBallAimedAtGoalActuallyScores() {
        var (simulation, state) = makeGame()
        let goal = simulation.geometry.goals[0]

        // Postav kuličku kousek před branku a pošli ji přímo do ní.
        state.ball = Ball(position: goal.center - goal.outward * 25,
                          velocity: goal.outward * 120)

        var scored: Int? = nil
        for _ in 0..<600 {   // 10 s je víc než dost
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .goal(let owner) = event { scored = owner }
            }
            if scored != nil { break }
        }

        XCTAssertEqual(scored, goal.ownerIndex,
                       "Kulička namířená do branky nedala gól — branka je zazděná")
    }

    /// Gól se musí dát dát z každé branky, ne jen z té první.
    func testEveryGoalCanBeScored() {
        for goalIndex in 0..<2 {
            var (simulation, state) = makeGame()
            let goal = simulation.geometry.goals[goalIndex]
            state.ball = Ball(position: goal.center - goal.outward * 25,
                              velocity: goal.outward * 120)

            var scored = false
            for _ in 0..<600 {
                for event in simulation.step(&state, dt: 1.0 / 60) {
                    if case .goal = event { scored = true }
                }
                if scored { break }
            }
            XCTAssertTrue(scored, "Do branky \(goalIndex) se nedá dát gól")
        }
    }

    // MARK: - Škodicí karty

    /// Před každým hráčem se ukrojí pás s kartami, takže se hraje na menší
    /// ploše než je součet displejů — a hrací plocha musí zůstat uvnitř stolu.
    func testCardBandShrinksThePlayfieldForEveryPlayer() {
        let phone = PhoneCatalog.model(identifier: "iPhone16,1")!

        for layout in TableLayout.allCases {
            let count = layout.playerRange.lowerBound
            let table = TableBuilder.build(layout: layout,
                                           phones: Array(repeating: phone, count: count))
            let play = table.playBounds

            XCTAssertLessThan(play.width, table.bounds.width + 0.001)
            XCTAssertLessThan(play.height, table.bounds.height + 0.001)
            XCTAssertGreaterThan(play.width, 20, "Hrací plocha se v \(layout) smrskla")
            XCTAssertGreaterThan(play.height, 20, "Hrací plocha se v \(layout) smrskla")

            // Každý hráč má svůj pás a ten leží na jeho displeji.
            for seat in table.seats {
                let band = table.cardBand(for: seat)
                XCTAssertGreaterThan(band.width, 1)
                XCTAssertGreaterThan(band.height, 1)
                XCTAssertFalse(play.contains(band.center),
                               "Pás s kartami hráče \(seat.index) zasahuje do hřiště")
            }

            // Zdi se staví po hrací ploše, ne po celém stole.
            let geometry = ArenaBuilder.build(table: table, seed: 5)
            XCTAssertEqual(geometry.bounds, play)
        }
    }

    /// Karty se nabíjejí **jen z přebytku** inkoustu: dokud hráč kreslí,
    /// nádrž se nenaplní a karty nerostou.
    func testCardsChargeOnlyFromInkOverflow() {
        var (simulation, state) = makeGame()
        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0))

        // Poloprázdná nádrž → všechno teče do inkoustu, karty stojí.
        _ = state.ink[0].spend(StrokeRules.inkCapacity / 2)
        for _ in 0..<600 {   // 10 s, na doplnění poloviny nádrže to nestačí
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertLessThan(state.ink[0].fraction, 1.0, "Nádrž se naplnila dřív, než měla")
        XCTAssertEqual(state.cardCharge[0], 0, accuracy: 0.0001,
                       "Karty se nabíjely, i když nebyl inkoust plný")

        // Až se nádrž naplní, začne přebytek nabíjet karty.
        for _ in 0..<3600 {   // 60 s
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertGreaterThan(state.cardCharge[0], 0,
                             "Přebytek inkoustu karty nenabil")
        XCTAssertLessThanOrEqual(state.cardCharge[0], 1.0)
    }

    /// Karta se spustí **až když kulička odejde z hráčova displeje**, míří na
    /// toho, komu doletí, a stojí nabití.
    func testCardFiresWhenBallLeavesTheOwnersPhone() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        var simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 42),
                                    zones: table.seats.map(\.screenRect))
        var state = GameState(ball: Ball(position: table.playBounds.center, velocity: .zero),
                              playerCount: 2)
        state.time = 5
        state.cardCharge[0] = 1
        state.selectedCard[0] = .reversedAim

        // Kulička sedí u hráče 0 — karta nesmí vyjet.
        state.ball = Ball(position: table.seats[0].screenRect.center, velocity: .zero)
        _ = simulation.step(&state, dt: 1.0 / 60)
        XCTAssertNil(state.sabotage[1], "Karta vyjela, i když kulička neodešla")

        // Přesune se k soupeři → teď se spustí.
        state.ball.position = table.seats[1].screenRect.center
        var played: SabotageCard? = nil
        for event in simulation.step(&state, dt: 1.0 / 60) {
            if case .cardPlayed(_, let card, _) = event { played = card }
        }
        XCTAssertEqual(played, .reversedAim, "Karta se nespustila při odchodu kuličky")
        XCTAssertEqual(state.sabotage(on: 1), .reversedAim, "Soupeř není postižený")
        XCTAssertLessThan(state.cardCharge[0], 1, "Karta nestála nabití")
    }

    /// Obrácený odpal má tvrdý strop — jinak by soupeř trpěl, dokud si kuličku
    /// drží u sebe.
    func testReversedAimExpiresOnItsOwn() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        var simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 42),
                                    zones: table.seats.map(\.screenRect))
        var state = GameState(ball: Ball(position: table.seats[1].screenRect.center,
                                         velocity: .zero),
                              playerCount: 2)
        state.time = 5
        state.realTime = 5
        state.sabotage[1] = ActiveSabotage(card: .reversedAim, from: 0,
                                           startedAt: state.realTime)

        XCTAssertEqual(SabotageCard.reversedAim.maximumDuration, 5)

        // Kulička stojí u branky, kde běží slow-mo — strop se přesto musí
        // odpočítat v **reálném** čase, ne v tom zpomaleném.
        for _ in 0..<Int(60 * 6) {   // 6 s skutečného času
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertLessThan(state.time - 5, 6.0,
                          "Herní čas neběžel pomaleji — test netestuje, co má")
        XCTAssertNil(state.sabotage[1], "Obrácený odpal nikdy neskončil")
    }

    /// Kaňka stojí inkoust, má prodlevu a **nesmí sáhnout na fyziku** —
    /// je to clona přes výhled, ne další čára.
    func testBlotCostsInkRespectsCooldownAndNeverTouchesPhysics() {
        var (simulation, state) = makeGame()
        let center = simulation.geometry.bounds.center
        state.time = 10
        state.ball = Ball(position: center - Vec2(40, 0), velocity: Vec2(60, 0))

        let inkBefore = state.ink[0].amount
        XCTAssertTrue(state.throwBlot(by: 0, at: center, id: 1, seed: 7))
        XCTAssertEqual(state.ink[0].amount, inkBefore - BlotRules.inkCost, accuracy: 0.001,
                       "Kaňka nestála inkoust")

        // Hned další kaňka narazí na prodlevu.
        XCTAssertFalse(state.throwBlot(by: 0, at: center, id: 2, seed: 8),
                       "Prodleva mezi kaňkami neplatí")

        // Kulička proletí kaňkou beze změny směru i rychlosti.
        let speedBefore = state.ball.speed
        let directionBefore = state.ball.velocity.normalized
        for _ in 0..<60 {
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertEqual(state.ball.speed, speedBefore, accuracy: 0.5,
                       "Kaňka kuličku zbrzdila — nesmí zasahovat do fyziky")
        XCTAssertGreaterThan(state.ball.velocity.normalized.dot(directionBefore), 0.99,
                             "Kaňka kuličku odklonila — nesmí zasahovat do fyziky")
    }

    /// Kaňky samy vyprší a po gólu zmizí všechny.
    func testBlotsFadeAwayOnTheirOwn() {
        var (simulation, state) = makeGame()
        state.time = 5
        XCTAssertTrue(state.throwBlot(by: 0, at: simulation.geometry.bounds.center,
                                      id: 1, seed: 3))
        XCTAssertEqual(state.blots.count, 1)

        for _ in 0..<Int(60 * (BlotRules.lifetime + 1)) {
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertTrue(state.blots.isEmpty, "Kaňka nezmizela ani po vypršení")
    }

    // MARK: - Třetí rozměr (výška)

    /// Co vyletí, musí spadnout — a dosednout, ne drncat donekonečna.
    func testLoftedBallAlwaysSettlesBackOnThePlate() {
        var (simulation, state) = makeGame()
        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0),
                          z: 0, vz: ArenaRules.railLaunchLift)

        var reachedHeight = 0.0
        for _ in 0..<1200 {   // 20 s
            _ = simulation.step(&state, dt: 1.0 / 60)
            reachedHeight = max(reachedHeight, state.ball.z)
        }

        XCTAssertGreaterThan(reachedHeight, ArenaRules.strokeHeight,
                             "Výskok nedosáhl ani nad čáry")
        XCTAssertEqual(state.ball.z, 0, accuracy: 0.001, "Kulička zůstala viset ve vzduchu")
        XCTAssertEqual(state.ball.vz, 0, accuracy: 0.001, "Kulička po dosednutí pořád drncá")
    }

    /// **Jádro nové taktiky:** kulička ve vzduchu přeletí nakreslenou čáru,
    /// zatímco po desce se od té samé čáry odrazí.
    func testLoftedBallFliesOverStrokesButGroundedOneBounces() {
        // Nejdřív po zemi — musí se odrazit.
        var (groundSim, ground) = makeGame()
        let center = groundSim.geometry.bounds.center
        ground.ball = Ball(position: center, velocity: Vec2(120, 0))
        ground.strokes = [Stroke(id: 1, ownerIndex: 0, kind: .bounce,
                                 points: [center + Vec2(10, -25), center + Vec2(10, 25)],
                                 bornAt: 0, lifetime: 30)]

        var bouncedOnGround = false
        for _ in 0..<60 {
            for event in groundSim.step(&ground, dt: 1.0 / 60) {
                if case .bouncedOffStroke = event { bouncedOnGround = true }
            }
        }
        XCTAssertTrue(bouncedOnGround, "Kulička po zemi se od čáry neodrazila")

        // Teď totéž ve vzduchu — musí ji přeletět.
        var (airSim, air) = makeGame()
        air.ball = Ball(position: center, velocity: Vec2(120, 0),
                        z: ArenaRules.strokeHeight + 12, vz: 20)
        air.strokes = [Stroke(id: 1, ownerIndex: 0, kind: .bounce,
                              points: [center + Vec2(10, -25), center + Vec2(10, 25)],
                              bornAt: 0, lifetime: 30)]

        var bouncedInAir = false
        for _ in 0..<20 {   // krátce, ať kulička ještě nestihla dosednout
            for event in airSim.step(&air, dt: 1.0 / 60) {
                if case .bouncedOffStroke = event { bouncedInAir = true }
            }
        }
        XCTAssertFalse(bouncedInAir, "Kulička ve vzduchu se odrazila od čáry, měla ji přeletět")
        XCTAssertEqual(air.strokes.count, 1, "Přeletěná čára se neměla spotřebovat")
    }

    /// Svod je rampa: na konci jízdy kulička vyletí do vzduchu.
    func testRailLaunchLoftsTheBall() {
        var (simulation, state) = makeGame()
        let center = simulation.geometry.bounds.center
        state.ball = Ball(position: center, velocity: Vec2(ArenaRules.launchSpeed, 0))
        state.strokes = [Stroke(id: 1, ownerIndex: 0, kind: .rail,
                                points: [center + Vec2(6, -25), center + Vec2(6, 25)],
                                bornAt: 0, lifetime: 20)]

        var liftedAfterLaunch = false
        var launched = false
        for _ in 0..<300 {
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .railLaunched = event { launched = true }
            }
            if launched, state.ball.z > ArenaRules.strokeHeight { liftedAfterLaunch = true }
            if liftedAfterLaunch { break }
        }

        XCTAssertTrue(launched, "Jízda po svodu neskončila vystřelením")
        XCTAssertTrue(liftedAfterLaunch, "Svod kuličku nevynesl nad čáry — rampa nefunguje")
    }

    /// Obvodové zdi jsou vysoké: ani letící kulička nesmí z arény utéct.
    func testAirborneBallStillCannotEscapeArena() {
        var (simulation, state) = makeGame()
        let arena = simulation.geometry.bounds.inset(by: -30)
        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(180, 140),
                          z: 25, vz: ArenaRules.railLaunchLift)

        for _ in 0..<3000 {
            let events = simulation.step(&state, dt: 1.0 / 60)
            if events.contains(where: { if case .goal = $0 { return true }; return false }) {
                return   // gól je legitimní odchod
            }
            XCTAssertTrue(arena.contains(state.ball.position),
                          "Letící kulička utekla z arény na \(state.ball.position)")
        }
    }

    /// Zástěny: otvor ve zdi je na největší možnou branku, takže když jsou
    /// vrata užší, musí zbytek otvoru držet. Jinak by kulička utekla vedle
    /// branky, aniž by padl gól.
    func testNarrowGoalDoesNotLetTheBallEscapeBesideIt() {
        var (simulation, state) = makeGame()
        let goal = simulation.geometry.goals[0]

        // Odměna „moje branka o polovinu menší" — kolem vrat vzniknou zástěny.
        state.goalEffects[goal.ownerIndex] = GoalEffect(widthScale: 0.5)

        // Miř do místa, kde je teď zástěna (kraj původního otvoru).
        let offEdge = goal.holeCenter + goal.along * (goal.hole.length * 0.4)
        state.ball = Ball(position: offEdge - goal.outward * 20,
                          velocity: goal.outward * 120)
        let arena = simulation.geometry.bounds.inset(by: -12)

        for _ in 0..<600 {
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .goal = event {
                    XCTFail("Gól padl mimo zúžená vrata")
                }
            }
            XCTAssertTrue(arena.contains(state.ball.position),
                          "Kulička utekla vedle zúžené branky na \(state.ball.position)")
        }
    }

    /// Rozšířená branka od zlatonky musí být opravdu průchozí i tam, kde
    /// normální branka nekončí — na to je ve zdi předem velký otvor.
    func testWidenedGoalScoresBeyondNormalWidth() {
        var (simulation, state) = makeGame()
        let goal = simulation.geometry.goals[0]
        state.goalEffects[goal.ownerIndex] = GoalEffect(widthScale: 2)

        // Bod, který je mimo normální branku, ale uvnitř rozšířené.
        let offset = ArenaRules.goalWidth * 0.7
        let target = goal.holeCenter + goal.along * offset
        state.ball = Ball(position: target - goal.outward * 20,
                          velocity: goal.outward * 120)

        var scored = false
        for _ in 0..<600 {
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .goal = event { scored = true }
            }
            if scored { break }
        }
        XCTAssertTrue(scored, "Rozšířená branka nepustila gól")
    }

    /// Pojíždějící branka se nesmí vysunout z otvoru — jinak by vznikla díra
    /// ve zdi, kterou kulička uteče.
    func testSwayingGoalStaysInsideItsHole() {
        let (simulation, _) = makeGame()
        let goal = simulation.geometry.goals[0]
        let effect = GoalEffect(sway: ArenaRules.goalWidth * 5)   // absurdní rozkmit

        let axis = goal.along
        let holeMin = min(goal.hole.a.dot(axis), goal.hole.b.dot(axis))
        let holeMax = max(goal.hole.a.dot(axis), goal.hole.b.dot(axis))

        for tick in 0..<400 {
            let mouth = goal.currentMouth(effect: effect, time: Double(tick) * 0.05)
            for end in [mouth.a, mouth.b] {
                let position = end.dot(axis)
                XCTAssertGreaterThanOrEqual(position, holeMin - 0.001)
                XCTAssertLessThanOrEqual(position, holeMax + 0.001)
            }
        }
    }

    /// Zlatonka: objeví se až po chvíli výměny a odměnu bere ten, kdo se
    /// kuličky naposledy dotkl.
    func testSnitchAppearsLateAndRewardsLastToucher() {
        var (simulation, state) = makeGame()
        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0))

        // Hned na začátku tam není.
        _ = simulation.step(&state, dt: 1.0 / 60)
        XCTAssertFalse(state.snitch.isAlive, "Zlatonka se objevila moc brzy")

        // Po uplynutí čekání se objeví.
        state.rallyElapsed = ArenaRules.snitchAppearsAfter + 1
        var appeared = false
        for event in simulation.step(&state, dt: 1.0 / 60) {
            if case .snitchAppeared = event { appeared = true }
        }
        XCTAssertTrue(appeared, "Zlatonka se neobjevila ani po čekání")

        // Postav kuličku přesně na ni — odměnu bere poslední, kdo hrál.
        state.lastTouchedBy = 1
        state.ball.position = state.snitch.position(at: state.time,
                                                    in: simulation.geometry.bounds)
        var winner: Int? = nil
        for event in simulation.step(&state, dt: 1.0 / 60) {
            if case .snitchCaught(let by, _, _) = event { winner = by }
        }
        XCTAssertEqual(winner, 1, "Odměnu dostal někdo jiný než poslední hráč")
        XCTAssertFalse(state.snitch.isAlive, "Zlatonka po trefě nezmizela")
        XCTAssertTrue(state.goalEffects.contains { $0.isActive },
                      "Odměna nezměnila žádnou branku")
    }

    /// Zlatonka létá deterministicky a nikdy nezaletí do zdi.
    func testSnitchPathIsDeterministicAndInsideArena() {
        let (simulation, _) = makeGame()
        let snitch = Snitch(isAlive: true, spawnedAt: 0, seed: 12345)
        let bounds = simulation.geometry.bounds
        let safe = bounds.inset(by: ArenaRules.snitchMargin - 1)

        for tick in 0..<500 {
            let time = Double(tick) * 0.1
            let a = snitch.position(at: time, in: bounds)
            let b = snitch.position(at: time, in: bounds)
            XCTAssertEqual(a.x, b.x, accuracy: 0.0001, "Zlatonka není deterministická")
            XCTAssertTrue(safe.contains(a), "Zlatonka zaletěla ke zdi: \(a)")
        }
    }

    /// Série: dva góly po sobě kuličku rozpálí, inkasovaný gól sérii zabije.
    func testStreakSpeedsUpBallAndBreaksOnConcede() {
        XCTAssertEqual(ArenaRules.streakScale(1), 1, accuracy: 0.001,
                       "Jeden gól ještě není série")
        XCTAssertGreaterThan(ArenaRules.streakScale(2), 1,
                             "Dva góly po sobě mají kuličku zrychlit")
        XCTAssertLessThanOrEqual(ArenaRules.streakScale(99), ArenaRules.streakMaxBonus)

        var (_, state) = makeGame()
        state.lastTouchedBy = 1
        state.recordGoal(concededBy: 0)      // hráč 1 dal gól
        state.recordGoal(concededBy: 0)      // a hned další
        XCTAssertEqual(state.streakOwner, 1)
        XCTAssertEqual(state.streakCount, 2)

        state.lastTouchedBy = 0
        state.recordGoal(concededBy: 1)      // teď inkasoval on
        XCTAssertEqual(state.streakOwner, 0)
        XCTAssertEqual(state.streakCount, 1, "Série po inkasu nespadla")
    }

    /// Před brankou je ochranné pásmo, kde se nesmí kreslit — jinak by šlo
    /// branku prostě zalepit.
    func testNoDrawZoneGuardsTheGoalMouth() {
        let (simulation, _) = makeGame()
        let goals = simulation.geometry.goals
        let goal = goals[0]

        XCTAssertFalse(ArenaRules.mayDraw(at: goal.center, goals: goals),
                       "Přímo v brance se kreslit nesmí")
        XCTAssertFalse(ArenaRules.mayDraw(at: goal.center - goal.outward * 5, goals: goals),
                       "Těsně před brankou se kreslit nesmí")
        XCTAssertTrue(ArenaRules.mayDraw(at: simulation.geometry.bounds.center, goals: goals),
                      "Uprostřed hřiště se kreslit musí dát")
    }

    /// Odpal prstem: švihnutí pošle kuličku pryč a prodleva brání „nesení"
    /// kuličky prstem přes hřiště.
    func testPaddleStrikeSendsBallAwayAndRespectsCooldown() {
        var (simulation, state) = makeGame()
        let center = simulation.geometry.bounds.center
        _ = simulation   // fyzika se tu nekrokuje, jen se odpaluje

        state.time = 10
        state.ball = Ball(position: center, velocity: Vec2(0, -ArenaRules.launchSpeed))

        // Prst pod kuličkou švihne nahoru.
        let finger = center - Vec2(0, 4)
        XCTAssertTrue(simulation.strike(&state, at: finger, motion: Vec2(0, 300)),
                      "Prst kuličku netrefil, i když byl u ní")
        XCTAssertGreaterThan(state.ball.velocity.y, 0, "Odpal kuličku neposlal nahoru")
        XCTAssertGreaterThan(state.ball.speed, ArenaRules.paddleMinSpeed - 0.001)

        // Hned další švih musí prodleva zahodit.
        XCTAssertFalse(simulation.strike(&state, at: finger, motion: Vec2(0, 300)),
                       "Prodleva mezi odpaly neplatí")

        // Daleký prst netrefí ani po prodlevě.
        state.time += ArenaRules.paddleCooldown + 0.1
        XCTAssertFalse(simulation.strike(&state, at: center + Vec2(80, 0), motion: Vec2(0, 300)),
                       "Prst trefil kuličku přes půl hřiště")
    }

    /// Prak: jeden výstřel, dokud kulička neopustí hráčův telefon. Přesně
    /// tohle pravidlo dělá z režimu míření, ne mačkání.
    func testSlingAllowsOneShotUntilBallLeavesThePhone() {
        let phones = Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2)
        let table = TableBuilder.build(layout: .duel, phones: phones)
        var simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 42),
                                    zones: table.seats.map(\.screenRect))
        var state = GameState(ball: Ball(position: table.bounds.center, velocity: .zero),
                              playerCount: 2)

        // Postav kuličku doprostřed displeje hráče 0.
        let mine = table.seats[0].screenRect
        state.ball = Ball(position: mine.center, velocity: Vec2(0, ArenaRules.launchSpeed))
        state.time = 5

        XCTAssertEqual(simulation.zoneOwner(of: mine.center), 0)
        XCTAssertTrue(simulation.canSling(state, player: 0))
        XCTAssertFalse(simulation.canSling(state, player: 1),
                       "Soupeř nesmí střílet, když má kuličku někdo jiný")

        XCTAssertTrue(simulation.sling(&state, player: 0, direction: Vec2(0, 1), pull: 45))
        XCTAssertEqual(state.ball.speed, ArenaRules.slingMaxSpeed, accuracy: 0.001)

        // Druhý výstřel na stejném displeji už ne.
        XCTAssertFalse(simulation.canSling(state, player: 0))
        XCTAssertFalse(simulation.sling(&state, player: 0, direction: Vec2(0, 1), pull: 45))

        // Až kulička odejde z jeho displeje, prak se dobije.
        state.ball.position = table.seats[1].screenRect.center
        _ = simulation.step(&state, dt: 1.0 / 60)
        XCTAssertFalse(state.slingUsed[0], "Prak se po odchodu kuličky nedobil")
    }

    /// Síla výstřelu roste s natažením a je zastropovaná — přetáhnout se nedá.
    func testSlingPowerScalesWithPullAndClamps() {
        XCTAssertEqual(ArenaRules.slingSpeed(forPull: 0),
                       ArenaRules.slingMinSpeed, accuracy: 0.001)
        XCTAssertEqual(ArenaRules.slingSpeed(forPull: ArenaRules.slingMaxPull),
                       ArenaRules.slingMaxSpeed, accuracy: 0.001)
        XCTAssertEqual(ArenaRules.slingSpeed(forPull: ArenaRules.slingMaxPull * 5),
                       ArenaRules.slingMaxSpeed, accuracy: 0.001,
                       "Delší natažení nesmí přidat sílu")
        XCTAssertGreaterThan(ArenaRules.slingSpeed(forPull: ArenaRules.slingMaxPull / 2),
                             ArenaRules.slingSpeed(forPull: 0))
    }

    /// Náhled dráhy musí zůstat v aréně a po odrazu opravdu zahnout —
    /// jinak by hráč mířil podle lži.
    func testPredictedPathStaysInsideAndBends() {
        let (simulation, _) = makeGame()
        let center = simulation.geometry.bounds.center
        let arena = simulation.geometry.bounds.inset(by: -5)

        let path = simulation.predictPath(from: center, direction: Vec2(0.6, 1))
        XCTAssertGreaterThan(path.count, 2, "Náhled dráhy je prázdný")

        for point in path {
            XCTAssertTrue(arena.contains(point),
                          "Náhled dráhy vede mimo arénu: \(point)")
        }
    }

    /// Rozpis rychlosti podle zadání: dlouho pomalu, pak +25 % základu za okno.
    func testSpeedScheduleMatchesSpec() {
        let base = ArenaRules.launchSpeed
        let hold = ArenaRules.rampHoldSeconds
        let window = ArenaRules.rampWindowSeconds

        // Celou úvodní fázi jede základní rychlostí.
        XCTAssertEqual(ArenaRules.rallyTargetSpeed(elapsed: 0), base, accuracy: 0.001)
        XCTAssertEqual(ArenaRules.rallyTargetSpeed(elapsed: hold), base, accuracy: 0.001)

        // Po jednom okně za koncem pomalé fáze je to +25 %.
        XCTAssertEqual(ArenaRules.rallyTargetSpeed(elapsed: hold + window),
                       base * 1.25, accuracy: 0.001)
        // Po dvou oknech +50 %.
        XCTAssertEqual(ArenaRules.rallyTargetSpeed(elapsed: hold + 2 * window),
                       base * 1.5, accuracy: 0.001)

        // Efekt (power-up) rychlost škáluje.
        XCTAssertEqual(ArenaRules.rallyTargetSpeed(elapsed: 0, scale: 0.3),
                       base * 0.3, accuracy: 0.001)
    }

    /// Výhoz: kulička stojí, dokud odpočet neskončí, pak vyjede. Rozpis
    /// rychlosti se během výhozu nesmí rozjet.
    func testServeFreezeHoldsBallThenReleases() {
        var (simulation, state) = makeGame()
        let start = simulation.geometry.bounds.center
        state.ball = Ball(position: start, velocity: Vec2(ArenaRules.launchSpeed, 0))
        state.serveUntil = state.time + 0.5

        for _ in 0..<24 {   // 0,4 s — pořád ve výhozu
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertLessThan(state.ball.position.distance(to: start), 0.001,
                          "Kulička se během výhozu pohnula")
        XCTAssertEqual(state.rallyElapsed, 0, accuracy: 0.001,
                       "Rozpis rychlosti se rozjel už během výhozu")

        for _ in 0..<30 {   // dalších 0,5 s — odpočet skončil, kulička letí
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertGreaterThan(state.ball.position.distance(to: start), 5,
                             "Kulička po výhozu nevyjela")
    }

    /// V pomalé fázi kulička opravdu jede pomalu (na základní rychlosti), ne víc.
    func testBallStaysSlowDuringHoldPhase() {
        var (simulation, state) = makeGame()
        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0))

        for _ in 0..<600 {   // 10 s — pořád v pomalé fázi
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        // Bez svodu nesmí být rychlejší než základní rychlost (+ malá tolerance).
        XCTAssertLessThan(state.ball.speed, ArenaRules.launchSpeed * 1.05,
                          "Kulička v pomalé fázi zrychlila, i když neměla")
    }

    /// Kulička se nesmí zaseknout — i když ji postavíme skoro nehybnou do rohu,
    /// spodní hranice rychlosti ji zas rozjede.
    func testBallNeverGetsStuck() {
        var (simulation, state) = makeGame()
        let corner = Vec2(simulation.geometry.bounds.minX + 6,
                          simulation.geometry.bounds.minY + 6)
        state.ball = Ball(position: corner, velocity: Vec2(0.001, 0))

        for _ in 0..<30 {
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertGreaterThan(state.ball.speed, ArenaRules.launchSpeed * 0.9,
                             "Kulička zůstala trčet")
    }

    /// Čára je jednorázová — po dotyku kuličky zmizí. Podmínka od uživatele.
    func testStrokeVanishesOnContact() {
        var (simulation, state) = makeGame()
        state.ball = Ball(position: simulation.geometry.bounds.center, velocity: Vec2(200, 0))

        let hit = state.ball.position + Vec2(6, 0)
        state.strokes = [Stroke(id: 42, ownerIndex: 0, kind: .bounce,
                                points: [hit + Vec2(0, -25), hit + Vec2(0, 25)],
                                bornAt: 0, lifetime: 30)]

        XCTAssertEqual(state.strokes.count, 1)
        for _ in 0..<15 {
            _ = simulation.step(&state, dt: 1.0 / 60)
        }
        XCTAssertTrue(state.strokes.isEmpty, "Čára po dotyku kuličky nezmizela")
    }

    /// Svod kuličku chytne, sveze po sobě a na konci vystřelí rychlejší,
    /// než přiletěla — je to útočný nástroj.
    func testRailBoostsTheBall() {
        var (simulation, state) = makeGame()

        state.ball = Ball(position: simulation.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0))
        let speedBefore = state.ball.speed

        // Svod postavíme kuličce přímo do cesty.
        let hitPoint = state.ball.position + Vec2(6, 0)
        state.strokes = [Stroke(id: 1, ownerIndex: 0, kind: .rail,
                                points: [hitPoint + Vec2(0, -25), hitPoint + Vec2(0, 25)],
                                bornAt: 0, lifetime: 10)]

        var caught = false
        var launched = false
        for _ in 0..<240 {   // 4 s stačí i na pomalou jízdu
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .railed = event { caught = true }
                if case .railLaunched = event { launched = true }
            }
            if launched { break }
        }

        XCTAssertTrue(caught, "Kulička se svodu vůbec nechytla")
        XCTAssertTrue(launched, "Jízda po svodu nikdy neskončila vystřelením")
        XCTAssertGreaterThan(state.ball.speed, speedBefore,
                             "Svod kuličku nezrychlil")
        XCTAssertTrue(state.strokes.isEmpty, "Svod se po jízdě nespotřeboval")
    }

    /// Svod stojí 1,5× délky, odraz jen délku — silnější nástroj, vyšší cena.
    func testRailCostsMoreInkThanBounce() {
        let points = [Vec2(0, 0), Vec2(30, 0)]
        let bounce = Stroke(id: 1, ownerIndex: 0, kind: .bounce,
                            points: points, bornAt: 0, lifetime: 7)
        let rail = Stroke(id: 2, ownerIndex: 0, kind: .rail,
                          points: points, bornAt: 0, lifetime: 7)

        XCTAssertEqual(bounce.inkCost, bounce.length, accuracy: 0.001)
        XCTAssertEqual(rail.inkCost, rail.length * StrokeRules.railInkCostMultiplier,
                       accuracy: 0.001)
    }

    /// Comeback: bonusový inkoust nikdy nepřeteče přes kapacitu nádrže.
    func testInkGrantIsCappedAtCapacity() {
        var tank = InkTank()
        XCTAssertTrue(tank.spend(50))

        tank.grant(StrokeRules.inkCapacity)   // víc, než se vejde
        XCTAssertEqual(tank.amount, StrokeRules.inkCapacity, accuracy: 0.001)

        tank.grant(-10)                        // záporný bonus nesmí brát
        XCTAssertEqual(tank.amount, StrokeRules.inkCapacity, accuracy: 0.001)
    }

    /// Přetahování o kuličku: odrazová čára postavená do cesty jízdě kuličku
    /// ze svodu vyrazí — a obě čáry se spotřebují.
    func testBounceStrokeKnocksBallOffRide() {
        var (simulation, state) = makeGame()
        let center = simulation.geometry.bounds.center

        state.ball = Ball(position: center, velocity: Vec2(ArenaRules.launchSpeed, 0))

        // Dlouhý svod nahoru; v jeho půli číhá napříč odrazová čára.
        state.strokes = [
            Stroke(id: 1, ownerIndex: 0, kind: .rail,
                   points: [center + Vec2(6, -15), center + Vec2(6, 45)],
                   bornAt: 0, lifetime: 10),
            Stroke(id: 2, ownerIndex: 1, kind: .bounce,
                   points: [center + Vec2(-4, 20), center + Vec2(16, 20)],
                   bornAt: 0, lifetime: 10),
        ]

        var knockedOut = false
        var launched = false
        for _ in 0..<240 {
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .bouncedOffStroke(_, let id) = event, id == 2 { knockedOut = true }
                if case .railLaunched = event { launched = true }
            }
            if knockedOut { break }
        }

        XCTAssertTrue(knockedOut, "Odrazová čára kuličku z jízdy nevyrazila")
        XCTAssertFalse(launched, "Jízda neměla dojet na konec — byla přerušená")
        XCTAssertNil(state.riding, "Po vyražení nesmí jízda pokračovat")
        XCTAssertTrue(state.strokes.isEmpty, "Obě čáry se měly spotřebovat")
    }

    /// Aréna dne: stejný den = stejný seed pro všechny, jiný den = jiná aréna.
    func testDailySeedIsStableAndDistinct() {
        XCTAssertEqual(DailySeed.value(year: 2026, month: 7, day: 18),
                       DailySeed.value(year: 2026, month: 7, day: 18))
        XCTAssertNotEqual(DailySeed.value(year: 2026, month: 7, day: 18),
                          DailySeed.value(year: 2026, month: 7, day: 19))
        XCTAssertNotEqual(DailySeed.value(year: 2026, month: 7, day: 18), 0)
    }

    /// Kulička s osobností: když se dlouho nikdo nedotkne čáry, letí lehce
    /// zvlněně; čerstvě po doteku letí naprosto rovně.
    func testIdleBallWobblesButFreshBallFliesStraight() {
        // Čerstvý dotek → žádné vlnění.
        var (simFresh, fresh) = makeGame()
        fresh.ball = Ball(position: simFresh.geometry.bounds.center,
                          velocity: Vec2(ArenaRules.launchSpeed, 0))
        fresh.lastStrokeTouch = 0
        for _ in 0..<30 {   // 0,5 s, bez doteku zdí
            _ = simFresh.step(&fresh, dt: 1.0 / 60)
        }
        XCTAssertEqual(fresh.ball.velocity.y, 0, accuracy: 0.001,
                       "Čerstvá kulička se nemá vlnit")

        // Dávno bez doteku → směr se musí hnout.
        var (simIdle, idle) = makeGame()
        idle.ball = Ball(position: simIdle.geometry.bounds.center,
                         velocity: Vec2(ArenaRules.launchSpeed, 0))
        idle.lastStrokeTouch = -100
        for _ in 0..<30 {
            _ = simIdle.step(&idle, dt: 1.0 / 60)
        }
        XCTAssertNotEqual(idle.ball.velocity.y, 0,
                          "Nudící se kulička se má lehce vlnit")
    }

    /// Jízda opravdu kopíruje nakreslený tvar: kulička letí doprava, chytne se
    /// čáry ve tvaru L a vyletí z jejího konce **doleva** — otočená o 180°.
    /// Jednorázový odraz by tohle nikdy nedokázal.
    func testRideFollowsTheDrawnCurve() throws {
        var (simulation, state) = makeGame()
        let center = simulation.geometry.bounds.center

        state.ball = Ball(position: center, velocity: Vec2(ArenaRules.launchSpeed, 0))

        // L: nahoru podél cesty kuličky, pak doleva zpátky proti jejímu směru.
        state.strokes = [Stroke(id: 7, ownerIndex: 0, kind: .rail,
                                points: [center + Vec2(6, -15),
                                         center + Vec2(6, 15),
                                         center + Vec2(-24, 15)],
                                bornAt: 0, lifetime: 10)]

        var exit: Vec2? = nil
        for _ in 0..<240 {
            for event in simulation.step(&state, dt: 1.0 / 60) {
                if case .railLaunched(let at, _) = event { exit = at }
            }
            if exit != nil { break }
        }

        let exitPoint = try XCTUnwrap(exit, "Kulička nedojela na konec L")
        XCTAssertLessThan(exitPoint.distance(to: center + Vec2(-24, 15)), 1,
                          "Kulička nevyjela z konce čáry")
        XCTAssertLessThan(state.ball.velocity.x, 0,
                          "Po L svodu má kulička letět doleva (otočená o 180°)")
        XCTAssertLessThan(abs(state.ball.velocity.y), state.ball.speed * 0.3,
                          "Výstřel z L má být hlavně vodorovný")
    }
}


// MARK: - Pravidla Kuličky (19. 12. 2026)

final class KulickaRulesTests: XCTestCase {

    private func duel() -> Table {
        TableBuilder.build(layout: .duel,
                           phones: Array(repeating: PhoneCatalog.model(identifier: "iPhone16,1")!, count: 2))
    }

    private func stroke(_ id: UInt64, owner: Int, from a: Vec2, to b: Vec2) -> Stroke {
        Stroke(id: id, ownerIndex: owner, kind: .bounce, points: [a, b],
               bornAt: 0, lifetime: StrokeRules.lifetime)
    }

    /// Oblouk se nedá nakreslit: z jakéhokoli tahu je rovná spojnice konců.
    func testEveryStrokeIsStraight() {
        let arc = (0...20).map { i -> Vec2 in
            let t = Double(i) / 20 * Double.pi
            return Vec2(cos(t) * 30, sin(t) * 30)
        }
        XCTAssertEqual(StrokeRules.classify(points: arc), .bounce)
        let shaped = StrokeRules.shape(arc)
        XCTAssertEqual(shaped.count, 2)
        XCTAssertEqual(shaped.first, arc.first)
        XCTAssertEqual(shaped.last, arc.last)
    }

    /// Jeden tah za 5 s skutečného času; nová čára smaže starou.
    func testOneStrokePerCooldownAndNewReplacesOld() {
        var state = GameState(ball: Ball(position: .zero, velocity: .zero), playerCount: 2)

        XCTAssertTrue(state.commit(stroke(1, owner: 0, from: Vec2(0, 0), to: Vec2(20, 0))))
        XCTAssertFalse(state.commit(stroke(2, owner: 0, from: Vec2(0, 5), to: Vec2(20, 5))),
                       "Druhý tah před uplynutím pauzy prošel")
        // Druhý hráč má vlastní pauzu.
        XCTAssertTrue(state.commit(stroke(3, owner: 1, from: Vec2(0, 9), to: Vec2(20, 9))))

        state.realTime += StrokeRules.cooldown - 0.01
        XCTAssertGreaterThan(state.strokeCooldownRemaining(0), 0)
        state.realTime += 0.02
        XCTAssertEqual(state.strokeReadiness(0), 1, accuracy: 1e-9)

        XCTAssertTrue(state.commit(stroke(4, owner: 0, from: Vec2(0, 5), to: Vec2(20, 5))))
        XCTAssertEqual(Set(state.strokes.map(\.id)), [3, 4], "Stará čára hráče 0 nezmizela")
    }

    /// Odmítnutý tah (pauza) nesmí sebrat inkoust.
    func testRefusedStrokeCostsNothing() {
        var state = GameState(ball: Ball(position: .zero, velocity: .zero), playerCount: 2)
        _ = state.commit(stroke(1, owner: 0, from: Vec2(0, 0), to: Vec2(20, 0)))
        let ink = state.ink[0].amount
        _ = state.commit(stroke(2, owner: 0, from: Vec2(0, 0), to: Vec2(40, 0)))
        XCTAssertEqual(state.ink[0].amount, ink)
    }

    /// Duel: hráč na jihu kreslí jen v jižní půlce svého displeje,
    /// půlka u spáry se soupeřem je zakázaná.
    func testDuelDrawZoneIsOuterHalf() {
        let table = duel()
        let south = table.seats[0].screenRect
        let nearSeam = Vec2(south.center.x, south.maxY - 3)
        let nearOwnEdge = Vec2(south.center.x, south.minY + 3)

        XCTAssertFalse(ArenaRules.mayDraw(at: nearSeam, player: 0, table: table))
        XCTAssertTrue(ArenaRules.mayDraw(at: nearOwnEdge, player: 0, table: table))
        // A na soupeřově displeji vůbec.
        XCTAssertFalse(ArenaRules.mayDraw(at: table.seats[1].screenRect.center, player: 0, table: table))
        XCTAssertEqual(table.drawZone(for: table.seats[0]).height, south.height / 2, accuracy: 1e-9)
    }

    /// Délka čáry roste s čekáním: 20 mm hned po pauze, 50 mm po 15 s.
    func testStrokeLengthGrowsWithWaiting() {
        XCTAssertEqual(StrokeRules.lengthAllowed(waited: 4.9), 0)
        XCTAssertEqual(StrokeRules.lengthAllowed(waited: 5), 20, accuracy: 1e-9)
        XCTAssertEqual(StrokeRules.lengthAllowed(waited: 10), 35, accuracy: 1e-9)
        XCTAssertEqual(StrokeRules.lengthAllowed(waited: 60), 50, accuracy: 1e-9)

        var state = GameState(ball: Ball(position: .zero, velocity: .zero), playerCount: 2)
        // Na začátku zápasu jako po pauze: 20 mm.
        XCTAssertEqual(state.strokeLengthAllowance(0), 20, accuracy: 1e-9)
        XCTAssertFalse(state.commit(stroke(1, owner: 0, from: .zero, to: Vec2(30, 0))),
                       "Příliš dlouhá čára prošla")
        state.realTime = 10
        XCTAssertTrue(state.commit(stroke(2, owner: 0, from: .zero, to: Vec2(30, 0))))
    }

    /// Prst táhne dál, čára nedoroste: zkrátí se od začátku, směr drží.
    func testClampKeepsStartAndDirection() {
        let clamped = StrokeRules.clamp([Vec2(10, 10), Vec2(10, 60)], maxLength: 20)
        XCTAssertEqual(clamped[0], Vec2(10, 10))
        XCTAssertEqual(clamped[1].x, 10, accuracy: 1e-9)
        XCTAssertEqual(clamped[1].y, 30, accuracy: 1e-9)
    }

    /// Pong: střed čáry posílá kolmo, konec šikmo ke svému konci.
    func testPongDirectionDependsOnHitPoint() {
        let n = Vec2(0, 1), t = Vec2(1, 0)
        let mid = StrokeRules.pongDirection(normal: n, tangent: t, t: 0.5)
        XCTAssertEqual(mid.x, 0, accuracy: 1e-9)
        XCTAssertEqual(mid.y, 1, accuracy: 1e-9)

        let end = StrokeRules.pongDirection(normal: n, tangent: t, t: 1)
        XCTAssertEqual(atan2(end.x, end.y), StrokeRules.pongMaxAngle, accuracy: 1e-9)
        let start = StrokeRules.pongDirection(normal: n, tangent: t, t: 0)
        XCTAssertEqual(atan2(start.x, start.y), -StrokeRules.pongMaxAngle, accuracy: 1e-9)
    }

    /// V simulaci: kulička přiletí šikmo do středu čáry a odletí kolmo,
    /// ne zrcadlově — úhel příletu nerozhoduje.
    func testBallLeavesStrokeCentreStraight() {
        let table = duel()
        var simulation = Simulation(geometry: ArenaBuilder.build(table: table, seed: 3))
        let c = table.bounds.center
        var state = GameState(ball: Ball(position: c + Vec2(-10.5, 12),
                                         velocity: Vec2(40, -40)),
                              playerCount: 2)
        state.strokes = [stroke(1, owner: 0, from: c + Vec2(-10, 0), to: c + Vec2(10, 0))]

        var bounced = false
        for _ in 0..<240 {
            let events = simulation.step(&state, dt: 1.0 / 120)
            if events.contains(where: { if case .bouncedOffStroke = $0 { return true }; return false }) {
                bounced = true
                break
            }
        }
        XCTAssertTrue(bounced, "Kulička čáru netrefila")
        let v = state.ball.velocity
        XCTAssertGreaterThan(v.y, 0, "Neodrazila se zpátky nahoru")
        XCTAssertLessThan(abs(v.x) / v.length, 0.15, "Ze středu čáry neodletěla kolmo: \(v)")
    }

    /// Céčko: hráč 2 (vpravo) kreslí v pravé půlce, hráči 1 a 3 v levé.
    func testCeeDrawZonesFaceAwayFromNeighbours() {
        let phone = PhoneCatalog.model(identifier: "iPhone16,1")!
        let table = TableBuilder.build(layout: .cee, phones: [phone, phone, phone])
        let two = table.seats[1].screenRect
        XCTAssertTrue(ArenaRules.mayDraw(at: Vec2(two.maxX - 3, two.center.y), player: 1, table: table))
        XCTAssertFalse(ArenaRules.mayDraw(at: Vec2(two.minX + 3, two.center.y), player: 1, table: table))

        let one = table.seats[0].screenRect
        XCTAssertTrue(ArenaRules.mayDraw(at: Vec2(one.minX + 3, one.center.y), player: 0, table: table))
        XCTAssertFalse(ArenaRules.mayDraw(at: Vec2(one.maxX - 3, one.center.y), player: 0, table: table))
    }
}
