import CoreGraphics
import ArenaCore

/// Převod ze světa (mm) na obrazovku (body).
///
/// Existují dva a **hra mezi nimi nepozná rozdíl**. Renderer i fyzika dostanou
/// pořád ta samá data v milimetrech; mění se jen tenhle převod. Díky tomu
/// je God View pravdivý: co v něm uvidíš, uvidíš i v reálné hře na čtyřech
/// telefonech.
public enum Viewport {

    /// Skutečná hra: telefon ukazuje ten výřez světa, který fyzicky zabírá.
    /// Kulička má na displeji přesně tu velikost, jakou má na stole.
    case player(Seat)

    /// Vývojářský režim: celý stůl se vejde na jednu obrazovku.
    /// Zmenšený, ale geometricky totožný — jen se na něj koukáš z výšky.
    case god(table: Table, screenSize: CGSize, padding: CGFloat)

    /// Kolik bodů obrazovky připadá na jeden milimetr světa.
    public var pointsPerMillimeter: CGFloat {
        switch self {
        case .player(let seat):
            return 1 / CGFloat(seat.millimetersPerPoint)

        case .god(let table, let screenSize, let padding):
            let available = CGSize(width: screenSize.width - 2 * padding,
                                   height: screenSize.height - 2 * padding)
            let scaleX = available.width / CGFloat(table.bounds.width)
            let scaleY = available.height / CGFloat(table.bounds.height)
            return min(scaleX, scaleY)
        }
    }

    /// Svět → scéna (SpriteKit: počátek vlevo dole, osa Y nahoru).
    public func point(_ world: Vec2) -> CGPoint {
        switch self {
        case .player(let seat):
            let screen = seat.worldToScreen(world)
            return CGPoint(x: screen.x, y: screen.y)

        case .god(let table, let screenSize, _):
            let scale = pointsPerMillimeter
            let offset = world - table.bounds.center
            return CGPoint(x: screenSize.width / 2 + CGFloat(offset.x) * scale,
                           y: screenSize.height / 2 + CGFloat(offset.y) * scale)
        }
    }

    /// Scéna → svět. Potřeba, když hráč táhne prstem po displeji.
    public func world(_ point: CGPoint) -> Vec2 {
        switch self {
        case .player(let seat):
            return seat.screenToWorld(Vec2(Double(point.x), Double(point.y)))

        case .god(let table, let screenSize, _):
            let scale = pointsPerMillimeter
            let dx = (point.x - screenSize.width / 2) / scale
            let dy = (point.y - screenSize.height / 2) / scale
            return table.bounds.center + Vec2(Double(dx), Double(dy))
        }
    }

    /// Délka ve světě (mm) → délka na obrazovce (body).
    public func length(_ millimeters: Double) -> CGFloat {
        CGFloat(millimeters) * pointsPerMillimeter
    }

    /// O kolik otočit text a tlačítka, aby je hráč četl zpříma.
    public var uiRotation: CGFloat {
        switch self {
        case .player(let seat): return CGFloat(seat.uiRotation)
        case .god:              return 0
        }
    }

    /// Vidí tenhle pohled celý stůl najednou?
    public var isGodView: Bool {
        if case .god = self { return true }
        return false
    }
}
