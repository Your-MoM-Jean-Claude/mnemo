import Foundation

/// Čára, kterou hráč nakreslil prstem. Žije ve světových souřadnicích (mm),
/// takže funguje i po přechodu na sousední displej.
public struct Stroke: Identifiable, Equatable, Codable, Sendable {

    /// Co čára s kuličkou udělá. **Neurčuje se tlačítkem — pozná se z tvaru tahu.**
    /// Rovný tah = odraz. Zahnutý tah = svod. Hra si záměr přečte z toho, co hráč
    /// nakreslil, takže se nikdy nemusí přepínat režim.
    public enum Kind: String, Codable, Sendable {
        /// Rovná čára: kulička se odrazí jako od zdi.
        case bounce
        /// Zahnutá čára (třeba do U): kulička se po ní sveze, nabere rychlost
        /// a vyletí ve směru, kam čára míří.
        case rail
    }

    public let id: UInt64
    public let ownerIndex: Int
    public let kind: Kind

    /// Lomená čára ve světě (mm). Rovný tah má dva body, oblouk desítky.
    public let points: [Vec2]

    /// Kdy čára vznikla — herní čas v sekundách.
    public let bornAt: Double

    /// Jak dlouho vydrží, než zmizí (sekundy).
    public let lifetime: Double

    public init(
        id: UInt64,
        ownerIndex: Int,
        kind: Kind,
        points: [Vec2],
        bornAt: Double,
        lifetime: Double
    ) {
        self.id = id
        self.ownerIndex = ownerIndex
        self.kind = kind
        self.points = points
        self.bornAt = bornAt
        self.lifetime = lifetime
    }

    /// Úsečky, ze kterých se čára skládá — s těmi počítá fyzika.
    public var segments: [Segment] {
        guard points.count >= 2 else { return [] }
        return (0..<(points.count - 1)).map { Segment(points[$0], points[$0 + 1]) }
    }

    /// Celková délka v mm.
    public var length: Double {
        segments.reduce(0) { $0 + $1.length }
    }

    /// Kolik inkoustu čára stojí. Svod je dražší než odraz — je to útočná
    /// zbraň (jízda + zrychlení + výstřel), takže dlouhé U musí něco stát.
    public var inkCost: Double {
        length * (kind == .rail ? StrokeRules.railInkCostMultiplier : 1)
    }

    /// Kolik života zbývá, 1 → 0. Renderer podle toho čáru vyblednutím odmaže,
    /// takže hráč vidí, že mu mizí pod rukama.
    public func remainingLife(at time: Double) -> Double {
        guard lifetime > 0 else { return 0 }
        return max(0, min(1, 1 - (time - bornAt) / lifetime))
    }

    public func isAlive(at time: Double) -> Bool {
        time - bornAt < lifetime
    }

    // MARK: - Vzorkování pro jízdu po svodu

    /// Bod a tečna ve vzdálenosti `s` mm podél lomené čáry. Tečna míří
    /// po směru kreslení; `s` mimo rozsah se přichytí ke konci.
    public func sample(atArclength s: Double) -> (point: Vec2, tangent: Vec2)? {
        let segs = segments
        guard !segs.isEmpty else { return nil }

        var remaining = max(0, s)
        for (index, segment) in segs.enumerated() {
            let len = segment.length
            if remaining <= len || index == segs.count - 1 {
                let t = len > 1e-9 ? min(1, remaining / len) : 0
                return (segment.a + segment.delta * t, segment.direction)
            }
            remaining -= len
        }
        return nil
    }

    /// Vzdálenost podél čáry (mm) k místu, které je nejblíž bodu `p`.
    /// Odtud začíná jízda, když se kulička čáry chytne.
    public func arclength(nearest p: Vec2) -> Double {
        var best = 0.0
        var bestDistance = Double.infinity
        var walked = 0.0

        for segment in segments {
            let closest = segment.closestPoint(to: p)
            let distance = closest.distance(to: p)
            if distance < bestDistance {
                bestDistance = distance
                best = walked + closest.distance(to: segment.a)
            }
            walked += segment.length
        }
        return best
    }
}

public enum StrokeRules {

    // MARK: - Pravidla Kuličky (19. 12. 2026)

    /// Smí se kreslit oblouk (svod)? **V Kuličce ne** — každý tah je rovná
    /// čára od místa, kde prst začal, do místa, kde skončil. Svod zůstává
    /// v jádru jen kvůli Areně a jejím testům.
    public static var allowsRails = false

