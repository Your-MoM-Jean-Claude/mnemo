import Foundation

/// Branka jednoho hráče — mezera ve zdi, kterou kulička nesmí projít.
///
/// ### Proč má branka dvě šířky
/// Odměny od zlatonky brankou **hýbou a mění jí šířku**. Kdyby byla díra ve
/// zdi přesně na míru, širší branka by ústila do zdi (gól by se nezapočítal)
/// a posunutá by mířila mimo díru. Proto je ve zdi vyříznutý **otvor na
/// největší možnou branku** (`hole`) a uvnitř něj jezdí vlastní **vrata**
/// (`mouth`). Zbytek otvoru dozdí posuvné zástěny, které si počítá simulace —
/// kulička tak nikdy neuteče a přitom se dá s brankou hýbat.
public struct Goal: Equatable, Codable, Sendable {
    public let ownerIndex: Int

    /// Vrata: kudy se dá dát gól. Odměny s nimi hýbou (viz `GoalEffect`).
    public let mouth: Segment

    /// Celý otvor ve zdi. Vrata se v něm pohybují, zbytek dozdí zástěny.
    public let hole: Segment

    /// Směr ven ze hřiště (jednotkový).
    public let outward: Vec2

    public init(ownerIndex: Int, mouth: Segment, hole: Segment, outward: Vec2) {
        self.ownerIndex = ownerIndex
        self.mouth = mouth
        self.hole = hole
        self.outward = outward
    }

    public var center: Vec2 {
        (mouth.a + mouth.b) / 2
    }

    /// Střed celého otvoru — kolem něj branka jezdí.
    public var holeCenter: Vec2 {
        (hole.a + hole.b) / 2
    }

    /// Osa, podél které branka jezdí a roste.
    public var along: Vec2 {
        outward.perpendicular
    }

    /// Kde vrata právě jsou, když na ně působí odměna.
    ///
    /// Posun i šířka se drží **uvnitř otvoru**, takže zástěny nikdy nevyjdou
    /// záporné a kulička nemá kudy propadnout.
    public func currentMouth(effect: GoalEffect, time: Double) -> Segment {
        let halfHole = hole.length / 2
        let half = min(halfHole, ArenaRules.goalWidth / 2 * effect.widthScale)

        var offset = 0.0
        if effect.sway > 0 {
            let phase = time * ArenaRules.goalSwayRate + Double(ownerIndex) * 1.7
            offset = sin(phase) * effect.sway
        }
        // Vrata musí zůstat celá v otvoru.
        let limit = max(0, halfHole - half)
        offset = min(limit, max(-limit, offset))

        let center = holeCenter + along * offset
        return Segment(center - along * half, center + along * half)
    }
}

/// Co s brankou dělá odměna od zlatonky. Platí do nejbližšího gólu.
public struct GoalEffect: Equatable, Codable, Sendable {
    /// Násobek šířky vrat (1 = normální).
    public var widthScale: Double = 1

    /// Rozkmit pojíždění vrat podél zdi (mm, 0 = stojí).
    public var sway: Double = 0

    public init(widthScale: Double = 1, sway: Double = 0) {
        self.widthScale = widthScale
        self.sway = sway
    }

    public var isActive: Bool {
        widthScale != 1 || sway > 0
    }
}

/// Statická geometrie arény: zdi, ostrov, branky. Vygeneruje se ze seedu,
/// takže všem zařízením vyjde úplně stejná.
public struct ArenaGeometry: Equatable, Codable, Sendable {
    /// Zubaté zdi zatlačené dovnitř — dělají nepředvídatelné odrazy. **Vykreslují se.**
    public let walls: [Segment]

    /// Rovný obvod přesně na hraně hřiště (s otvory pro branky). Neviditelná
    /// záchytná zeď za zubatými: kdyby se kulička protlačila zubatou zdí
    /// (tunelování v ostrém rohu), tady se vždy odrazí a z arény neuteče.
    /// **Nevykresluje se** — je jen pro kolize.
    public let boundary: [Segment]

