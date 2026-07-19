import Foundation

/// Karty, kterými se dá zatopit soupeři.
///
/// ### Pravidlo, ze kterého celý systém vychází
/// **Každý hráč sahá jen na svůj telefon.** Na soupeřův displej nedosáhne —
/// proto se schválnost nedá „položit" k němu. Kartu si hráč aktivuje u sebe
/// a její účinek doputuje k soupeři **s kuličkou**: spustí se ve chvíli, kdy
/// mu kulička odejde z displeje, a platí, dokud je u soupeře.
///
/// Tím je i spravedlivá: soupeř vidí, co přilétá, a má šanci to uhrát.
public enum SabotageCard: String, Equatable, Codable, Sendable, CaseIterable {

    /// Soupeři se na chvíli obrátí odpal — čára i pálka ho pošlou na opačnou
    /// stranu. Nejtvrdší karta, proto má **pevný strop 5 s**: kdyby platila
    /// „dokud je kulička u soupeře" a on ji udržel u sebe, bylo by to trápení.
    case reversedAim

    /// Kulička dorazí obalená inkoustem — je tmavá a špatně vidět.
    case inkedBall

    /// Kaňka, kterou hráč po aktivaci **vystřelí prakem** ze svého telefonu.
    /// Kam dopadne, tam zůstane až do nejbližšího gólu.
    case slungBlot

    /// Těžká kulička: letí pomaleji, ale soupeřova čára i pálka s ní hnou míň.
    case heavyBall

    /// Zamrzlý inkoust: soupeř chvíli nemůže kreslit.
    case frozenInk

    public var title: String {
        switch self {
        case .reversedAim: return "OBRÁCENĚ"
        case .inkedBall:   return "ZAKALENÁ"
        case .slungBlot:   return "KAŇKA"
        case .heavyBall:   return "TĚŽKÁ"
        case .frozenInk:   return "MRÁZ"
        }
    }

    /// Krátké vysvětlení do pásu s kartami.
    public var subtitle: String {
        switch self {
        case .reversedAim: return "soupeři se otočí odpal"
        case .inkedBall:   return "kulička dorazí tmavá"
        case .slungBlot:   return "vystřel kaňku na stůl"
        case .heavyBall:   return "těžko se s ní hne"
        case .frozenInk:   return "soupeř chvíli nekreslí"
        }
    }

    /// Kolik nabití karta spotřebuje (0…1 z plné nádrže karet).
    public var cost: Double {
        switch self {
        case .reversedAim: return 1.0
        case .inkedBall:   return 0.6
        case .slungBlot:   return 0.8
        case .heavyBall:   return 0.7
        case .frozenInk:   return 0.9
        }
    }

    /// Strop trvání (s). `nil` = platí, dokud je kulička u soupeře.
    public var maximumDuration: Double? {
        switch self {
        case .reversedAim: return 5
        case .frozenInk:   return 3
        default:           return nil
        }
    }
}

/// Zrovna běžící schválnost namířená na jednoho hráče.
public struct ActiveSabotage: Equatable, Codable, Sendable {
    public let card: SabotageCard

    /// Kdo ji poslal.
    public let from: Int

    /// **Skutečný** čas spuštění (`GameState.realTime`), ne herní.
    /// U branky se herní čas zpomaluje, takže by se pětisekundová karta
    /// natáhla na osmnáct — což je přesně to, co hráč vnímá jako nefér.
    public let startedAt: Double

    public init(card: SabotageCard, from: Int, startedAt: Double) {
        self.card = card
        self.from = from
        self.startedAt = startedAt
    }

    /// Doběhla už? Karty se stropem končí časem, ostatní až když kulička
    /// odejde od postiženého hráče (to řeší simulace).
    public func hasExpired(at time: Double) -> Bool {
        guard let limit = card.maximumDuration else { return false }
        return time - startedAt >= limit
    }
}

public enum CardRules {

    /// Kolik inkoustu **navíc** (nad plnou nádrž) nabije karty na 100 %.
    ///
    /// Karty se plní až z přebytku: dokud hráč kreslí, nádrž se nikdy
    /// nenaplní a karty nerostou. Kdo chce schválnosti, musí šetřit čáry —
    /// v tom je celá volba.
    ///
    /// 120 mm při přítoku 3,5 mm/s ≈ **34 s spořivé hry** na plnou nádrž
    /// karet. Víc už by karty byly nedosažitelné a celý systém mrtvý.
    public static var chargeFromOverflow: Double = 120

    /// Jak hluboký je pás s kartami před hráčem (mm).
    public static var bandDepth: Double = 14
}
