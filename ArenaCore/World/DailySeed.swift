import Foundation

/// „Aréna dne": jeden den = jeden seed, stejný pro všechny hráče na světě.
/// Všichni ten den hrají proti úplně stejné zubaté zdi — základ pro
/// porovnávání („dneska jsem doma dal bráchovi 3:0 na stejné aréně jako ty")
/// a pro budoucí žebříček.
public enum DailySeed {

    /// Seed pro konkrétní kalendářní den.
    ///
    /// Datum se promíchá (finalizér ze SplitMix64), aby sousední dny nedávaly
    /// podobné arény — bez toho by se zeď měnila den ode dne jen nepatrně.
    public static func value(year: Int, month: Int, day: Int) -> UInt64 {
        var x = UInt64(max(0, year * 10_000 + month * 100 + day))
        x ^= x >> 33
        x = x &* 0xFF51_AFD7_ED55_8CCD
        x ^= x >> 33
        x = x &* 0xC4CE_B9FE_1A85_EC53
        x ^= x >> 33
        return x | 1   // nikdy 0 — nula je podezřelý seed
    }

    /// Seed pro dnešek podle hráčova kalendáře. Přepíná se o místní půlnoci.
    public static func today(calendar: Calendar = .current, date: Date = Date()) -> UInt64 {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return value(year: parts.year ?? 2026, month: parts.month ?? 1, day: parts.day ?? 1)
    }
}
