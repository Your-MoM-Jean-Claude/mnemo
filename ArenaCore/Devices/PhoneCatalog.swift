import Foundation

/// Katalog fyzických rozměrů iPhonů.
///
/// Rozměry těla jsou z Apple tech specs (portrait: šířka × výška v mm).
/// Velikost aktivní plochy se **nezadává** — dopočítá se z rozlišení a PPI,
/// viz `PhoneModel.screenSize`. Tabulkové je jen to, co se spočítat nedá.
///
/// Modely označené `.estimated` mají rozměry těla odhadnuté. Hra na nich běží,
/// ale spára mezi displeji může být o milimetr nepřesná — proto je v UI
/// k dispozici ruční doladění (viz `Calibration`).
public enum PhoneCatalog {

    public static let all: [PhoneModel] = [

        // MARK: - Home button (obří horní/dolní rámeček)

        PhoneModel(identifier: "iPhone10,1", marketingName: "iPhone 8",
                   pointSize: Vec2(375, 667), scale: 2, ppi: 326,
                   bodySize: Vec2(67.3, 138.4), year: 2017),

        PhoneModel(identifier: "iPhone10,2", marketingName: "iPhone 8 Plus",
                   pointSize: Vec2(414, 736), scale: 3, ppi: 401,
                   bodySize: Vec2(78.1, 158.4), year: 2017),

        PhoneModel(identifier: "iPhone12,8", marketingName: "iPhone SE (2. gen)",
                   pointSize: Vec2(375, 667), scale: 2, ppi: 326,
                   bodySize: Vec2(67.3, 138.4), year: 2020),

        PhoneModel(identifier: "iPhone14,6", marketingName: "iPhone SE (3. gen)",
                   pointSize: Vec2(375, 667), scale: 2, ppi: 326,
                   bodySize: Vec2(67.3, 138.4), year: 2022),

        // MARK: - Výřez (notch)

        PhoneModel(identifier: "iPhone10,3", marketingName: "iPhone X",
                   pointSize: Vec2(375, 812), scale: 3, ppi: 458,
                   bodySize: Vec2(70.9, 143.6), year: 2017),

        PhoneModel(identifier: "iPhone11,2", marketingName: "iPhone XS",
                   pointSize: Vec2(375, 812), scale: 3, ppi: 458,
                   bodySize: Vec2(70.9, 143.6), year: 2018),

        PhoneModel(identifier: "iPhone11,6", marketingName: "iPhone XS Max",
                   pointSize: Vec2(414, 896), scale: 3, ppi: 458,
                   bodySize: Vec2(77.4, 157.5), year: 2018),

        PhoneModel(identifier: "iPhone11,8", marketingName: "iPhone XR",
                   pointSize: Vec2(414, 896), scale: 2, ppi: 326,
                   bodySize: Vec2(75.7, 150.9), year: 2018),

        PhoneModel(identifier: "iPhone12,1", marketingName: "iPhone 11",
                   pointSize: Vec2(414, 896), scale: 2, ppi: 326,
                   bodySize: Vec2(75.7, 150.9), year: 2019),

        PhoneModel(identifier: "iPhone12,3", marketingName: "iPhone 11 Pro",
                   pointSize: Vec2(375, 812), scale: 3, ppi: 458,
                   bodySize: Vec2(71.4, 144.0), year: 2019),

        PhoneModel(identifier: "iPhone12,5", marketingName: "iPhone 11 Pro Max",
                   pointSize: Vec2(414, 896), scale: 3, ppi: 458,
                   bodySize: Vec2(77.8, 158.0), year: 2019),

        PhoneModel(identifier: "iPhone13,1", marketingName: "iPhone 12 mini",
                   pointSize: Vec2(375, 812), scale: 3, ppi: 476,
                   bodySize: Vec2(64.2, 131.5), year: 2020),

        PhoneModel(identifier: "iPhone13,2", marketingName: "iPhone 12",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2020),

        PhoneModel(identifier: "iPhone13,3", marketingName: "iPhone 12 Pro",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2020),

        PhoneModel(identifier: "iPhone13,4", marketingName: "iPhone 12 Pro Max",
                   pointSize: Vec2(428, 926), scale: 3, ppi: 458,
                   bodySize: Vec2(78.1, 160.8), year: 2020),

        PhoneModel(identifier: "iPhone14,4", marketingName: "iPhone 13 mini",
                   pointSize: Vec2(375, 812), scale: 3, ppi: 476,
                   bodySize: Vec2(64.2, 131.5), year: 2021),

        PhoneModel(identifier: "iPhone14,5", marketingName: "iPhone 13",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2021),

        PhoneModel(identifier: "iPhone14,2", marketingName: "iPhone 13 Pro",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2021),

        PhoneModel(identifier: "iPhone14,3", marketingName: "iPhone 13 Pro Max",
                   pointSize: Vec2(428, 926), scale: 3, ppi: 458,
                   bodySize: Vec2(78.1, 160.8), year: 2021),

        PhoneModel(identifier: "iPhone14,7", marketingName: "iPhone 14",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2022),

        PhoneModel(identifier: "iPhone14,8", marketingName: "iPhone 14 Plus",
                   pointSize: Vec2(428, 926), scale: 3, ppi: 458,
                   bodySize: Vec2(78.1, 160.8), year: 2022),

        PhoneModel(identifier: "iPhone17,5", marketingName: "iPhone 16e",
                   pointSize: Vec2(390, 844), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 146.7), year: 2025),

