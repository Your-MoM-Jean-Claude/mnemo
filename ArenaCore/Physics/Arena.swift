import Foundation

/// Branka jednoho hráče — mezera ve zdi, kterou kulička nesmí projít.
public struct Goal: Equatable, Codable, Sendable {
    public let ownerIndex: Int

    /// Ústí branky ve světě. Kulička, která projde touhle úsečkou, dala gól.
    public let mouth: Segment

    /// Směr ven ze hřiště (jednotkový).
    public let outward: Vec2

    public init(ownerIndex: Int, mouth: Segment, outward: Vec2) {
        self.ownerIndex = ownerIndex
        self.mouth = mouth
        self.outward = outward
    }

    public var center: Vec2 {
        (mouth.a + mouth.b) / 2
    }
}

/// Statická geometrie arény: zdi, ostrov, branky. Vygeneruje se ze seedu,
/// takže všem zařízením vyjde úplně stejná.
public struct ArenaGeometry: Equatable, Codable, Sendable {
    public let walls: [Segment]
    public let island: [Segment]
    public let goals: [Goal]
    public let bounds: Rect

    /// Jak blízko k brance se musí kulička dostat, aby se zpomalil čas (mm).
    ///
    /// **Nesmí to být pevná konstanta.** Duelová aréna je vysoká jen ~136 mm,
    /// takže pevných 95 mm by pokrylo i její střed a hra by běžela v trvalém
    /// zpomalení. Dosah se proto počítá z toho, jak je aréna doopravdy velká.
    public let slowMotionRadius: Double

    public init(walls: [Segment], island: [Segment], goals: [Goal],
                bounds: Rect, slowMotionRadius: Double) {
        self.walls = walls
        self.island = island
        self.goals = goals
        self.bounds = bounds
        self.slowMotionRadius = slowMotionRadius
    }

    public var allStaticSegments: [Segment] { walls + island }
}

public enum ArenaRules {

    /// Šířka branky — **v milimetrech, ne v procentech hrany.**
    /// Kdyby se měřila poměrem, měl by hráč s větším telefonem větší branku.
    public static var goalWidth: Double = 32

    /// Poloměr kuličky (mm). Fyzická velikost, takže na každém telefonu
    /// vypadá stejně velká. Menší = elegantnější, hůř se brání.
    ///
    /// `var`, ne `let`: ladicí panel v God View jím hýbe za běhu, aby se feel
    /// dal doladit bez nového buildu. Až se čísla usadí, dají se zase zamknout.
    public static var ballRadius: Double = 3.0

    /// Jak hluboko můžou zuby zdi zajet dovnitř hřiště (mm). Odtud pramení
    /// nepředvídatelnost odrazů. `var` kvůli ladicímu panelu (viz `ballRadius`).
    public static var wallJag: ClosedRange<Double> = 1.5...4.5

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
    /// dohromady jako dlaň. Kulička začíná klidně a v čase nabírá sílu (ramp).
    /// `var` kvůli ladicímu panelu (viz `ballRadius`).
    public static var launchSpeed: Double = 150

    /// O kolik kulička zrychluje sama od sebe (mm/s za sekundu výměny).
    /// Tohle dává ten pocit „nabírá na síle" — čím dýl se hraje, tím ostřejší hra.
    public static var rampPerSecond: Double = 20

    /// Strop, kam až ji vyžene sám ramp (mm/s). Rychlejší pak už jen svod (rail).
    public static var rallyMaxSpeed: Double = 430

    /// Strop rychlosti (mm/s). Nad ním by hra přestala být hratelná
    /// a fyzika by začala prolétávat zdmi.
    public static var maxSpeed: Double = 900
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

        let goals = table.seats.map { makeGoal(seat: $0, bounds: table.bounds) }
        let walls = makeWalls(bounds: table.bounds,
                              goals: sealGoals ? [] : goals,
                              rng: &rng)
        let island = table.island.map { makeIsland($0, rng: &rng) } ?? []

        return ArenaGeometry(walls: walls,
                             island: island,
                             goals: goals,
                             bounds: table.bounds,
                             slowMotionRadius: slowMotionRadius(goals: goals,
                                                                center: table.bounds.center))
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

        // Osa, podél které se branka roztáhne — kolmo na směr, kterým hráč kouká.
        let along = outward.perpendicular
        let screenCenter = seat.screenRect.center

        // Bod na hraně stolu proti středu hráčova displeje.
        let anchor: Vec2
        if abs(outward.x) > abs(outward.y) {
            anchor = Vec2(outward.x > 0 ? bounds.maxX : bounds.minX, screenCenter.y)
        } else {
            anchor = Vec2(screenCenter.x, outward.y > 0 ? bounds.maxY : bounds.minY)
        }

        return Goal(ownerIndex: seat.index,
                    mouth: Segment(anchor - along * half, anchor + along * half),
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
            // Branka patří téhle hraně jen tehdy, když na ní obě její ústí leží.
            guard edge.distance(to: goal.mouth.a) < 0.5,
                  edge.distance(to: goal.mouth.b) < 0.5 else { return nil }

            let ta = (goal.mouth.a - edge.a).dot(edge.direction) / length
            let tb = (goal.mouth.b - edge.a).dot(edge.direction) / length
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

        func isInGap(_ t: Double) -> Bool {
            gaps.contains { $0.contains(t) }
        }

        var segments: [Segment] = []
        var previous: Vec2? = nil

        for t in ts {
            let onEdge = start + (end - start) * t
            // Rohy nechávám přesně v rohu, jinak by se zeď v rozích rozestoupila.
            let depth = (t <= 0.001 || t >= 0.999) ? 0 : rng.double(in: ArenaRules.wallJag)
            let vertex = onEdge + inward * depth

            if let previous, !isInGap(t), !isInGap(t - 0.001) {
                segments.append(Segment(previous, vertex))
            }
            // Uvnitř branky se zeď přeruší — další úsek začne až za ní.
            previous = isInGap(t) ? nil : vertex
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
