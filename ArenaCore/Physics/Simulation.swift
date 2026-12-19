import Foundation

public struct Ball: Equatable, Codable, Sendable {
    public var position: Vec2
    public var velocity: Vec2
    public var radius: Double

    /// Výška nad deskou (mm). **Tohle je třetí rozměr hry.**
    ///
    /// Aréna zůstává ortografická (kamera kolmo shora), protože jen tak
    /// navazují švy mezi telefony — perspektiva by je rozešla, každý hráč
    /// se totiž na stůl dívá odjinud. Výška proto není o kameře, ale
    /// o hratelnosti: kulička ve vzduchu **přeletí nakreslené čáry**.
    public var z: Double = 0

    /// Svislá rychlost (mm/s). Kladná = stoupá.
    public var vz: Double = 0

    public init(position: Vec2, velocity: Vec2,
                radius: Double = ArenaRules.ballRadius,
                z: Double = 0, vz: Double = 0) {
        self.position = position
        self.velocity = velocity
        self.radius = radius
        self.z = z
        self.vz = vz
    }

    /// Vodorovná rychlost. Fyzika letu ji nemění — výška si žije vlastním
    /// životem, takže se dráha po desce nezmění tím, že kulička vyskočí.
    public var speed: Double { velocity.length }

    /// Je kulička dost vysoko, aby přeletěla hráčovy čáry?
    public var isAirborne: Bool { z > ArenaRules.strokeHeight }
}

/// Co se během kroku simulace stalo. Renderer z toho dělá zvuk, otřes a jiskry;
/// pravidla z toho počítají skóre.
public enum GameEvent: Equatable, Sendable {
    case bouncedOffWall(at: Vec2, speed: Double)
    case bouncedOffStroke(at: Vec2, strokeID: UInt64)
    /// Kulička se chytla svodu a začala se po něm vézt.
    case railed(at: Vec2, strokeID: UInt64)
    /// Kulička dosedla na desku po letu vzduchem.
    case landed(at: Vec2, impact: Double)
    /// Někdo vynesl škodicí kartu. `target` je `nil` u karet, které se jen
    /// nabijí hráči do ruky (kaňka do praku).
    case cardPlayed(by: Int, card: SabotageCard, target: Int?)
    /// Schválnost na hráči doběhla.
    case sabotageEnded(on: Int, card: SabotageCard)
    /// Kulička dojela na konec svodu a vystřelila po tečně.
    case railLaunched(at: Vec2, speed: Double)
    /// Zlatonka se objevila v aréně.
    case snitchAppeared(at: Vec2)
    /// Někdo zlatonku trefil a bere odměnu.
    case snitchCaught(by: Int?, reward: SnitchReward, at: Vec2)
    case goal(ownerIndex: Int)
}

/// Jízda po svodu: kulička se drží nakreslené čáry, jede po ní a zrychluje.
/// Místo volného letu ji vede lomená čára — proto tu žije poloha jako
/// vzdálenost podél čáry, ne jako souřadnice.
public struct RidingState: Equatable, Sendable {
    /// Po které čáře kulička jede.
    public var strokeID: UInt64

    /// Kde na čáře je — vzdálenost po lomené čáře od jejího začátku (mm).
    public var arclength: Double

    /// +1 = po směru kreslení, −1 = proti němu.
    public var direction: Double

    /// Aktuální rychlost jízdy (mm/s). Během jízdy roste.
    public var speed: Double

    public init(strokeID: UInt64, arclength: Double, direction: Double, speed: Double) {
        self.strokeID = strokeID
        self.arclength = arclength
        self.direction = direction
        self.speed = speed
    }
}

/// Celý stav hry v jednom balíčku. Vlastní ho host; klientům se posílá
/// jako snímek a oni ho jen vykreslují.
public struct GameState: Equatable, Sendable {
    /// Herní čas — **zpomaluje se u branky** (slow-mo). Podle něj stárnou
    /// čáry a kaňky, protože ty patří ke hře.
    public var time: Double = 0

    /// Skutečný čas od začátku zápasu. Neběží pomaleji u branky, takže
    /// „5 sekund" znamená pět sekund i uprostřed obrany. Podle něj se měří
    /// stropy škodicích karet.
    public var realTime: Double = 0
    public var ball: Ball
    public var strokes: [Stroke] = []
    public var ink: [InkTank]
    public var lives: [Int]

    /// Od kdy (`realTime`) smí hráč položit další čáru — `StrokeRules.cooldown`.
    public var strokeReadyAt: [Double]

    /// Spodní hranice rychlosti kuličky. Kulička nikdy nejede pomaleji — proto
    /// se nemůže zaseknout. Roste podle rozpisu (`ArenaRules.rallyTargetSpeed`).
    public var rallySpeed: Double

    /// Jak dlouho běží aktuální výměna (s). Řídí rozpis rychlosti. Reset po gólu.
    public var rallyElapsed: Double = 0

    /// Dočasný násobek rychlosti pro efekty (např. power-up „zpomal na 8 s" = 0.3).
    /// Základ pro budoucí ficury; ve výchozím stavu 1.0 = beze změny.
    public var speedScale: Double = 1

    /// Do kdy (herní čas) je kulička zmražená na výhozu. Inkoust se mezitím
    /// dobíjí a čáry stárnou — předkreslit si obranu je legitimní příprava.
    /// 0 = žádný výhoz neběží.
    public var serveUntil: Double = 0

