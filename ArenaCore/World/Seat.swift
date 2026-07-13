import Foundation

/// Místo jednoho hráče u stolu: kam si má položit telefon, jak ho natočit,
/// a kudy vede převod mezi světem (mm) a jeho displejem (body).
///
/// ### Zásadní princip
/// Svět je **ukotvený ke stolu**, ne k obrazovce. Každý telefon vykresluje
/// přesně ten výřez světa, který fyzicky zabírá. Hráč na severu proto vidí
/// scénu otočenou o 180° oproti hráči na jihu — a je to tak správně, protože
/// se dívají na stejný stůl z opačných stran. Otáčí se jen text v UI
/// (viz `uiRotation`), aby ho každý četl zpříma.
public struct Seat: Equatable, Codable, Sendable {

    /// Pořadové číslo hráče (0-based). V UI se ukazuje jako `index + 1`.
    public let index: Int

    /// Model telefonu, který na tomhle místě leží.
    public let phone: PhoneModel

    /// Střed **těla** telefonu ve světových souřadnicích (mm).
    public let center: Vec2

    /// O kolik má hráč tělo telefonu natočit (radiány, proti směru hodinových
    /// ručiček). 0 = telefon nastojato (portrait), horní hrana míří na sever.
    public let bodyRotation: Double

    /// Kde kolem stolu hráč sedí — jednotkový vektor od středu stolu ven.
    /// Určuje, kterou hranou vede jeho branka a jak otočit text v UI.
    public let seatDirection: Vec2

    public init(
        index: Int,
        phone: PhoneModel,
        center: Vec2,
        bodyRotation: Double,
        seatDirection: Vec2
    ) {
        self.index = index
        self.phone = phone
        self.center = center
        self.bodyRotation = bodyRotation
        self.seatDirection = seatDirection.normalized
    }

    // MARK: - Geometrie

    /// Fyzický obrys **těla** telefonu ve světě, jako by nebylo natočené.
    /// Pro natočený telefon použij `bodyCorners`.
    public var bodySizeInWorld: Vec2 {
        rotate(phone.bodySize, by: bodyRotation).absolute
    }

    /// Fyzická velikost **aktivní plochy** ve světě, po natočení.
    public var screenSizeInWorld: Vec2 {
        rotate(phone.screenSize, by: bodyRotation).absolute
    }

    /// Obdélník aktivní plochy ve světě (zarovnaný s osami).
    ///
    /// Platí jen pro natočení o násobky 90°, což je jediné, co layouty používají —
    /// telefony se na stole skládají do pravých úhlů.
    public var screenRect: Rect {
        Rect(centeredAt: center, size: screenSizeInWorld)
    }

    /// Obdélník celého těla ve světě (aktivní plocha + rámeček).
    public var bodyRect: Rect {
        Rect(centeredAt: center, size: bodySizeInWorld)
    }

    /// O kolik otočit text a tlačítka, aby je hráč četl zpříma.
    ///
    /// Hráč se dívá ze svého místa směrem do středu stolu, takže "nahoru"
    /// je pro něj `-seatDirection` ve světě. Tuhle rotaci ještě převedeme
    /// do souřadnic jeho displeje odečtením natočení těla.
    public var uiRotation: Double {
        let up = -seatDirection
        let worldAngle = atan2(up.y, up.x) - .pi / 2
        return worldAngle - bodyRotation
    }

    // MARK: - Převod svět ↔ displej

    /// Svět (mm) → displej (body). Výsledek je v souřadnicích SpriteKit scény:
    /// počátek vlevo dole, osa Y nahoru.
    public func worldToScreen(_ p: Vec2) -> Vec2 {
        let local = rotate(p - center, by: -bodyRotation)   // mm, vůči středu displeje
        let points = local / phone.millimetersPerPoint      // body, vůči středu
        return points + phone.pointSize / 2                 // body, od levého dolního rohu
    }

    /// Displej (body) → svět (mm). Potřeba pro čáry, které hráč nakreslí prstem.
    public func screenToWorld(_ p: Vec2) -> Vec2 {
        let centered = p - phone.pointSize / 2
        let mm = centered * phone.millimetersPerPoint
        return rotate(mm, by: bodyRotation) + center
    }

    /// Kolik milimetrů světa připadá na jeden bod displeje.
    /// Na každém modelu jiné číslo — proto kulička vyjde na sousedním telefonu
    /// stejně velká, i když má jinou hustotu pixelů.
    public var millimetersPerPoint: Double { phone.millimetersPerPoint }
}

// MARK: - Pomocné

private func rotate(_ v: Vec2, by radians: Double) -> Vec2 {
    v.rotated(by: radians)
}

private extension Vec2 {
    /// Absolutní hodnoty složek — po rotaci o násobek 90° z toho vyjde
    /// velikost obdélníku zarovnaného s osami.
    var absolute: Vec2 { Vec2(abs(x), abs(y)) }
}