    public let island: [Segment]
    public let goals: [Goal]
    public let bounds: Rect

    /// Jak blízko k brance se musí kulička dostat, aby se zpomalil čas (mm).
    /// Počítá se z velikosti arény, ne pevně — jinak by v malé aréně pokryl i střed.
    public let slowMotionRadius: Double

    public init(walls: [Segment], boundary: [Segment], island: [Segment],
                goals: [Goal], bounds: Rect, slowMotionRadius: Double) {
        self.walls = walls
        self.boundary = boundary
        self.island = island
        self.goals = goals
        self.bounds = bounds
        self.slowMotionRadius = slowMotionRadius
    }

    public var allStaticSegments: [Segment] { walls + boundary + island }
}

public enum ArenaRules {

    /// Šířka branky — **v milimetrech, ne v procentech hrany.**
    /// Kdyby se měřila poměrem, měl by hráč s větším telefonem větší branku.
    public static var goalWidth: Double = 22

    /// Poloměr kuličky (mm). Fyzická velikost, takže na každém telefonu
    /// vypadá stejně velká. Menší = elegantnější, hůř se brání.
    ///
    /// `var`, ne `let`: ladicí panel v God View jím hýbe za běhu, aby se feel
    /// dal doladit bez nového buildu. Až se čísla usadí, dají se zase zamknout.
    public static var ballRadius: Double = 1.5

    /// Jak hluboko můžou zuby zdi zajet dovnitř hřiště (mm). Odtud pramení
    /// nepředvídatelnost odrazů. `var` kvůli ladicímu panelu (viz `ballRadius`).
    public static var wallJag: ClosedRange<Double> = 1...3

    /// Jak dlouhý je jeden úsek zdi mezi dvěma zuby (mm). Delší = klidnější,
    /// čistší tvar.
    public static var wallSegmentLength: ClosedRange<Double> = 30...52

    /// Odrazivost zdí. **Dokonale pružná (1.0)** — kulička se odrazem nezpomalí.
    /// Dřív byla pod jedničkou a kulička po pár odrazech ztratila sílu, zpomalila
    /// se skoro k nule a „uvízla" uprostřed. Sílu teď řídí ramp níž.
    public static let wallRestitution: Double = 1.0

    /// Jaká část vzdálenosti od branky ke středu hřiště patří zpomalení.
    /// Relativně, protože arény mají hodně různou velikost: duel je vysoký
    /// 136 mm, větrník 219 mm.
    public static let slowMotionReach: Double = 0.6

    /// Strop dosahu zpomalení (mm) — aby ve velké aréně nezabíralo půl hřiště.
    public static let slowMotionRadiusCap: Double = 90

    /// Nejpomalejší běh času při obraně. Pod tímhle už by hra působila mrtvě.
    /// `var` kvůli ladicímu panelu (viz `ballRadius`).
    public static var slowMotionScale: Double = 0.28

    /// Rychlost, na kterou se kulička rozjede po výhozu (mm/s).
    ///
    /// **Pozor na měřítko.** Hřiště není monitor — dva telefony na stole měří
    /// dohromady jako dlaň. Základní (nejpomalejší) rychlost kuličky; takhle
    /// pomalu jede celou úvodní fázi. 28 mm/s = přelet duelové arény ~5 s —
    /// schválně extrémně pomalu, hra je o kreslení, ne o reflexech.
    /// `var` kvůli ladicímu panelu.
    public static var launchSpeed: Double = 28

    // MARK: - Třetí rozměr (výška)

    /// Tíže (mm/s²). Schválně slabá — hřiště je velké jako dlaň, takže
    /// pozemská tíže by kuličku srazila zpátky dřív, než by si toho kdo všiml.
    /// Při výskoku 90 mm/s to dává let ~1,5 s a vrchol ~34 mm.
    public static var gravity: Double = 120

    /// Jak vysoké jsou hráčovy čáry (mm). Kulička nad touhle výškou je
    /// **přeletí** — odtud pramení celá nová taktika: vysoký útok obchází
    /// nakreslenou obranu, ale je pomalejší a je ho vidět podle stínu.
    public static var strokeHeight: Double = 9