    /// Probíhající jízda po svodu. `nil` = kulička letí volně.
    public var riding: RidingState? = nil

    /// Kdy se kuličky naposledy dotkla hráčova čára (herní čas). Řídí vlnění
    /// „nudící se" kuličky (`ArenaRules.idleWobble…`).
    public var lastStrokeTouch: Double = 0

    /// Kdy byla kulička naposledy odpálena prstem (herní čas) — hlídá prodlevu
    /// mezi odpaly, aby se nedala prstem „nést" přes hřiště.
    public var lastPaddleHit: Double = -100

    /// Kdo už v prakovém režimu vystřelil a čeká, až kulička opustí jeho
    /// telefon. Jeden výstřel na návštěvu — proto se musí mířit, ne mačkat.
    public var slingUsed: [Bool]

    /// Zlatonka a odměna, kterou právě někdo drží.
    public var snitch = Snitch()

    /// Kaňky rozplácnuté po hřišti. Nezasahují do fyziky, jen zakrývají výhled.
    public var blots: [Blot] = []

    // MARK: - Škodicí karty

    /// Nabití karet každého hráče (0…1). Roste jen z **přebytku** inkoustu,
    /// tedy až když má hráč plnou nádrž.
    public var cardCharge: [Double]

    /// Kterou kartu má hráč vybranou. Nabité může mít všechny, ale vystřelí
    /// jen tu vybranou — proto je volba součástí taktiky.
    public var selectedCard: [SabotageCard?]

    /// Schválnosti, které právě někoho postihují (index = postižený hráč).
    public var sabotage: [ActiveSabotage?]

    /// Na čím displeji byla kulička v minulém kroku — z toho se pozná
    /// okamžik „kulička mi odešla", který kartu spouští.
    public var lastBallZone: Int? = nil

    /// Čeká hráč na to, až vystřelí kaňku z praku? (karta `slungBlot`)
    public var blotArmed: [Bool]

    /// Kdy naposledy který hráč hodil kaňku (herní čas) — kvůli prodlevě.
    public var lastBlotThrow: [Double] = []

    /// Co odměna dělá s brankou každého hráče. Maže se s každým gólem.
    public var goalEffects: [GoalEffect]

    /// Kdo drží sérii a kolik gólů po sobě dal. Série zrychluje kuličku.
    public var streakOwner: Int? = nil
    public var streakCount: Int = 0

    /// Kdo se kuličky naposledy dotkl (čára, pálka, prak). Podle toho se
    /// určí střelec, když padne gól — funguje i pro víc než dva hráče.
    public var lastTouchedBy: Int? = nil

    /// Kolik hráčů je pořád ve hře.
    public var alivePlayers: [Int] {
        lives.indices.filter { lives[$0] > 0 }
    }

    public init(ball: Ball, playerCount: Int, livesEach: Int = 3) {
        self.ball = ball
        self.ink = Array(repeating: InkTank(), count: playerCount)
        self.lives = Array(repeating: livesEach, count: playerCount)
        self.strokeReadyAt = Array(repeating: 0, count: playerCount)
        self.slingUsed = Array(repeating: false, count: playerCount)
        self.goalEffects = Array(repeating: GoalEffect(), count: playerCount)
        self.lastBlotThrow = Array(repeating: -100, count: playerCount)
        self.cardCharge = Array(repeating: 0, count: playerCount)
        self.selectedCard = Array(repeating: nil, count: playerCount)
        self.sabotage = Array(repeating: nil, count: playerCount)
        self.blotArmed = Array(repeating: false, count: playerCount)
        self.rallySpeed = ArenaRules.launchSpeed
    }

    /// Kolik sekund ještě hráč čeká na další tah (0 = může kreslit).
    public func strokeCooldownRemaining(_ player: Int) -> Double {
        guard strokeReadyAt.indices.contains(player) else { return 0 }
        return max(0, strokeReadyAt[player] - realTime)
    }

    /// Jak je hráč daleko s nabíjením tahu, 0 → 1 (1 = připraveno).
    public func strokeReadiness(_ player: Int) -> Double {
        guard StrokeRules.cooldown > 0 else { return 1 }
        return 1 - min(1, strokeCooldownRemaining(player) / StrokeRules.cooldown)
    }

    /// Kolik mm smí mít hráčova příští čára (0 = ještě běží pauza).
    public func strokeLengthAllowance(_ player: Int) -> Double {
        guard strokeReadyAt.indices.contains(player) else { return 0 }
        let lastStroke = strokeReadyAt[player] - StrokeRules.cooldown
        return StrokeRules.lengthAllowed(waited: realTime - lastStroke)
    }

    /// Položí hráčovu čáru, pokud smí: uplynula pauza a má inkoust.
    /// Předchozí čáru téhož hráče smaže (`oneStrokeAtATime`) a spustí pauzu.
    /// Vrátí `false` a nic nezmění, když položit nejde.
    public mutating func commit(_ stroke: Stroke) -> Bool {
        let player = stroke.ownerIndex
        guard ink.indices.contains(player),
              strokeCooldownRemaining(player) <= 0 else { return false }
        if StrokeRules.usesInk {
            guard ink[player].spend(stroke.inkCost) else { return false }
        } else {
            // Délku hlídá čekání; malá rezerva na zaokrouhlení z prstu.
            guard stroke.length <= strokeLengthAllowance(player) + 0.5 else { return false }
        }

        if StrokeRules.oneStrokeAtATime {
            let mine = Set(strokes.filter { $0.ownerIndex == player }.map(\.id))
            if let ride = riding, mine.contains(ride.strokeID) { riding = nil }
            strokes.removeAll { mine.contains($0.id) }
        }
        strokes.append(stroke)
        strokeReadyAt[player] = realTime + StrokeRules.cooldown
        return true
    }

