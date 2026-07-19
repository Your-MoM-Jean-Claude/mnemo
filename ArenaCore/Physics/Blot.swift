import Foundation

/// Kaňka: šplíchanec inkoustu, který hráč hodí soupeři na displej.
///
/// **Nezasahuje do fyziky.** Kulička jí proletí, jako by tam nebyla — kaňka
/// jen **zakrývá výhled**. V tom je celý vtip: soupeř pořád může všechno,
/// jen chvíli nevidí, kam. Kdyby kaňka odrážela nebo brzdila, byla by z toho
/// druhá čára a hra by se rozpadla na hádku, komu co kde překáží.
///
/// Cena je v inkoustu, takže házení kaněk je vždycky na úkor vlastní obrany.
public struct Blot: Equatable, Codable, Sendable, Identifiable {

    public let id: UInt64

    /// Kdo ji hodil — jeho kaňky se mu samotnému nekreslí přes výhled.
    public let thrownBy: Int

    /// Kam dopadla (mm ve světě).
    public let position: Vec2

    /// Jak je velká (mm). Roste s tím, kolik inkoustu do ní hráč dal.
    public let radius: Double

    /// Herní čas vzniku.
    public let bornAt: Double

    /// Tvar cákance — z něj si renderer odvodí nepravidelné laloky, aby
    /// nevypadala jako kolečko. Deterministické, takže je všude stejná.
    public let seed: UInt64

    public init(id: UInt64, thrownBy: Int, position: Vec2,
                radius: Double, bornAt: Double, seed: UInt64) {
        self.id = id
        self.thrownBy = thrownBy
        self.position = position
        self.radius = radius
        self.bornAt = bornAt
        self.seed = seed
    }

    /// Kolik života kaňce zbývá, 1 → 0. Renderer podle toho stéká a bledne.
    public func remainingLife(at time: Double) -> Double {
        guard BlotRules.lifetime > 0 else { return 0 }
        return max(0, min(1, 1 - (time - bornAt) / BlotRules.lifetime))
    }

    public func isAlive(at time: Double) -> Bool {
        time - bornAt < BlotRules.lifetime
    }
}

public enum BlotRules {

    /// Jak dlouho kaňka vydrží, než steče (s). Krátce — má rozhodit jeden
    /// útok, ne zaslepit celý zápas.
    public static var lifetime: Double = 4.5

    /// Kolik inkoustu stojí jedna kaňka (mm zásoby). Zhruba jako slušná čára,
    /// takže je to opravdová volba: buď bráním, nebo škodím.
    public static var inkCost: Double = 55

    /// Velikost kaňky (mm).
    public static var radius: Double = 26

    /// Nejkratší prodleva mezi kaňkami jednoho hráče (s) — jinak by šlo
    /// soupeři displej rovnou zalít.
    public static var cooldown: Double = 2.5
}