    /// Kolik svislé rychlosti kuličce dá svod, když z něj vystřelí (mm/s).
    /// Zahnutá čára se tím mění v **rampu** — dosavadní mechanika dostala
    /// nový smysl místo nové ovládací věci navíc.
    public static var railLaunchLift: Double = 95

    /// Odrazivost dopadu na desku. Pod `landingCutoff` se kulička přestane
    /// odrážet a dosedne, jinak by donekonečna drncala.
    public static var landingRestitution: Double = 0.45
    public static var landingCutoff: Double = 22

    /// Kolikrát širší je otvor ve zdi než normální branka. Určuje strop toho,
    /// jak moc smí odměna branku rozšířit a jak daleko s ní pojíždět.
    public static let goalHoleScale: Double = 2.0

    /// Jak rychle pojíždějí rozhýbané branky (rad/s).
    public static let goalSwayRate: Double = 1.1

    // MARK: - Zlatonka

    /// Za jak dlouho od rozehrání se zlatonka objeví (s). Ne hned — nejdřív
    /// se má hrát, zlatonka je odměna za vydrženou výměnu.
    public static var snitchAppearsAfter: Double = 12

    /// Poloměr zlatonky (mm). Malá schválně: trefit se má být kumšt.
    public static var snitchRadius: Double = 1.6

    /// Jak daleko od zdí zlatonka lítá (mm) — ať se nedá trefit odrazem
    /// od mantinelu poslepu.
    public static var snitchMargin: Double = 22

    // MARK: - Série gólů

    /// Kolik gólů po sobě znamená sérii (kulička začne hořet).
    public static let streakThreshold: Int = 2

    /// O kolik zrychlí kulička za každý gól série nad práh.
    public static let streakSpeedBonus: Double = 0.35

    /// Strop zrychlení ze série.
    public static let streakMaxBonus: Double = 1.4

    /// Násobek rychlosti podle rozjeté série.
    public static func streakScale(_ streak: Int) -> Double {
        guard streak >= streakThreshold else { return 1 }
        let steps = Double(streak - streakThreshold + 1)
        return min(streakMaxBonus, 1 + streakSpeedBonus * steps)
    }

    /// Jak hluboký je pás s kartami před každým hráčem (mm). O tenhle pruh
    /// se u každého hráče zmenší hrací plocha — karty musí být po ruce
    /// a **na vlastním telefonu**, protože na soupeřův nikdo nedosáhne.
    public static var cardBandDepth: Double { CardRules.bandDepth }

    /// Ochranné pásmo před brankou (mm): uvnitř nesmí hráč kreslit.
    ///
    /// Bez něj stačí zalepit ústí branky čárou natěsno a bránit se nedá
    /// prohrát. Obrana musí stát dál od branky — pak je kreslení volba
    /// (kam a kdy), ne mechanické zazdění.
    public static var noDrawRadius: Double = 15

    /// Jak dlouho kulička jede úplně pomalu, než začne zrychlovat (s).
    public static var rampHoldSeconds: Double = 90

    /// Za jak dlouho přibude jeden krok rychlosti (+25 % základu), v sekundách.
    public static var rampWindowSeconds: Double = 120

    /// O kolik základní rychlosti přidá každý krok rampu.
    public static let rampStepFraction: Double = 0.25

    /// Kam až ramp dojede (násobek základní rychlosti). Rychlejší pak už jen svod.
    public static let rampMaxMultiplier: Double = 3.0

    /// Strop rychlosti (mm/s). Nad ním by hra přestala být hratelná
    /// a fyzika by začala prolétávat zdmi.
    ///
    /// **Tohle je strop pro všechno**, včetně odpalů a praku. Hřiště je velké
    /// jako dlaň: co na monitoru vypadá svižně, je tady střela.
    public static var maxSpeed: Double = 190

    /// Pauza výhozu (s): po gólu i na začátku zápasu kulička stojí na středu
    /// a prstenec odpočítává start. Hráči se nadechnou, přečtou skóre a můžou
    /// si předkreslit obranu. `var` kvůli ladicímu panelu (viz `ballRadius`).
    public static var serveFreezeSeconds: Double = 1.2

