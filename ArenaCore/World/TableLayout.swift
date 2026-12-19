import Foundation

/// Jak se telefony skládají na stůl.
///
/// ### Proč se telefony musí dotýkat
/// Kulička musí být pořád vidět. Jakmile mezi telefony vznikne prázdné místo,
/// kulička v něm zmizí a hra se rozpadne. Telefony proto musí tvořit souvislou
/// dlažbu. Jediná povolená mezera je nutné zlo: dva rámečky, které se dotýkají.
/// Tou kulička proletí neviditelná a vynoří se přesně tam, kde má.
///
/// ### Pravidlo férovosti
/// Rozložení je férové, právě když existuje symetrie stolu, která převede
/// libovolného hráče na libovolného jiného. Řada telefonů vedle sebe to
/// **nesplňuje** — krajní hráč má za zády roh, prostřední ne. Proto tu není.
public enum TableLayout: String, Codable, CaseIterable, Sendable {

    /// 2 hráči proti sobě, oba telefony na šířku, dlouhými hranami k sobě.
    case duel

    /// 4 hráči ve větrníku: každý telefon je otočením předchozího o 90°.
    /// Dokonale férové — otočením stolu o čtvrt otáčky přejde každý hráč
    /// v následujícího. Uprostřed zbývá čtvercová díra, ze které se stane
    /// **ostrov** (pevná zeď). Kulička kolem něj obíhá.
    case pinwheel

    /// 4 hráči, souvislý obdélník: dva telefony na šířku uprostřed nad sebou,
    /// dva nastojato po stranách. Žádná díra, ale **není to úplně férové** —
    /// hráči uprostřed brání dlouhou hranu, hráči po stranách krátkou, a žádné
    /// otočení stolu je nezamění. Branky se dorovnají na stejnou délku, ale
    /// role zůstanou různé. Alternativa, ne výchozí volba.
    case cross

    /// 3 hráči, obrácené C: hráč 1 nahoře na šířku, hráč 3 pod ním na šířku,
    /// hráč 2 vpravo na výšku přes oba. Spoj mezi 1 a 3 je zazděný (ostrov),
    /// takže kulička jede 1 → 2 → 3 a zpět. Branky 1 a 3 jsou na levé
    /// (vnější krátké) hraně, branka 2 na pravé.
    ///
    /// **Není férové** — hráč 2 sousedí s oběma a oba útočí na něj.
    /// Pro prototyp vědomě přijato (19. 12. 2026).
    case cee

    public var playerRange: ClosedRange<Int> {
        switch self {
        case .duel:               return 2...2
        case .cee:                return 3...3
        case .pinwheel, .cross:   return 4...4
        }
    }

    public func supports(playerCount: Int) -> Bool {
        playerRange.contains(playerCount)
    }

    public var displayName: String {
        switch self {
        case .duel:     return "Souboj"
        case .pinwheel: return "Větrník"
        case .cross:    return "Kříž"
        case .cee:      return "Céčko"
        }
    }

    /// Je rozložení dokonale férové (symetrie působí na hráče tranzitivně)?
    public var isPerfectlyFair: Bool {
        switch self {
        case .duel, .pinwheel: return true
        case .cross, .cee:     return false
        }
    }

    /// Rozložení, která dávají smysl pro daný počet hráčů. Férová první.
    public static func available(for playerCount: Int) -> [TableLayout] {
        allCases
            .filter { $0.supports(playerCount: playerCount) }
            .sorted { $0.isPerfectlyFair && !$1.isPerfectlyFair }
    }
}

/// Hotový stůl: kdo kde sedí, jak velký je svět a co je uprostřed.
public struct Table: Equatable, Codable, Sendable {
    public let layout: TableLayout
    public let seats: [Seat]

    /// Obdélník, který pokrývají všechny aktivní plochy dohromady.
    /// Zdi se stavějí po jeho obvodu.
    public let bounds: Rect

    /// Ostrov uprostřed stolu — plocha, kterou nepokrývá žádný displej.
    /// U větrníku je to čtverec, kolem kterého kulička obíhá; jinde `nil`.
    /// Hra kolem něj postaví zeď, takže se do něj kulička nedostane.
    public let island: Rect?