    /// Má tenhle hráč právě teď nabito na svou vybranou kartu?
    public func canPlayCard(_ player: Int) -> Bool {
        guard cardCharge.indices.contains(player),
              let card = selectedCard[player] else { return false }
        return cardCharge[player] >= card.cost
    }

    /// Postihuje hráče zrovna nějaká karta?
    public func sabotage(on player: Int) -> SabotageCard? {
        guard sabotage.indices.contains(player) else { return nil }
        return sabotage[player]?.card
    }

    /// Hodí kaňku na dané místo. Vrátí `false`, když hráč nemá inkoust
    /// nebo mu ještě neuběhla prodleva.
    ///
    /// Kaňka **nesmí zasahovat do fyziky** — je to jen clona přes výhled
    /// (viz `Blot`). Proto se tu nic nepočítá, jen se zapíše do stavu.
    public mutating func throwBlot(by player: Int, at point: Vec2,
                                   id: UInt64, seed: UInt64) -> Bool {
        guard ink.indices.contains(player),
              lastBlotThrow.indices.contains(player),
              time >= lastBlotThrow[player] + BlotRules.cooldown,
              ink[player].spend(BlotRules.inkCost) else { return false }

        blots.append(Blot(id: id, thrownBy: player, position: point,
                          radius: BlotRules.radius, bornAt: time, seed: seed))
        lastBlotThrow[player] = time
        return true
    }

    /// Zaznamená gól: střelci povyroste série, inkasujícímu spadne na nulu.
    /// Střelec se bere z posledního doteku; ve dvou hráčích je to prostě
    /// ten druhý, i když se kulička odrazila jen od zdí.
    public mutating func recordGoal(concededBy loser: Int) {
        let scorer = (lastTouchedBy != loser ? lastTouchedBy : nil)
            ?? (lives.count == 2 ? (loser == 0 ? 1 : 0) : nil)

        if let scorer {
            streakCount = (streakOwner == scorer) ? streakCount + 1 : 1
            streakOwner = scorer
        } else {
            streakCount = 0
            streakOwner = nil
        }
        if streakOwner == loser {
            streakCount = 0
            streakOwner = nil
        }
    }

    /// Nová výměna po gólu — rychlost zase od úplného začátku rozpisu.
    public mutating func resetRally() {
        rallyElapsed = 0
        rallySpeed = ArenaRules.launchSpeed
        riding = nil
        lastStrokeTouch = time   // vlnění se počítá od nového rozehrání
        slingUsed = Array(repeating: false, count: slingUsed.count)
        lastTouchedBy = nil

        // Odměna od zlatonky platí do gólu — teď tedy končí. A zlatonka
        // se může znovu objevit, až výměna zase chvíli poběží.
        goalEffects = Array(repeating: GoalEffect(), count: goalEffects.count)
        snitch = Snitch(isAlive: false, spawnedAt: 0, seed: snitch.seed)

        // Kulička hoří podle rozjeté série.
        speedScale = ArenaRules.streakScale(streakCount)
    }
}

/// Fyzika a pravidla. Deterministické: ze stejného stavu a stejného `dt`
/// vyjde vždycky totéž — jinak by se hostovi a klientům rozešla simulace.
public struct Simulation {

    public let geometry: ArenaGeometry

    /// Sandbox režim (God View): branky se chovají jako zeď — kulička se od nich
    /// odrazí, žádné góly, žádný reset. Aby šlo v klidu ladit pohyb a kreslení,
    /// když u telefonu není nikdo, kdo by bránil.
    public var goalsAreSolid: Bool = false

    /// Displeje jednotlivých hráčů ve světě (mm) — `table.seats[i].screenRect`.
    /// Podle nich se pozná, na čím telefonu kulička zrovna je: prak se dobíjí,
    /// až mu kulička z displeje odejde.
    public var zones: [Rect] = []

    public init(geometry: ArenaGeometry, goalsAreSolid: Bool = false, zones: [Rect] = []) {
        self.geometry = geometry
        self.goalsAreSolid = goalsAreSolid
        self.zones = zones
    }

    /// Na čím telefonu bod leží. `nil` = ve spáře mezi telefony (mrtvý pás),
    /// kde kulička nepatří nikomu.
    public func zoneOwner(of point: Vec2) -> Int? {
        zones.firstIndex { $0.contains(point) }
    }

    /// Statická geometrie pro kolize. V sandboxu přidá i celé otvory branek,
    /// takže je pole uzavřené a kulička nikdy nevypadne ven.
    private var collisionSegments: [Segment] {
        goalsAreSolid
            ? geometry.allStaticSegments + geometry.goals.map(\.hole)
            : geometry.allStaticSegments
    }

