import Foundation

/// Fyzický popis jednoho modelu iPhonu.
///
/// Tohle je základ celé hry: aby kulička plynule přetekla z displeje na displej,
/// musí každé zařízení vědět, jak je jeho obrazovka **fyzicky velká v milimetrech**
/// a jak silný má kolem ní **rámeček**. iOS API dá jen body a pixely — milimetry ne.
/// Proto katalog.
public struct PhoneModel: Equatable, Hashable, Codable, Sendable {

    /// Identifikátor z `hw.machine`, např. "iPhone16,1".
    public let identifier: String

    /// Jméno pro člověka, např. "iPhone 15 Pro".
    public let marketingName: String

    /// Logické rozlišení na výšku (portrait), v bodech. Např. 393 × 852.
    public let pointSize: Vec2

    /// Násobek bodů na pixely — 2 nebo 3.
    public let scale: Double

    /// Hustota pixelů (pixels per inch) — z Apple specs.
    public let ppi: Double

    /// Fyzické rozměry **těla** telefonu na výšku (portrait), v mm. Šířka × výška.
    public let bodySize: Vec2

    /// Rok uvedení — jen pro řazení v UI.
    public let year: Int

    /// Přesnost dat. `.verified` = z Apple tech specs. `.estimated` = odhad,
    /// hra funguje, ale spára mezi displeji může být o milimetr mimo.
    public let confidence: Confidence

    public enum Confidence: String, Codable, Sendable {
        case verified
        case estimated
    }

    public init(
        identifier: String,
        marketingName: String,
        pointSize: Vec2,
        scale: Double,
        ppi: Double,
        bodySize: Vec2,
        year: Int,
        confidence: Confidence = .verified
    ) {
        self.identifier = identifier
        self.marketingName = marketingName
        self.pointSize = pointSize
        self.scale = scale
        self.ppi = ppi
        self.bodySize = bodySize
        self.year = year
        self.confidence = confidence
    }

    // MARK: - Odvozené fyzické rozměry

    private static let mmPerInch: Double = 25.4

    /// Kolik milimetrů měří jeden logický bod. Tímhle číslem se převádí
    /// celý svět hry na obrazovku a zpátky.
    public var millimetersPerPoint: Double {
        scale / ppi * Self.mmPerInch
    }

    /// Fyzická velikost **aktivní plochy** displeje (portrait), v mm.
    /// Spočítané, ne tabulkové — pixely a PPI známe přesně.
    public var screenSize: Vec2 {
        pointSize * millimetersPerPoint
    }

    /// Šířka bočního rámečku (levý = pravý), v mm.
    public var bezelHorizontal: Double {
        max((bodySize.x - screenSize.x) / 2, 0)
    }

    /// Výška horního/dolního rámečku, v mm.
    ///
    /// Pozor: u telefonů s home buttonem (SE, 8) je tenhle rámeček obří — přes 17 mm.
    /// Znamená to velkou mrtvou zónu, když leží dva takové telefony nad sebou.
    /// Není to chyba, je to fyzika. Hra s tím počítá.
    public var bezelVertical: Double {
        max((bodySize.y - screenSize.y) / 2, 0)
    }

    /// Poměr stran displeje — pro rychlou kontrolu při detekci.
    public var aspectRatio: Double {
        pointSize.y / pointSize.x
    }
}