    /// Jeden tah za tolik sekund (**skutečného** času, ne zpomaleného —
    /// u branky by se jinak pauza protáhla). Počítá se od položení čáry.
    public static var cooldown: Double = 5

    /// Nová čára smaže hráčovu předchozí, takže si nikdo nezabarikáduje pole.
    public static var oneStrokeAtATime = true

    /// Inkoust jako brzda kreslení? **V Kuličce ne** — délku čáry místo něj
    /// určuje, jak dlouho hráč čekal (`lengthAllowed`). Jedno měřítko místo dvou.
    public static var usesInk = false

    /// Délka čáry podle čekání: hned po pauze `lengthAtCooldown` mm, pak
    /// roste lineárně až na `lengthMax` mm po `lengthFullAfter` s od minulé
    /// čáry. Kdo šetří, má delší zeď; kdo kreslí často, krátké odrážky.
    public static var lengthAtCooldown: Double = 20
    public static var lengthMax: Double = 50
    public static var lengthFullAfter: Double = 15

    /// Kolik mm smí čára mít, když od minulé uběhlo `waited` sekund
    /// (0 = ještě běží pauza).
    public static func lengthAllowed(waited: Double) -> Double {
        guard waited >= cooldown else { return 0 }
        let span = max(0.001, lengthFullAfter - cooldown)
        let f = min(1, (waited - cooldown) / span)
        return lengthAtCooldown + (lengthMax - lengthAtCooldown) * f
    }

    /// Zkrátí rovnou čáru na nejvýš `maxLength` mm — od začátku tahu, směr
    /// zůstává. Prst může táhnout dál, čára prostě nedoroste.
    public static func clamp(_ points: [Vec2], maxLength: Double) -> [Vec2] {
        guard points.count == 2 else { return points }
        let a = points[0], b = points[1]
        let length = a.distance(to: b)
        guard length > maxLength, length > 1e-9 else { return points }
        return [a, a + (b - a) * (maxLength / length)]
    }

    /// Odraz jako pálka v Pongu: kam kulička letí, určuje **místo zásahu**,
    /// ne úhel příletu. Střed čáry ji pošle kolmo od čáry, konce šikmo až
    /// o `pongMaxAngle` ke svému konci. Hráč tak míří bez oblouků.
    public static var pongBounce = true
    public static var pongMaxAngle: Double = 55 * Double.pi / 180

    /// Směr po odrazu (jednotkový): `normal` míří na stranu, odkud kulička
    /// přiletěla, `tangent` od začátku čáry ke konci, `t` je místo zásahu
    /// podél čáry 0…1.
    public static func pongDirection(normal: Vec2, tangent: Vec2, t: Double) -> Vec2 {
        let u = max(-1, min(1, 2 * t - 1))
        let angle = u * pongMaxAngle
        return (normal * cos(angle) + tangent * sin(angle)).normalized
    }

    /// Tvar, který se z tahu prstu opravdu položí: bez oblouků jen spojnice
    /// začátku a konce, s oblouky zjednodušená lomená čára.
    public static func shape(_ points: [Vec2]) -> [Vec2] {
        guard let first = points.first, let last = points.last else { return [] }
        return allowsRails ? simplify(points) : [first, last]
    }

    /// Kolik milimetrů čáry smí mít hráč v zásobě.
    public static let inkCapacity: Double = 220

    /// Jak rychle inkoust přitéká (mm za sekundu). Schválně pomalu — plná
    /// zásoba se dobíjí přes minutu, takže hráč nemůže pole zaplevelit
    /// a musí si rozmýšlet, kdy kreslí.
    public static let inkRefillPerSecond: Double = 3.5

    /// Nejkratší tah, který se ještě počítá jako čára (mm). Kratší = omyl.
    public static let minimumLength: Double = 12

    /// Jak dlouho čára vydrží.
    public static let lifetime: Double = 7.0

    /// Práh, který rozhoduje mezi odrazem a svodem.
    ///
    /// Měří se, jak daleko se tah odchýlí od přímé spojnice svých konců,
    /// v poměru ke své délce. Rovný tah má odchylku skoro nulovou, U má velkou.
    public static let curvatureThreshold: Double = 0.12

    /// Restituce odrazové čáry — kulička se odrazí skoro beze ztráty.
    public static let bounceRestitution: Double = 0.98

    /// Jak rychle jízda po svodu zrychluje (mm/s za každou sekundu jízdy).
    /// Delší čára = delší jízda = větší výstupní rychlost. Hlavní útočný
    /// nástroj hry: dobře nakreslené dlouhé U kuličku pořádně rozžene.
    public static let railRideAcceleration: Double = 26

