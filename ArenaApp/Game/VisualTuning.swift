import Foundation

/// Vizuální hodnoty, které ladicí panel mění za běhu a renderer je čte každý
/// snímek. Fyzikální hodnoty žijou v `ArenaRules`; tohle je čistě vzhled,
/// proto sedí v app vrstvě, ne v jádře.
public enum VisualTuning {
    /// Násobek záře kuličky (0 = matná, 2 = výrazná).
    public static var glowScale: Double = 1.0

    /// Délka kometí stopy za kuličkou (počet posledních poloh).
    public static var trailLength: Int = 14
}