    /// Kulička s osobností: když se dlouho nikdo nedotkne hráčovy čáry,
    /// začne se lehce vlnit — působí živě a rozbíjí nekonečné ping-pongy
    /// mezi zdmi. Po tolika sekundách bez doteku se probudí…
    public static let idleWobbleAfterSeconds: Double = 10

    /// …a vlní se nejvýš touhle úhlovou rychlostí (rad/s, ±2°/s).
    /// Deterministické — počítá se z herního času, síť se nerozejde.
    public static let idleWobbleRate: Double = 0.035

    /// Smí tenhle bod patřit hráčově čáře? Před brankou je ochranné pásmo
    /// (`noDrawRadius`), kde se kreslit nedá — ani vlastní, ani cizí.
    public static func mayDraw(at point: Vec2, goals: [Goal]) -> Bool {
        !goals.contains { $0.center.distance(to: point) < noDrawRadius }
    }

    /// Smí hráč kreslit v tomhle bodě **svého** pole? Jen v polovině displeje
    /// u své hrany. Půlka blíž k soupeři je zakázaná, aby hráč kuličku hned
    /// po příletu nezablokoval a neodpálil zpátky — musí ji nechat dojet.
    public static func mayDraw(at point: Vec2, player: Int, table: Table) -> Bool {
        guard let seat = table.seat(for: player) else { return false }
        return table.drawZone(for: seat).contains(point)
    }

    /// Smí tenhle hráč vůbec kreslit? Karta „mráz" mu to na chvíli zakáže.
    public static func mayDraw(player: Int, state: GameState) -> Bool {
        state.sabotage(on: player) != .frozenInk
    }

    // MARK: - Pálkovací režim

    /// Dosah prstu při odpalování (mm). Uvnitř téhle vzdálenosti prst kuličku
    /// trefí — o něco velkorysejší než skutečná bříška prstu, aby se hra
    /// nezvrhla v hádání pixelů.
    public static var paddleReach: Double = 11

    /// Jak silně prst kuličku odpálí: násobek rychlosti pohybu prstu.
    /// Prst se po skle pohybuje řádově rychleji, než má kulička letět —
    /// proto tak malý násobek.
    public static var paddlePower: Double = 0.22

    /// Nejnižší rychlost, kterou odpal kuličce dá, i když prst sotva ťukne (mm/s).
    public static var paddleMinSpeed: Double = 32

    /// Strop odpalu (mm/s) — prudké švihnutí nesmí kuličku vystřelit mimo hru.
    public static var paddleMaxSpeed: Double = 110

    /// Jak dlouho po odpalu nejde znovu odpálit (s). Bez prodlevy by se dala
    /// kulička „nést" prstem přes celé hřiště.
    public static var paddleCooldown: Double = 0.25

    // MARK: - Prak (režim Angry Birds)

    /// Jak daleko se dá prstem natáhnout (mm). Delší tah už sílu nepřidá,
    /// takže se nedá „přetáhnout" mimo displej.
    public static var slingMaxPull: Double = 45

    /// Nejslabší a nejsilnější výstřel z praku (mm/s). Rozsah je široký —
    /// dávkování síly je celá dovednost režimu.
    public static var slingMinSpeed: Double = 28
    public static var slingMaxSpeed: Double = 130

    /// Jak daleko dopředu se kreslí náhled dráhy (mm). Konečná délka je
    /// důležitá: hráč má vidět pár odrazů, ne celou budoucnost.
    public static var slingPreviewDistance: Double = 260

    /// Rychlost výstřelu podle toho, jak daleko hráč natáhl.
    public static func slingSpeed(forPull pull: Double) -> Double {
        let t = min(1, max(0, pull / slingMaxPull))
        return slingMinSpeed + (slingMaxSpeed - slingMinSpeed) * t
    }