    /// Zástěny, které dozdívají otvor kolem vrat. Otvor ve zdi je vyříznutý
    /// na největší možnou branku, takže když jsou vrata užší nebo posunutá,
    /// musí se zbytek zavřít — jinak by kulička utekla vedle branky.
    private func shutters(_ state: GameState) -> [Segment] {
        var result: [Segment] = []
        for goal in geometry.goals {
            let effect = state.goalEffects.indices.contains(goal.ownerIndex)
                ? state.goalEffects[goal.ownerIndex]
                : GoalEffect()
            let mouth = goal.currentMouth(effect: effect, time: state.time)

            // Otvor i vrata leží na jedné přímce, takže stačí porovnat konce
            // podél osy a dozdít, co vyčnívá.
            let axis = goal.along
            let holeStart = goal.hole.a.dot(axis) < goal.hole.b.dot(axis) ? goal.hole.a : goal.hole.b
            let holeEnd = holeStart == goal.hole.a ? goal.hole.b : goal.hole.a
            let mouthStart = mouth.a.dot(axis) < mouth.b.dot(axis) ? mouth.a : mouth.b
            let mouthEnd = mouthStart == mouth.a ? mouth.b : mouth.a

            if (mouthStart - holeStart).dot(axis) > 0.01 {
                result.append(Segment(holeStart, mouthStart))
            }
            if (holeEnd - mouthEnd).dot(axis) > 0.01 {
                result.append(Segment(mouthEnd, holeEnd))
            }
        }
        return result
    }

    /// Vrata všech branek tak, jak právě stojí (s odměnami zlatonky).
    public func currentGoals(_ state: GameState) -> [(goal: Goal, mouth: Segment)] {
        geometry.goals.map { goal in
            let effect = state.goalEffects.indices.contains(goal.ownerIndex)
                ? state.goalEffects[goal.ownerIndex]
                : GoalEffect()
            return (goal, goal.currentMouth(effect: effect, time: state.time))
        }
    }

    /// Jak blízko je kulička nejbližší brance, přepočteno na běh času.
    ///
    /// Když se blíží k brance, čas se zpomalí, aby hráč stihl zareagovat
    /// a nakreslit obranu. Ve zbytku pole běží hra naplno.
    public func timeScale(for ball: Ball) -> Double {
        let radius = geometry.slowMotionRadius
        guard radius > 0 else { return 1 }

        let nearest = geometry.goals
            .map { $0.center.distance(to: ball.position) }
            .min() ?? .infinity

        guard nearest < radius else { return 1 }

        let t = nearest / radius       // 0 = v brance, 1 = na hranici dosahu
        return ArenaRules.slowMotionScale
            + (1 - ArenaRules.slowMotionScale) * smoothstep(t)
    }

    /// Posune hru o `dt` sekund reálného času.
    @discardableResult
    public mutating func step(_ state: inout GameState, dt: Double) -> [GameEvent] {
        var events: [GameEvent] = []

        state.realTime += dt

        let scaled = dt * timeScale(for: state.ball)
        state.time += scaled

        // Výhoz: kulička stojí, dokud odpočet neskončí. Rozpis rychlosti se
        // nerozjíždí (rallyElapsed stojí), ale inkoust se dobíjí a čáry stárnou,
        // takže se dá mezitím připravit obrana.
        if state.time < state.serveUntil {
            for index in state.ink.indices {
                state.ink[index].refill(dt: scaled)
            }
            state.strokes.removeAll { !$0.isAlive(at: state.time) }
            return events
        }

        // Rychlost podle rozpisu: dlouho pomalu, pak plynule přidávat.
        // Běží v reálném čase (ne zpomaleném), ať náběh drží i během slow-mo.
        state.rallyElapsed += dt
        state.rallySpeed = ArenaRules.rallyTargetSpeed(elapsed: state.rallyElapsed,
                                                       scale: state.speedScale)

        // Inkoust se plní a jeho **přebytek** nabíjí karty.
        for index in state.ink.indices {
            let overflow = state.ink[index].refill(dt: scaled)
            if overflow > 0, state.cardCharge.indices.contains(index) {
                state.cardCharge[index] = min(1, state.cardCharge[index]
                    + overflow / CardRules.chargeFromOverflow)
            }
        }
        state.strokes.removeAll { !$0.isAlive(at: state.time) }
        state.blots.removeAll { !$0.isAlive(at: state.time) }
        rechargeSlings(&state)
        updateSnitch(&state, events: &events)
        updateSabotage(&state, events: &events)

        // Jízda po svodu: kuličku vede čára, ne volný let. Kolize ani góly se
        // neřeší — čáru nakreslil hráč uvnitř hřiště a gól může padnout až po
        // vystřelení z konce.
        if state.riding != nil {
            advanceRide(&state, dt: scaled, events: &events)
            return events
        }

        advanceHeight(&state, dt: scaled, events: &events)

        // Kulička s osobností: když se jí dlouho nikdo nevěnuje, začne se
        // lehce vlnit. Deterministicky z herního času — hostovi i klientům
        // vyjde stejně, síť se nerozejde. Rotace nemění rychlost, jen směr.
        if state.time - state.lastStrokeTouch > ArenaRules.idleWobbleAfterSeconds {
            let rate = sin(state.time * 1.7) * ArenaRules.idleWobbleRate
            state.ball.velocity = state.ball.velocity.rotated(by: rate * scaled)
        }

        // Krok se dělí tak, aby se kulička nikdy neposunula o víc než o svůj
        // poloměr. Jinak by při vysoké rychlosti proletěla zdí, aniž by se jí dotkla.
        let travel = state.ball.speed * scaled
        let substeps = max(1, Int((travel / (state.ball.radius * 0.8)).rounded(.up)))
        let subDt = scaled / Double(substeps)

        for _ in 0..<substeps {
            state.ball.position += state.ball.velocity * subDt

            // V sandboxu se góly nepočítají — branky jsou zapečetěné jako zeď.
            if !goalsAreSolid, let goal = goalCrossed(by: state.ball, in: state) {
                state.recordGoal(concededBy: goal.ownerIndex)
                events.append(.goal(ownerIndex: goal.ownerIndex))
                return events
            }

            resolveCollisions(&state, events: &events)

            // Kulička se právě chytla svodu — zbytek kroku už řídí jízda.
            if state.riding != nil { break }
        }

        // Během jízdy rychlost vlastní svod; podlaha by ji přepsala.
        if state.riding == nil {
            enforceSpeedFloor(&state.ball, floor: state.rallySpeed)
            clampSpeed(&state.ball, to: ArenaRules.maxSpeed)
        }
        return events
    }

