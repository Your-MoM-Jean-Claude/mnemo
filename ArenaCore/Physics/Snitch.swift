import Foundation

/// Zlatonka: malý bod, který se po chvíli výměny objeví a nervózně poletuje
/// arénou. Kdo ji trefí kuličkou, dostane odměnu platnou do dalšího gólu.
///
/// **Nemá vlastní rychlost ani se neintegruje.** Poloha se počítá přímo
/// z herního času součtem sinusovek — díky tomu vyjde na hostovi i na všech
/// klientech úplně stejně, i kdyby jim snímky přišly rozházeně. Kdyby se
/// integrovala jako kulička, stačilo by jedno zaškobrtnutí sítě a každý by
/// viděl zlatonku jinde.
public struct Snitch: Equatable, Codable, Sendable {

    /// Je právě ve hře? Po trefě zmizí až do dalšího rozehrání.
    public var isAlive: Bool

    /// Herní čas, kdy se objevila — od něj běží její dráha.
    public var spawnedAt: Double

    /// Určuje tvar dráhy. Ze seedu arény, takže je pro všechny stejná.
    public var seed: UInt64

    public init(isAlive: Bool = false, spawnedAt: Double = 0, seed: UInt64 = 1) {
        self.isAlive = isAlive
        self.spawnedAt = spawnedAt
        self.seed = seed
    }

    /// Kde zlatonka právě je. Tři nesouměřitelné frekvence na každé ose dávají
    /// dráhu, která nikdy nevypadá jako kruh a přitom se nikdy nezacyklí.
    public func position(at time: Double, in bounds: Rect) -> Vec2 {
        let t = time - spawnedAt
        let phase = Double(seed % 1000) / 1000 * 6.283

        // Drž se dál od zdí, ať se nedá trefit „omylem" odrazem od mantinelu.
        let inset = bounds.inset(by: ArenaRules.snitchMargin)
        let rx = inset.width / 2
        let ry = inset.height / 2

        let x = sin(t * 0.62 + phase) * 0.62
              + sin(t * 1.37 + phase * 2.1) * 0.26
              + sin(t * 2.11 + phase * 0.7) * 0.12
        let y = cos(t * 0.48 + phase * 1.3) * 0.60
              + cos(t * 1.19 + phase * 0.4) * 0.28
              + cos(t * 2.37 + phase * 1.9) * 0.12

        return inset.center + Vec2(x * rx, y * ry)
    }
}

/// Co hráč dostane za trefenou zlatonku. Platí **do nejbližšího gólu**.
///
/// Všechny odměny sahají na branky, protože to je jediná věc, kterou je
/// na hřišti okamžitě vidět — hráč nemusí luštit, co vlastně dostal.
public enum SnitchReward: String, Equatable, Codable, Sendable, CaseIterable {

    /// Soupeřům se branky rozjezdí ze strany na stranu.
    case swayingGoals

    /// Soupeřům se branky rozšíří na dvojnásobek.
    case wideOpponents

    /// Vlastní branka se zúží na polovinu.
    case narrowMine

    /// Krátký popis pro hlášku na obrazovce.
    public var headline: String {
        switch self {
        case .swayingGoals:  return "BRANKY SOUPEŘŮM UJÍŽDĚJÍ"
        case .wideOpponents: return "SOUPEŘI MAJÍ DVOJITOU BRANKU"
        case .narrowMine:    return "TVÁ BRANKA JE O POLOVINU MENŠÍ"
        }
    }

    /// Jak odměna změní branky. Vrací efekt pro majitele a pro ostatní.
    public var effects: (mine: GoalEffect, others: GoalEffect) {
        switch self {
        case .swayingGoals:
            return (GoalEffect(), GoalEffect(sway: ArenaRules.goalWidth * 0.9))
        case .wideOpponents:
            return (GoalEffect(), GoalEffect(widthScale: 2))
        case .narrowMine:
            return (GoalEffect(widthScale: 0.5), GoalEffect())
        }
    }
}