    /// Cílová rychlost výměny podle toho, jak dlouho už běží (rozpis rychlosti).
    ///
    /// Prvních `rampHoldSeconds` sekund jede kulička základní rychlostí. Pak
    /// lineárně přibývá +25 % základu za každé `rampWindowSeconds` — plynule,
    /// ne skokem. `scale` je pro dočasné efekty (např. „zpomal na 8 s").
    public static func rallyTargetSpeed(elapsed: Double, scale: Double = 1) -> Double {
        let multiplier: Double
        if elapsed <= rampHoldSeconds {
            multiplier = 1
        } else {
            let steps = (elapsed - rampHoldSeconds) / rampWindowSeconds
            multiplier = min(rampMaxMultiplier, 1 + rampStepFraction * steps)
        }
        return launchSpeed * multiplier * scale
    }
}

public enum ArenaBuilder {

    /// Postaví zdi, ostrov a branky pro daný stůl.
    ///
    /// Zdi jsou zubaté, aby se odrazy nedaly předpovídat — to je celý smysl.
    /// Tvar je ale plně určený seedem, takže hra zůstane deterministická.
    ///
    /// `sealGoals`: v sandboxu (God View) se obvod postaví **bez děr** — branky
    /// se do zdi nevyříznou, takže kulička nemá kudy uniknout, i když nikdo nebrání.
    public static func build(table: Table, seed: UInt64, sealGoals: Bool = false) -> ArenaGeometry {
        var rng = DeterministicRandom(seed: seed)

        // **Hraje se na `playBounds`, ne na celém stole.** Před každým hráčem
        // je ukrojený pás s kartami; zdi a branky proto stojí uvnitř.
        let field = table.playBounds

        let goals = table.seats.map { makeGoal(seat: $0, bounds: field) }
        let openGoals = sealGoals ? [] : goals
        let walls = makeWalls(bounds: field, goals: openGoals, rng: &rng)
        let boundary = straightBoundary(bounds: field, goals: openGoals)
        let island = table.island.map { makeIsland($0, rng: &rng) } ?? []

        return ArenaGeometry(walls: walls,
                             boundary: boundary,
                             island: island,
                             goals: goals,
                             bounds: field,
                             slowMotionRadius: slowMotionRadius(goals: goals,
                                                                center: field.center))
    }

    /// Rovný obvod přesně na hraně stolu, přerušený jen v brankách.
    ///
    /// Neviditelná záchytná zeď za zubatými zdmi. Zubaté zdi jsou zatlačené
    /// dovnitř hřiště, takže mezi nimi a skutečnou hranou vznikají „kapsy",
    /// kterými se malá kulička v ostrém rohu občas protlačí ven. Tenhle rovný
    /// obvod na samé hraně ji tam vždycky zastaví — pole je proto těsné pro
    /// jakoukoli velikost kuličky, aniž bychom zubatým zdem brali divokost.
    private static func straightBoundary(bounds: Rect, goals: [Goal]) -> [Segment] {
        let corners = [
            Vec2(bounds.minX, bounds.minY),
            Vec2(bounds.maxX, bounds.minY),
            Vec2(bounds.maxX, bounds.maxY),
            Vec2(bounds.minX, bounds.maxY),
        ]

        var segments: [Segment] = []

        for index in 0..<4 {
            let start = corners[index]
            let end = corners[(index + 1) % 4]
            let edge = Segment(start, end)

            // Projdi hranu od 0 do 1 a vynech úseky, kde je branka.
            var cursor = 0.0
            for gap in gaps(on: edge, goals: goals) {
                if gap.lowerBound > cursor {
                    segments.append(Segment(start + (end - start) * cursor,
                                            start + (end - start) * gap.lowerBound))
                }
                cursor = max(cursor, gap.upperBound)
            }
            if cursor < 1 {
                segments.append(Segment(start + (end - start) * cursor, end))
            }
        }

        return segments
    }