    /// Posune jízdu po svodu o `dt` (herního času). Kulička po čáře zrychluje;
    /// na konci čáry vystřelí po tečně a svod se tím spotřebuje. Když čára
    /// mezitím vyprší, jízda prostě skončí a kulička letí dál, jak jela.
    private func advanceRide(_ state: inout GameState, dt: Double, events: inout [GameEvent]) {
        guard var ride = state.riding,
              let stroke = state.strokes.first(where: { $0.id == ride.strokeID }) else {
            state.riding = nil
            return
        }

        ride.speed = min(StrokeRules.railMaxSpeed,
                         ride.speed + StrokeRules.railRideAcceleration * dt)
        ride.arclength += ride.speed * ride.direction * dt

        let total = stroke.length
        if ride.arclength <= 0 || ride.arclength >= total {
            // Konec čáry: vystřelit po tečně, svod zmizí — je spotřebovaný.
            let endS = min(max(0, ride.arclength), total)
            guard let end = stroke.sample(atArclength: endS) else {
                state.riding = nil
                return
            }
            let heading = end.tangent * ride.direction
            state.ball.position = end.point
            state.ball.velocity = heading * min(StrokeRules.railMaxSpeed,
                                                ride.speed * StrokeRules.railExitBoost)

            // **Svod je rampa.** Konec zahnuté čáry kuličku vynese do vzduchu,
            // takže přeletí čáry, které jí stojí v cestě. Čím rychlejší jízda,
            // tím vyšší oblouk — dlouhý svod je tedy útok i výškou.
            let charge = min(1, ride.speed / StrokeRules.railMaxSpeed)
            state.ball.vz = ArenaRules.railLaunchLift * (0.45 + 0.55 * charge)

            state.riding = nil
            state.lastStrokeTouch = state.time
            state.strokes.removeAll { $0.id == stroke.id }
            events.append(.railLaunched(at: end.point, speed: state.ball.speed))
            return
        }

        guard let sample = stroke.sample(atArclength: ride.arclength),
              geometry.bounds.inset(by: state.ball.radius).contains(sample.point) else {
            // Čára vede ven z hřiště — pusť kuličku, chytí ji normální kolize.
            state.riding = nil
            return
        }

        state.ball.position = sample.point
        state.ball.velocity = sample.tangent * (ride.speed * ride.direction)
        state.riding = ride

        // Přetahování o kuličku: odrazová čára postavená jízdě do cesty
        // kuličku ze svodu vyrazí. Obě čáry se tím spotřebují — obránce
        // obětoval tah, útočník přišel o rozjetý svod. Bez tohohle by byla
        // jízda nepřerušitelná a působila nefér.
        for blocker in state.strokes where blocker.kind == .bounce {
            for segment in blocker.segments {
                guard let hit = contact(ball: state.ball, segment: segment) else { continue }

                push(&state.ball, outOf: hit)
                state.ball.velocity = state.ball.velocity
                    .reflected(normal: hit.normal) * StrokeRules.bounceRestitution
                state.riding = nil
                state.lastStrokeTouch = state.time
                state.strokes.removeAll { $0.id == blocker.id || $0.id == stroke.id }
                events.append(.bouncedOffStroke(at: hit.point, strokeID: blocker.id))
                return
            }
        }
    }