    public init(layout: TableLayout, seats: [Seat], bounds: Rect, island: Rect?) {
        self.layout = layout
        self.seats = seats
        self.bounds = bounds
        self.island = island
    }

    public var playerCount: Int { seats.count }

    public func seat(for index: Int) -> Seat? {
        seats.first { $0.index == index }
    }

    /// Kde kulička začíná. Nesmí to být v ostrově.
    public var servePoint: Vec2 {
        switch layout {
        case .cee:
            // Střed céčka padá do zazděného spoje mezi 1 a 3 → začne se
            // u hráče 2, který jediný sousedí s oběma.
            return seats[1].screenRect.center
        default:
            guard let island else { return bounds.center }
            return bounds.center + Vec2(island.width * 0.9, 0)
        }
    }

    /// Kde smí hráč kreslit: polovina jeho displeje u **jeho** hrany
    /// (`seatDirection`). Půlka blíž k soupeřům je zakázaná.
    public func drawZone(for seat: Seat) -> Rect {
        let s = seat.screenRect
        let d = seat.seatDirection
        if abs(d.x) > abs(d.y) {
            let x = d.x > 0 ? s.center.x : s.minX
            return Rect(origin: Vec2(x, s.minY), size: Vec2(s.width / 2, s.height))
        } else {
            let y = d.y > 0 ? s.center.y : s.minY
            return Rect(origin: Vec2(s.minX, y), size: Vec2(s.width, s.height / 2))
        }
    }

    // MARK: - Škodicí pás

    /// Hrací plocha **bez** škodicích pásů. Zdi a branky se staví po jejím
    /// obvodu, ne po obvodu celého stolu.
    ///
    /// Před každým hráčem (na jeho vnější hraně, tam kde sedí) se ukrojí pruh
    /// displeje, ve kterém leží jeho karty. Hraje se tedy na menší ploše než
    /// je součet displejů — to je záměr, ne chyba: karty musí být po ruce
    /// a přitom **na vlastním telefonu**, protože na soupeřův nikdo nedosáhne.
    public var playBounds: Rect {
        var minX = bounds.minX, maxX = bounds.maxX
        var minY = bounds.minY, maxY = bounds.maxY

        // Každá strana stolu se ukrojí jen jednou, i když na ní sedí víc
        // hráčů (céčko: hráči 1 a 3 oba vlevo).
        var cut = Set<String>()
        for seat in seats {
            let direction = seat.seatDirection
            let side = abs(direction.x) > abs(direction.y)
                ? (direction.x > 0 ? "E" : "W")
                : (direction.y > 0 ? "N" : "S")
            guard cut.insert(side).inserted else { continue }
            if abs(direction.x) > abs(direction.y) {
                if direction.x > 0 { maxX -= ArenaRules.cardBandDepth }
                else { minX += ArenaRules.cardBandDepth }
            } else {
                if direction.y > 0 { maxY -= ArenaRules.cardBandDepth }
                else { minY += ArenaRules.cardBandDepth }
            }
        }

        return Rect(origin: Vec2(minX, minY), size: Vec2(maxX - minX, maxY - minY))
    }

    /// Pruh s kartami jednoho hráče: mezi hranou hrací plochy a vnějším
    /// okrajem jeho displeje, široký přes celý jeho displej.
    public func cardBand(for seat: Seat) -> Rect {
        let screen = seat.screenRect
        let play = playBounds
        let direction = seat.seatDirection

        if abs(direction.x) > abs(direction.y) {
            let x = direction.x > 0 ? play.maxX : screen.minX
            return Rect(origin: Vec2(x, screen.minY),
                        size: Vec2(ArenaRules.cardBandDepth, screen.height))
        } else {
            let y = direction.y > 0 ? play.maxY : screen.minY
            return Rect(origin: Vec2(screen.minX, y),
                        size: Vec2(screen.width, ArenaRules.cardBandDepth))
        }
    }
}

public enum TableBuilder {

    private static let deg90 = Double.pi / 2