    /// Dosah zpomalení podle skutečné velikosti arény.
    ///
    /// Vezme nejtěsnější branku — tu, která je nejblíž středu — a zpomalení
    /// dostane jen část té vzdálenosti. Ve středu hřiště tak čas vždycky
    /// běží naplno, ať je aréna velká, nebo malá.
    private static func slowMotionRadius(goals: [Goal], center: Vec2) -> Double {
        let nearest = goals.map { $0.center.distance(to: center) }.min() ?? 0
        return min(ArenaRules.slowMotionRadiusCap, nearest * ArenaRules.slowMotionReach)
    }

    // MARK: - Branky

    /// Branka leží na té hraně stolu, u které hráč sedí, vycentrovaná proti
    /// středu jeho displeje.
    private static func makeGoal(seat: Seat, bounds: Rect) -> Goal {
        let outward = seat.seatDirection
        let half = ArenaRules.goalWidth / 2
        let halfHole = half * ArenaRules.goalHoleScale

        // Osa, podél které se branka roztáhne — kolmo na směr, kterým hráč kouká.
        let along = outward.perpendicular
        let screenCenter = seat.screenRect.center

        // Bod na hraně stolu proti středu hráčova displeje.
        var anchor: Vec2
        if abs(outward.x) > abs(outward.y) {
            anchor = Vec2(outward.x > 0 ? bounds.maxX : bounds.minX, screenCenter.y)
        } else {
            anchor = Vec2(screenCenter.x, outward.y > 0 ? bounds.maxY : bounds.minY)
        }

        // Otvor se musí vejít na hranu — u kraje se branka posune dovnitř.
        let limit = (abs(outward.x) > abs(outward.y) ? bounds.height : bounds.width) / 2 - halfHole
        if limit > 0 {
            let axisCenter = abs(outward.x) > abs(outward.y)
                ? bounds.center.y : bounds.center.x
            let position = abs(outward.x) > abs(outward.y) ? anchor.y : anchor.x
            let clamped = min(axisCenter + limit, max(axisCenter - limit, position))
            anchor = abs(outward.x) > abs(outward.y)
                ? Vec2(anchor.x, clamped)
                : Vec2(clamped, anchor.y)
        }

        return Goal(ownerIndex: seat.index,
                    mouth: Segment(anchor - along * half, anchor + along * half),
                    hole: Segment(anchor - along * halfHole, anchor + along * halfHole),
                    outward: outward)
    }

    // MARK: - Zdi

    /// Obejde obvod stolu, vynechá branky a zbytek vyplní zubatou zdí.
    private static func makeWalls(
        bounds: Rect,
        goals: [Goal],
        rng: inout DeterministicRandom
    ) -> [Segment] {
        let corners = [
            Vec2(bounds.minX, bounds.minY),
            Vec2(bounds.maxX, bounds.minY),
            Vec2(bounds.maxX, bounds.maxY),
            Vec2(bounds.minX, bounds.maxY),
        ]

        var segments: [Segment] = []

        for index in 0..<4 {
            let start = corners[index]
            let end = corners[(index + 1) % 4]
            let edge = Segment(start, end)

            // Zuby zdi zajíždějí směrem do hřiště.
            let inward = (bounds.center - (start + end) / 2).normalized

            segments += jaggedEdge(from: start,
                                   to: end,
                                   inward: inward,
                                   gaps: gaps(on: edge, goals: goals),
                                   rng: &rng)
        }

        return segments
    }

    /// Úseky hrany (v parametru 0…1), kde zeď **není**, protože tam je branka.
    private static func gaps(on edge: Segment, goals: [Goal]) -> [ClosedRange<Double>] {
        let length = edge.length
        guard length > 1 else { return [] }

        return goals.compactMap { goal -> ClosedRange<Double>? in
            // Ve zdi se vyřízne **celý otvor**, ne jen vrata — jinak by
            // rozšířená nebo posunutá branka ústila do zdi.
            guard edge.distance(to: goal.hole.a) < 0.5,
                  edge.distance(to: goal.hole.b) < 0.5 else { return nil }

            let ta = (goal.hole.a - edge.a).dot(edge.direction) / length
            let tb = (goal.hole.b - edge.a).dot(edge.direction) / length
            let lo = max(0, min(ta, tb))
            let hi = min(1, max(ta, tb))
            return lo < hi ? lo...hi : nil
        }
        .sorted { $0.lowerBound < $1.lowerBound }
    }