    /// Odpal prstem (pálkovací režim). Vrátí `true`, když prst kuličku trefil.
    ///
    /// `motion` je pohyb prstu za poslední snímek (mm/s). Směr odpalu míchá
    /// **kam prst švihl** a **odkud od prstu kulička leží** — švihnutí tak
    /// určuje směr, ale kulička nikdy neproletí prstem skrz. Slabé ťuknutí
    /// pošle kuličku pryč od prstu; prudké švihnutí ji vystřelí po švihu.
    @discardableResult
    public func strike(_ state: inout GameState, at finger: Vec2, motion: Vec2,
                       player: Int? = nil) -> Bool {
        guard state.time >= state.lastPaddleHit + ArenaRules.paddleCooldown,
              state.time >= state.serveUntil else { return false }

        let toBall = state.ball.position - finger
        guard toBall.length < ArenaRules.paddleReach + state.ball.radius else { return false }

        let away = toBall.length > 1e-6 ? toBall.normalized : -motion.normalized
        let swing = motion.length
        let direction = swing > 1e-6
            ? (away + motion.normalized * 1.4).normalized
            : away

        // Karty: obrácený odpal pošle kuličku na druhou stranu, těžká kulička
        // ubere ráně na síle.
        let hitter = player ?? zoneOwner(of: finger)
        let sign = aimSign(for: hitter, in: state)
        let weight = heaviness(for: hitter, in: state)

        let speed = min(ArenaRules.paddleMaxSpeed,
                        max(ArenaRules.paddleMinSpeed, swing * ArenaRules.paddlePower)) * weight

        state.ball.velocity = direction * speed * sign
        state.lastPaddleHit = state.time
        state.lastStrokeTouch = state.time   // odpal se počítá jako pozornost
        state.riding = nil                   // odpal kuličku strhne i ze svodu
        state.lastTouchedBy = player ?? zoneOwner(of: finger)
        return true
    }

    // MARK: - Výška

    /// Posune kuličku ve svislé ose. Výška je **nezávislá na dráze po desce** —
    /// výskok nezmění, kam kulička letí, jen jestli po cestě něco přeletí.
    /// Díky tomu zůstala celá dosavadní fyzika beze změny.
    private func advanceHeight(_ state: inout GameState, dt: Double,
                               events: inout [GameEvent]) {
        guard state.ball.z > 0 || state.ball.vz != 0 else { return }

        state.ball.vz -= ArenaRules.gravity * dt
        state.ball.z += state.ball.vz * dt

        guard state.ball.z <= 0 else { return }

        // Dopad na desku.
        let impact = abs(state.ball.vz)
        state.ball.z = 0
        if impact > ArenaRules.landingCutoff {
            state.ball.vz = impact * ArenaRules.landingRestitution
        } else {
            state.ball.vz = 0
        }
        events.append(.landed(at: state.ball.position, impact: impact))
    }

    // MARK: - Škodicí karty

    /// Spouští a ukončuje karty.
    ///
    /// **Spoušť je odchod kuličky z hráčova displeje.** Nic jiného by nešlo:
    /// na soupeřův telefon hráč nedosáhne, takže jediné, co k němu doputuje,
    /// je kulička — a s ní i schválnost. Karta pak platí, dokud je kulička
    /// u postiženého (nebo do stropu, který má karta sama).
    private func updateSabotage(_ state: inout GameState, events: inout [GameEvent]) {
        let zone = zoneOwner(of: state.ball.position)
        defer { state.lastBallZone = zone }

        // Doběhlé karty: buď vypršel strop, nebo kulička odešla od postiženého.
        for player in state.sabotage.indices {
            guard let active = state.sabotage[player] else { continue }
            let expired = active.hasExpired(at: state.realTime)
            let ballLeft = active.card.maximumDuration == nil
                && zone != nil && zone != player
                && state.lastBallZone == player
            if expired || ballLeft {
                state.sabotage[player] = nil
                events.append(.sabotageEnded(on: player, card: active.card))
            }
        }

        // Spuštění: kulička právě odešla z displeje hráče, který má nabito.
        guard let previous = state.lastBallZone, previous != zone,
              state.selectedCard.indices.contains(previous),
              let card = state.selectedCard[previous],
              state.canPlayCard(previous) else { return }

        // Kaňka se nespouští sama — jen se hráči „nabije do praku".
        if card == .slungBlot {
            state.cardCharge[previous] -= card.cost
            state.blotArmed[previous] = true
            events.append(.cardPlayed(by: previous, card: card, target: nil))
            return
        }

        // Cíl je ten, komu kulička letí; když letí do mrtvého pásu mezi
        // telefony, počká se, až někam dorazí.
        guard let target = zone, target != previous else { return }

        state.cardCharge[previous] -= card.cost
        state.sabotage[target] = ActiveSabotage(card: card, from: previous,
                                                startedAt: state.realTime)
        events.append(.cardPlayed(by: previous, card: card, target: target))
    }

    /// Otočí odpal, když je hráč pod kartou `reversedAim`.
    private func aimSign(for player: Int?, in state: GameState) -> Double {
        guard let player, state.sabotage(on: player) == .reversedAim else { return 1 }
        return -1
    }

    /// Násobek účinku odpalu/odrazu — těžká kulička se hůř posílá pryč.
    private func heaviness(for player: Int?, in state: GameState) -> Double {
        guard let player, state.sabotage(on: player) == .heavyBall else { return 1 }
        return 0.45
    }

    // MARK: - Zlatonka