    /// Postaví stůl z modelů telefonů, které se připojily.
    ///
    /// Telefony můžou být různé — mini vedle Pro Max. Layout je skládá podle
    /// skutečných rozměrů těla, takže se dotýkají, i když jsou nestejné.
    public static func build(layout: TableLayout, phones: [PhoneModel]) -> Table {
        precondition(layout.supports(playerCount: phones.count),
                     "Rozložení \(layout) nezvládne \(phones.count) hráčů")

        let seats: [Seat]
        var island: Rect?

        switch layout {
        case .duel:
            seats = buildDuel(phones)
        case .pinwheel:
            (seats, island) = buildPinwheel(phones)
        case .cross:
            seats = buildCross(phones)
        case .cee:
            (seats, island) = buildCee(phones)
        }

        let bounds = seats.dropFirst().reduce(seats[0].screenRect) { $0.union($1.screenRect) }
        return Table(layout: layout, seats: seats, bounds: bounds, island: island)
    }

    // MARK: - Souboj (2 hráči)

    /// Oba telefony na šířku, dlouhé hrany se dotýkají na ose y = 0.
    /// Hráč 0 sedí na jihu, hráč 1 na severu.
    private static func buildDuel(_ phones: [PhoneModel]) -> [Seat] {
        let south = phones[0]
        let north = phones[1]

        // Po natočení na šířku je výška těla ve světě rovna jeho šířce na výšku.
        let southDepth = south.bodySize.x
        let northDepth = north.bodySize.x

        return [
            Seat(index: 0, phone: south,
                 center: Vec2(0, -southDepth / 2),
                 bodyRotation: -deg90,
                 seatDirection: Vec2(0, -1)),
            Seat(index: 1, phone: north,
                 center: Vec2(0, northDepth / 2),
                 bodyRotation: deg90,
                 seatDirection: Vec2(0, 1)),
        ]
    }

    // MARK: - Větrník (4 hráči)

    /// Čtyři telefony rotačně kolem středu, každý otočený o 90° proti předchozímu.
    ///
    /// Se čtyřmi stejnými telefony (šířka `w`, výška `h`) vznikne čtverec o straně
    /// `w + h` s dírou `(h − w) × (h − w)` přesně uprostřed. Z díry se stane ostrov.
    ///
    /// Pokud se modely liší, počítá se se **slotem podle největšího** telefonu
    /// a menší se ve svém slotu vycentruje — jinak by se větrník neuzavřel.
    /// Rozdíl je pár milimetrů a projeví se jen jako o chlup širší spára.
    private static func buildPinwheel(_ phones: [PhoneModel]) -> ([Seat], Rect?) {
        let w = phones.map(\.bodySize.x).max() ?? 0   // krátká strana těla
        let h = phones.map(\.bodySize.y).max() ?? 0   // dlouhá strana těla

        // Odvozeno z rozmístění ve čtverci o straně (w + h), přepočteno na střed
        // v počátku. Každý další bod je předchozí otočený o −90° — tím je zaručená
        // rotační symetrie, a tedy férovost.
        let centers = [
            Vec2(-w / 2,  h / 2),   // hráč 0 — nahoře, na šířku
            Vec2( h / 2,  w / 2),   // hráč 1 — vpravo, nastojato
            Vec2( w / 2, -h / 2),   // hráč 2 — dole, na šířku
            Vec2(-h / 2, -w / 2),   // hráč 3 — vlevo, nastojato
        ]
        let seatDirections = [
            Vec2( 0,  1),
            Vec2( 1,  0),
            Vec2( 0, -1),
            Vec2(-1,  0),
        ]

        let seats = phones.enumerated().map { index, phone in
            Seat(index: index,
                 phone: phone,
                 center: centers[index],
                 bodyRotation: deg90 - Double(index) * deg90,
                 seatDirection: seatDirections[index])
        }

        // Díra uprostřed je čtverec o straně (h − w), vycentrovaný v počátku.
        // U telefonů s velkým rámečkem (SE) je o kousek větší — počítáme s těly,
        // ne s displeji, a hráč stejně vidí jen displeje.
        let islandSide = h - w
        let island = islandSide > 1
            ? Rect(centeredAt: .zero, size: Vec2(islandSide, islandSide))
            : nil

        return (seats, island)
    }