    /// Násobek rychlosti při vystřelení z konce svodu.
    public static let railExitBoost: Double = 1.2

    /// Strop rychlosti ze svodu (mm/s). Schválně hluboko pod fyzikálním
    /// `maxSpeed` — svod má být útok, který jde uhrát, ne neviditelná střela.
    public static let railMaxSpeed: Double = 120

    /// Násobek ceny inkoustu za svod. Odraz stojí svou délku, svod násobek —
    /// silnější nástroj, vyšší cena.
    public static let railInkCostMultiplier: Double = 1.5

    /// Comeback: kolik zásoby inkoustu dostane hráč hned po obdrženém gólu.
    /// Brzdí spirálu proher; kdyby vedla k zaplevelení pole, snížit.
    public static let comebackInkFraction: Double = 0.3

    /// Rozpozná z tvaru tahu, jestli hráč nakreslil odraz, nebo svod.
    public static func classify(points: [Vec2]) -> Stroke.Kind {
        guard allowsRails else { return .bounce }
        guard points.count >= 3, let first = points.first, let last = points.last else {
            return .bounce
        }

        let chord = Segment(first, last)
        let chordLength = chord.length

        // Tah, který se vrací tam, odkud vyšel (skoro uzavřená smyčka), je vždycky
        // svod — spojnice konců je krátká a poměr by vyšel absurdně velký.
        guard chordLength > 1 else { return .rail }

        let maxDeviation = points.map { chord.distance(to: $0) }.max() ?? 0
        return maxDeviation / chordLength > curvatureThreshold ? .rail : .bounce
    }

    /// Zjednoduší tah z prstu (desítky bodů, roztřesené) na úsporný tvar.
    ///
    /// Ramer–Douglas–Peucker: zahodí body, které leží skoro na přímce mezi
    /// sousedy. Rovný tah se srazí na dva body, oblouk si zakřivení nechá.
    /// Fyzika pak nepočítá kolize se stovkou zbytečných úseček a po síti
    /// se posílá desetina dat.
    public static func simplify(_ points: [Vec2], tolerance: Double = 1.2) -> [Vec2] {
        guard points.count > 2 else { return points }

        var keep = [Bool](repeating: false, count: points.count)
        keep[0] = true
        keep[points.count - 1] = true

        var stack: [(Int, Int)] = [(0, points.count - 1)]
        while let (startIndex, endIndex) = stack.popLast() {
            guard endIndex > startIndex + 1 else { continue }

            let chord = Segment(points[startIndex], points[endIndex])
            var worstIndex = startIndex
            var worstDistance = 0.0

            for index in (startIndex + 1)..<endIndex {
                let distance = chord.distance(to: points[index])
                if distance > worstDistance {
                    worstDistance = distance
                    worstIndex = index
                }
            }

            if worstDistance > tolerance {
                keep[worstIndex] = true
                stack.append((startIndex, worstIndex))
                stack.append((worstIndex, endIndex))
            }
        }

        return points.enumerated().compactMap { keep[$0.offset] ? $0.element : nil }
    }
}

/// Zásoba inkoustu jednoho hráče.
public struct InkTank: Equatable, Codable, Sendable {
    public private(set) var amount: Double

    public init(amount: Double = StrokeRules.inkCapacity) {
        self.amount = amount
    }

    public var fraction: Double {
        amount / StrokeRules.inkCapacity
    }

    /// Doplní inkoust a **vrátí přebytek**, který se do nádrže už nevešel.
    /// Z něj se nabíjejí karty: dokud hráč kreslí, nádrž se nenaplní
    /// a karty nerostou.
    @discardableResult
    public mutating func refill(dt: Double) -> Double {
        let wanted = amount + StrokeRules.inkRefillPerSecond * dt
        amount = min(StrokeRules.inkCapacity, wanted)
        return max(0, wanted - StrokeRules.inkCapacity)
    }

    /// Zkusí utratit inkoust. Vrátí `false`, když ho hráč nemá dost —
    /// tah se pak vůbec nenakreslí.
    public mutating func spend(_ cost: Double) -> Bool {
        guard cost <= amount else { return false }
        amount -= cost
        return true
    }

    /// Přidá inkoust navíc (comeback po gólu, budoucí power-upy).
    /// Nikdy nepřeteče přes kapacitu.
    public mutating func grant(_ bonus: Double) {
        amount = min(StrokeRules.inkCapacity, amount + max(0, bonus))
    }
}