    /// Objeví zlatonku, když výměna dost dlouho drží, a řeší její trefu.
    ///
    /// Odměnu bere ten, kdo se kuličky naposledy dotkl. Když se nikdo nedotkl
    /// (kulička jen lítala mezi zdmi), odměna propadne — zlatonka je za hru,
    /// ne za čekání.
    private func updateSnitch(_ state: inout GameState, events: inout [GameEvent]) {
        guard !state.snitch.isAlive else {
            let position = state.snitch.position(at: state.time, in: geometry.bounds)
            let reach = ArenaRules.snitchRadius + state.ball.radius
            guard position.distance(to: state.ball.position) < reach else { return }

            state.snitch.isAlive = false
            guard let winner = state.lastTouchedBy,
                  state.goalEffects.indices.contains(winner) else { return }

            let reward = SnitchReward.allCases.randomElement() ?? .wideOpponents
            let effects = reward.effects
            for player in state.goalEffects.indices {
                state.goalEffects[player] = (player == winner) ? effects.mine : effects.others
            }
            events.append(.snitchCaught(by: winner, reward: reward, at: position))
            return
        }

        // Zlatonka je odměna za vydrženou výměnu — objeví se až po chvíli
        // a jen jednou za rozehrání.
        guard state.snitch.spawnedAt == 0,
              state.rallyElapsed > ArenaRules.snitchAppearsAfter else { return }

        state.snitch.isAlive = true
        state.snitch.spawnedAt = state.time
        events.append(.snitchAppeared(
            at: state.snitch.position(at: state.time, in: geometry.bounds)))
    }

    // MARK: - Prak

    /// Smí tenhle hráč právě teď vystřelit z praku? Musí mít kuličku na svém
    /// displeji a nesmí ji mít „vystřílenou" (jeden výstřel na návštěvu).
    public func canSling(_ state: GameState, player: Int) -> Bool {
        guard state.time >= state.serveUntil,
              state.slingUsed.indices.contains(player),
              !state.slingUsed[player] else { return false }
        return zoneOwner(of: state.ball.position) == player
    }

    /// Výstřel z praku. `direction` je směr letu (ne směr natažení — otočení
    /// řeší vstupní vrstva), `pull` je délka natažení v mm.
    @discardableResult
    public func sling(_ state: inout GameState, player: Int,
                      direction: Vec2, pull: Double) -> Bool {
        guard canSling(state, player: player), direction.length > 1e-6 else { return false }

        state.ball.velocity = direction.normalized * ArenaRules.slingSpeed(forPull: pull)
        state.slingUsed[player] = true
        state.riding = nil                   // prak kuličku strhne i ze svodu
        state.lastStrokeTouch = state.time
        state.lastTouchedBy = player
        return true
    }

    /// Dobije prak každému, komu kulička odešla z displeje. Tohle je celé
    /// pravidlo „jeden výstřel, dokud míček neopustí tvůj telefon".
    private func rechargeSlings(_ state: inout GameState) {
        let owner = zoneOwner(of: state.ball.position)
        for player in state.slingUsed.indices where owner != player {
            state.slingUsed[player] = false
        }
    }

    /// Kudy kulička poletí, když ji teď vystřelíš. Počítá i odrazy od zdí,
    /// takže se dá mířit „přes bandu" — v tom je celá radost z míření.
    ///
    /// Čáry hráčů se do náhledu **nezapočítávají**: jsou pomíjivé a náhled by
    /// sliboval dráhu, která do vteřiny neplatí.
    public func predictPath(from start: Vec2, direction: Vec2,
                            distance: Double = ArenaRules.slingPreviewDistance,
                            radius: Double = ArenaRules.ballRadius) -> [Vec2] {
        guard direction.length > 1e-6 else { return [] }

        var position = start
        var heading = direction.normalized
        var travelled = 0.0
        var path: [Vec2] = [start]
        let step = max(0.5, radius * 0.7)

        while travelled < distance {
            position += heading * step
            travelled += step

            // Gól ukončí náhled — dál už dráha nepokračuje.
            if !goalsAreSolid, geometry.goals.contains(where: { goal in
                let toBall = position - goal.center
                guard toBall.dot(goal.outward) > 0 else { return false }
                return abs(toBall.dot(goal.outward.perpendicular))
                    < ArenaRules.goalWidth / 2 + radius
            }) {
                path.append(position)
                break
            }

            for segment in collisionSegments {
                let closest = segment.closestPoint(to: position)
                let offset = position - closest
                let distanceToWall = offset.length
                guard distanceToWall < radius else { continue }

                let normal = distanceToWall > 1e-6 ? offset / distanceToWall : segment.normal
                position += normal * (radius - distanceToWall + 0.01)
                heading = heading.reflected(normal: normal).normalized
                path.append(position)
                break
            }
        }

        path.append(position)
        return path
    }

    /// Nedovolí kuličce klesnout pod aktuální sílu výměny. Když skoro stojí
    /// (zapadlá do rohu), nakopne ji směrem do hřiště — nikdy nezůstane trčet.
    private func enforceSpeedFloor(_ ball: inout Ball, floor: Double) {
        guard ball.speed < floor else { return }
        let direction = ball.speed > 1e-3
            ? ball.velocity.normalized
            : (geometry.bounds.center - ball.position).normalized
        ball.velocity = direction * floor
    }

    // MARK: - Gól

    /// Kulička dala gól, když se dostala za **aktuální** vrata branky
    /// (tedy tam, kde branka po odměnách od zlatonky opravdu je).
    private func goalCrossed(by ball: Ball, in state: GameState) -> Goal? {
        currentGoals(state).first { goal, mouth in
            let center = (mouth.a + mouth.b) / 2
            let toBall = ball.position - center
            // Je za čárou branky…
            guard toBall.dot(goal.outward) > 0 else { return false }
            // …a zároveň v jejím rozpětí, ne někde v rohu vedle.
            return abs(toBall.dot(goal.along)) < mouth.length / 2 + ball.radius
        }?.goal
    }

    // MARK: - Kolize