    // MARK: - Kříž (4 hráči, souvislý obdélník)

    /// Dva telefony na šířku uprostřed nad sebou, dva nastojato po stranách.
    /// Hráči: 0 = nahoře, 1 = vpravo, 2 = dole, 3 = vlevo.
    private static func buildCross(_ phones: [PhoneModel]) -> [Seat] {
        let top = phones[0]
        let right = phones[1]
        let bottom = phones[2]
        let left = phones[3]

        // Střední sloupec: dva telefony na šířku nad sebou.
        let columnWidth = max(top.bodySize.y, bottom.bodySize.y)
        let columnHeight = top.bodySize.x + bottom.bodySize.x

        // Boční telefony stojí nastojato a vycentrují se na výšku sloupce.
        let leftX = -columnWidth / 2 - left.bodySize.x / 2
        let rightX = columnWidth / 2 + right.bodySize.x / 2

        // Sloupec: horní telefon nad osou, dolní pod ní. Střed sloupce je v nule,
        // takže se stůl nerozjede, i když jsou telefony různě velké.
        let topY = columnHeight / 2 - top.bodySize.x / 2
        let bottomY = -columnHeight / 2 + bottom.bodySize.x / 2

        return [
            Seat(index: 0, phone: top,
                 center: Vec2(0, topY),
                 bodyRotation: deg90,
                 seatDirection: Vec2(0, 1)),
            Seat(index: 1, phone: right,
                 center: Vec2(rightX, 0),
                 bodyRotation: 0,
                 seatDirection: Vec2(1, 0)),
            Seat(index: 2, phone: bottom,
                 center: Vec2(0, bottomY),
                 bodyRotation: -deg90,
                 seatDirection: Vec2(0, -1)),
            Seat(index: 3, phone: left,
                 center: Vec2(leftX, 0),
                 bodyRotation: 0,
                 seatDirection: Vec2(-1, 0)),
        ]
    }

    // MARK: - Céčko (3 hráči)

    /// Hráč 0 (v UI „1") nahoře na šířku, hráč 2 („3") pod ním na šířku,
    /// hráč 1 („2") vpravo na výšku. Spoj mezi horním a dolním je na y = 0,
    /// levá hrana telefonu na výšku na x = 0.
    ///
    /// Se stejnými modely přečnívá telefon na výšku o pár mm (iPhone 15:
    /// 147,6 vs 2 × 71,6). S různými modely víc — to chytí obvodová zeď,
    /// jen se kus displeje nevyužije.
    private static func buildCee(_ phones: [PhoneModel]) -> ([Seat], Rect?) {
        let top = phones[0]
        let right = phones[1]
        let bottom = phones[2]

        let seats = [
            Seat(index: 0, phone: top,
                 center: Vec2(-top.bodySize.y / 2, top.bodySize.x / 2),
                 bodyRotation: -deg90,
                 seatDirection: Vec2(-1, 0)),
            Seat(index: 1, phone: right,
                 center: Vec2(right.bodySize.x / 2, 0),
                 bodyRotation: 0,
                 seatDirection: Vec2(1, 0)),
            Seat(index: 2, phone: bottom,
                 center: Vec2(-bottom.bodySize.y / 2, -bottom.bodySize.x / 2),
                 bodyRotation: -deg90,
                 seatDirection: Vec2(-1, 0)),
        ]

        // Zazděný spoj: mrtvý pás rámečků mezi displeji 1 a 3, od levého
        // okraje stolu až po začátek displeje hráče 2. Bez něj by kulička
        // jela z 1 rovnou do 3 neviditelně pod rámečky.
        let left = min(seats[0].screenRect.minX, seats[2].screenRect.minX)
        let lower = seats[2].screenRect.maxY
        let upper = seats[0].screenRect.minY
        let island = Rect(origin: Vec2(left, lower),
                          size: Vec2(seats[1].screenRect.minX - left, upper - lower))

        return (seats, island)
    }
}
