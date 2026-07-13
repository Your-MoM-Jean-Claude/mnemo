import Foundation

/// Deterministický generátor náhodných čísel (SplitMix64).
///
/// Systémový `random()` použít **nesmíme**: tvar zdí musí vyjít na všech
/// telefonech úplně stejně. Host vylosuje seed, pošle ho ostatním a každý si
/// z něj postaví identickou arénu. Žádné posílání geometrie po síti.
public struct DeterministicRandom {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Rovnoměrné číslo z intervalu [0, 1).
    public mutating func unit() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// Rovnoměrné číslo z intervalu [low, high).
    public mutating func double(in range: ClosedRange<Double>) -> Double {
        range.lowerBound + unit() * (range.upperBound - range.lowerBound)
    }

    public mutating func int(in range: ClosedRange<Int>) -> Int {
        let span = range.upperBound - range.lowerBound + 1
        return range.lowerBound + Int(next() % UInt64(span))
    }

    public mutating func bool() -> Bool {
        next() & 1 == 0
    }
}