    private func resolveCollisions(_ state: inout GameState, events: inout [GameEvent]) {
        // Nejdřív pevná geometrie plus zástěny kolem pohyblivých vrat…
        for segment in collisionSegments + shutters(state) {
            guard let hit = contact(ball: state.ball, segment: segment) else { continue }

            push(&state.ball, outOf: hit)
            state.ball.velocity = state.ball.velocity
                .reflected(normal: hit.normal) * ArenaRules.wallRestitution

            events.append(.bouncedOffWall(at: hit.point, speed: state.ball.speed))
        }

        // …a pak hráčovy čáry. Odrazová čára je **jednorázová**: dotyk, odraz,
        // pryč. Svod kuličku **chytne do jízdy** — spotřebuje se až vystřelením
        // z konce (advanceRide).
        //
        // Čáry jsou nízké: kulička letící vzduchem je **přeletí**. Tohle je
        // celá nová taktika — vysokou ranou se obejde nakreslená obrana.
        guard !state.ball.isAirborne else { return }

        var consumed: Set<UInt64> = []
        for stroke in state.strokes {
            if consumed.contains(stroke.id) { continue }
            for segment in stroke.segments {
                guard let hit = contact(ball: state.ball, segment: segment) else { continue }

                push(&state.ball, outOf: hit)

                state.lastStrokeTouch = state.time
                state.lastTouchedBy = stroke.ownerIndex

                switch stroke.kind {
                case .bounce:
                    // Karty zasahují právě tady: `reversedAim` odraz otočí
                    // na druhou stranu, `heavyBall` mu ubere na síle.
                    let sign = aimSign(for: stroke.ownerIndex, in: state)
                    let weight = heaviness(for: stroke.ownerIndex, in: state)

                    if StrokeRules.pongBounce, stroke.segments.count == 1 {
                        // Pong: směr podle místa zásahu. Normála je kolmice
                        // na čáru na straně, odkud kulička přiletěla (i když
                        // trefila samý konec čáry).
                        var normal = segment.normal
                        let side = (state.ball.position - hit.point).dot(normal)
                        if side < -1e-9 || (abs(side) <= 1e-9 && state.ball.velocity.dot(normal) > 0) {
                            normal = -normal
                        }
                        let t = (hit.point - segment.a).dot(segment.direction)
                            / max(1e-9, segment.length)
                        let out = StrokeRules.pongDirection(normal: normal,
                                                            tangent: segment.direction, t: t)
                        let across = normal * out.dot(normal)
                        let along = out - across
                        state.ball.velocity = (across * weight + along * sign)
                            * state.ball.speed * StrokeRules.bounceRestitution
                    } else {
                        let reflected = state.ball.velocity.reflected(normal: hit.normal)
                        let along = reflected - hit.normal * reflected.dot(hit.normal)
                        let across = hit.normal * reflected.dot(hit.normal)

                        state.ball.velocity = (across * weight + along * sign)
                            * StrokeRules.bounceRestitution
                    }
                    events.append(.bouncedOffStroke(at: hit.point, strokeID: stroke.id))
                    consumed.insert(stroke.id)

                case .rail:
                    // Směr jízdy podle toho, kterým směrem podél čáry kulička
                    // přiletěla. Rychlost si přinese, ale nikdy míň než výměna.
                    let along = segment.direction
                    let direction: Double = state.ball.velocity.dot(along) >= 0 ? 1 : -1
                    state.riding = RidingState(
                        strokeID: stroke.id,
                        arclength: stroke.arclength(nearest: hit.point),
                        direction: direction,
                        speed: max(state.ball.speed, state.rallySpeed)
                    )
                    events.append(.railed(at: hit.point, strokeID: stroke.id))
                }

                break   // dotyk vyřešen, další segmenty téhle čáry neřeš
            }
            // Jízda začala — další čáry ať kuličku nepřetahují.
            if state.riding != nil { break }
        }
        state.strokes.removeAll { consumed.contains($0.id) }
    }

    private struct Contact {
        let point: Vec2
        let normal: Vec2
        let penetration: Double
    }

    /// Dotyk kuličky s úsečkou. Normála vždycky míří od úsečky ke kuličce,
    /// takže se kulička odrazí na tu stranu, ze které přiletěla.
    private func contact(ball: Ball, segment: Segment) -> Contact? {
        let closest = segment.closestPoint(to: ball.position)
        let offset = ball.position - closest
        let distance = offset.length

        guard distance < ball.radius else { return nil }

        // Kulička trefila úsečku přesně nastojato — normálu si vezmeme z úsečky,
        // jinak bychom dělili nulou.
        let normal = distance > 1e-6 ? offset / distance : segment.normal

        return Contact(point: closest,
                       normal: normal,
                       penetration: ball.radius - distance)
    }

    /// Vystrčí kuličku z tělesa, do kterého zajela. Bez tohohle by se v něm
    /// zasekla a odrážela se donekonečna.
    private func push(_ ball: inout Ball, outOf hit: Contact) {
        ball.position += hit.normal * (hit.penetration + 0.01)
    }

    private func clampSpeed(_ ball: inout Ball, to limit: Double) {
        if ball.speed > limit {
            ball.velocity = ball.velocity.normalized * limit
        }
    }

    private func smoothstep(_ t: Double) -> Double {
        let x = max(0, min(1, t))
        return x * x * (3 - 2 * x)
    }
}