        // MARK: - Dynamic Island

        PhoneModel(identifier: "iPhone15,2", marketingName: "iPhone 14 Pro",
                   pointSize: Vec2(393, 852), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 147.5), year: 2022),

        PhoneModel(identifier: "iPhone15,3", marketingName: "iPhone 14 Pro Max",
                   pointSize: Vec2(430, 932), scale: 3, ppi: 460,
                   bodySize: Vec2(77.6, 160.7), year: 2022),

        PhoneModel(identifier: "iPhone15,4", marketingName: "iPhone 15",
                   pointSize: Vec2(393, 852), scale: 3, ppi: 460,
                   bodySize: Vec2(71.6, 147.6), year: 2023),

        PhoneModel(identifier: "iPhone15,5", marketingName: "iPhone 15 Plus",
                   pointSize: Vec2(430, 932), scale: 3, ppi: 460,
                   bodySize: Vec2(77.8, 160.9), year: 2023),

        PhoneModel(identifier: "iPhone16,1", marketingName: "iPhone 15 Pro",
                   pointSize: Vec2(393, 852), scale: 3, ppi: 460,
                   bodySize: Vec2(70.6, 146.6), year: 2023),

        PhoneModel(identifier: "iPhone16,2", marketingName: "iPhone 15 Pro Max",
                   pointSize: Vec2(430, 932), scale: 3, ppi: 460,
                   bodySize: Vec2(76.7, 159.9), year: 2023),

        PhoneModel(identifier: "iPhone17,3", marketingName: "iPhone 16",
                   pointSize: Vec2(393, 852), scale: 3, ppi: 460,
                   bodySize: Vec2(71.6, 147.6), year: 2024),

        PhoneModel(identifier: "iPhone17,4", marketingName: "iPhone 16 Plus",
                   pointSize: Vec2(430, 932), scale: 3, ppi: 460,
                   bodySize: Vec2(77.8, 160.9), year: 2024),

        PhoneModel(identifier: "iPhone17,1", marketingName: "iPhone 16 Pro",
                   pointSize: Vec2(402, 874), scale: 3, ppi: 460,
                   bodySize: Vec2(71.5, 149.6), year: 2024),

        PhoneModel(identifier: "iPhone17,2", marketingName: "iPhone 16 Pro Max",
                   pointSize: Vec2(440, 956), scale: 3, ppi: 460,
                   bodySize: Vec2(77.6, 163.0), year: 2024),

        // Řada 17 — rozměry těla zatím ODHADNUTÉ, ověřit proti Apple tech specs.
        // Rozlišení a PPI sedí; nepřesný může být jen rámeček (± ~1 mm).
        PhoneModel(identifier: "iPhone18,3", marketingName: "iPhone 17",
                   pointSize: Vec2(402, 874), scale: 3, ppi: 460,
                   bodySize: Vec2(71.9, 149.6), year: 2025, confidence: .estimated),

        PhoneModel(identifier: "iPhone18,4", marketingName: "iPhone Air",
                   pointSize: Vec2(420, 912), scale: 3, ppi: 460,
                   bodySize: Vec2(74.7, 156.2), year: 2025, confidence: .estimated),

        PhoneModel(identifier: "iPhone18,1", marketingName: "iPhone 17 Pro",
                   pointSize: Vec2(402, 874), scale: 3, ppi: 460,
                   bodySize: Vec2(71.9, 150.0), year: 2025, confidence: .estimated),

        PhoneModel(identifier: "iPhone18,2", marketingName: "iPhone 17 Pro Max",
                   pointSize: Vec2(440, 956), scale: 3, ppi: 460,
                   bodySize: Vec2(77.9, 163.4), year: 2025, confidence: .estimated),
    ]

    /// Vyhledání podle `hw.machine`.
    public static func model(identifier: String) -> PhoneModel? {
        all.first { $0.identifier == identifier }
    }

    /// Modely seřazené pro ruční výběr v UI — nejnovější nahoře.
    public static var forPicker: [PhoneModel] {
        all.sorted { lhs, rhs in
            if lhs.year != rhs.year { return lhs.year > rhs.year }
            return lhs.marketingName < rhs.marketingName
        }
    }

    /// Záchranná síť pro telefon, který v katalogu není (nový model, o kterém
    /// tahle verze aplikace neví).
    ///
    /// Rozlišení a scale zjistíme z `UIScreen` vždy. PPI odhadneme podle modelu
    /// se shodným rozlišením; rámeček podle typického poměru u moderních iPhonů.
    /// Výsledek je hratelný — a hráč ho může doladit ručně.
    public static func fallback(
        identifier: String,
        pointSize: Vec2,
        scale: Double
    ) -> PhoneModel {
        let twin = all.first { $0.pointSize == pointSize && $0.scale == scale }
        let ppi = twin?.ppi ?? (scale >= 3 ? 460 : 326)

        let screen = pointSize * (scale / ppi * 25.4)
        // Moderní iPhony mají rámeček zhruba 2,7 mm po celém obvodu.
        let assumedBezel = 2.7
        let body = twin?.bodySize ?? (screen + Vec2(2 * assumedBezel, 2 * assumedBezel))

        return PhoneModel(
            identifier: identifier,
            marketingName: "Neznámý iPhone (\(identifier))",
            pointSize: pointSize,
            scale: scale,
            ppi: ppi,
            bodySize: body,
            year: 9999,
            confidence: .estimated
        )
    }
}