    /// Zubatá zeď podél hrany, s vynechanými brankami.
    ///
    /// Vrcholy se náhodně zanořují dovnitř hřiště. Kulička se pak nikdy
    /// neodrazí tak, jak by čekala — a přitom je tvar pro všechny stejný.
    private static func jaggedEdge(
        from start: Vec2,
        to end: Vec2,
        inward: Vec2,
        gaps: [ClosedRange<Double>],
        rng: inout DeterministicRandom
    ) -> [Segment] {
        let edge = Segment(start, end)
        let length = edge.length
        guard length > 1 else { return [] }

        // Nasekej hranu na nepravidelné kousky a každý vrchol zatlač dovnitř.
        var ts: [Double] = [0]
        var cursor = 0.0
        while cursor < length {
            cursor += rng.double(in: ArenaRules.wallSegmentLength)
            ts.append(min(cursor / length, 1))
        }
        if ts.last! < 1 { ts.append(1) }

        // **Okraje branek musí být vrcholy zdi.** Bez nich zeď skončí tam, kam
        // náhodou padl krok, a mezi zdí a brankou zůstane hluchý kus — branka
        // pak nevypadá jako díra ve zdi, ale jako čára přilepená vedle.
        for gap in gaps {
            ts.append(gap.lowerBound)
            ts.append(gap.upperBound)
        }
        ts = Array(Set(ts.map { min(1, max(0, $0)) })).sorted()

        /// Leží celý úsek mezi dvěma dělicími body uvnitř branky? Rozhoduje
        /// **střed úseku** — okraje branky jsou totiž samy dělicími body, takže
        /// test koncových bodů by mezeru přes ústí branky nepoznal a zeď by
        /// branku zazdila.
        func spansGap(_ from: Double, _ to: Double) -> Bool {
            let middle = (from + to) / 2
            return gaps.contains { $0.contains(middle) }
        }

        /// Přesně na okraji branky (a v rozích) leží zeď na hraně stolu —
        /// tam se musí potkat se sloupkem branky, jinak vznikne schod.
        func isPinnedToEdge(_ t: Double) -> Bool {
            if t <= 0.001 || t >= 0.999 { return true }
            return gaps.contains { abs($0.lowerBound - t) < 1e-6 || abs($0.upperBound - t) < 1e-6 }
        }

        var segments: [Segment] = []
        var previous: (point: Vec2, t: Double)? = nil

        for t in ts {
            let onEdge = start + (end - start) * t
            let depth = isPinnedToEdge(t) ? 0 : rng.double(in: ArenaRules.wallJag)
            let vertex = onEdge + inward * depth

            if let previous, !spansGap(previous.t, t) {
                segments.append(Segment(previous.point, vertex))
            }
            previous = (vertex, t)
        }

        return segments
    }

    // MARK: - Ostrov

    /// Zubatý ostrov uprostřed větrníku. Zuby míří ven, do hrací plochy.
    private static func makeIsland(_ rect: Rect, rng: inout DeterministicRandom) -> [Segment] {
        let corners = [
            Vec2(rect.minX, rect.minY),
            Vec2(rect.maxX, rect.minY),
            Vec2(rect.maxX, rect.maxY),
            Vec2(rect.minX, rect.maxY),
        ]

        var vertices: [Vec2] = []
        for index in 0..<4 {
            let start = corners[index]
            let end = corners[(index + 1) % 4]
            let outward = ((start + end) / 2 - rect.center).normalized

            let steps = rng.int(in: 2...4)
            for step in 0..<steps {
                let t = Double(step) / Double(steps)
                let onEdge = start + (end - start) * t
                let depth = step == 0 ? 0 : rng.double(in: 2...8)
                vertices.append(onEdge + outward * depth)
            }
        }

        return (0..<vertices.count).map {
            Segment(vertices[$0], vertices[($0 + 1) % vertices.count])
        }
    }
}
