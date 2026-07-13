import UIKit
import ArenaCore

/// Zjistí, na jakém iPhonu běžíme.
///
/// Hráč nemusí hledat svůj model v seznamu třiceti telefonů — aplikace si ho
/// přečte sama a jen ho nechá potvrdit. Ruční výběr zůstává jako záloha
/// (třeba když vyjde nový model, o kterém tahle verze neví).
public enum DeviceDetector {

    /// Identifikátor hardwaru, např. "iPhone16,1".
    public static var hardwareIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)

        return withUnsafeBytes(of: &systemInfo.machine) { buffer in
            let bytes = buffer.prefix { $0 != 0 }
            return String(decoding: bytes, as: UTF8.self)
        }
    }

    /// Model telefonu, na kterém běžíme.
    ///
    /// Když ho katalog nezná (nový iPhone), sestaví se náhradní z toho, co iOS
    /// prozradí vždycky: rozlišení a scale. Hra pojede, jen spára mezi displeji
    /// může být o milimetr mimo.
    public static func currentModel() -> PhoneModel {
        let identifier = hardwareIdentifier

        if let known = PhoneCatalog.model(identifier: identifier) {
            return known
        }

        let bounds = UIScreen.main.bounds
        // Katalog je vždy na výšku, tak si portrait vynutíme i tady.
        let portrait = Vec2(min(bounds.width, bounds.height),
                            max(bounds.width, bounds.height))

        return PhoneCatalog.fallback(identifier: identifier,
                                     pointSize: portrait,
                                     scale: Double(UIScreen.main.scale))
    }

    /// Poznal katalog telefon, nebo jsme museli hádat?
    public static var isRecognized: Bool {
        PhoneCatalog.model(identifier: hardwareIdentifier) != nil
    }
}
