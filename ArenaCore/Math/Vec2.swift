import Foundation

/// Bod / vektor ve světových souřadnicích. Jednotka = **milimetr**.
///
/// Záměrně nepoužíváme CGPoint: jádro hry nesmí záviset na CoreGraphics,
/// aby šlo zkompilovat a otestovat i mimo Apple platformy (Swift for Windows).
public struct Vec2: Equatable, Hashable, Codable, Sendable {
    public var x: Double
    public var y: Double

    public init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    public static let zero = Vec2(0, 0)

    public static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x + b.x, a.y + b.y) }
    public static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(a.x - b.x, a.y - b.y) }
    public static func * (v: Vec2, s: Double) -> Vec2 { Vec2(v.x * s, v.y * s) }
    public static func * (s: Double, v: Vec2) -> Vec2 { v * s }
    public static func / (v: Vec2, s: Double) -> Vec2 { Vec2(v.x / s, v.y / s) }
    public static prefix func - (v: Vec2) -> Vec2 { Vec2(-v.x, -v.y) }

    public static func += (a: inout Vec2, b: Vec2) { a = a + b }
    public static func -= (a: inout Vec2, b: Vec2) { a = a - b }
    public static func *= (v: inout Vec2, s: Double) { v = v * s }

    public var length: Double { (x * x + y * y).squareRoot() }
    public var lengthSquared: Double { x * x + y * y }

    public var normalized: Vec2 {
        let len = length
        guard len > 1e-12 else { return .zero }
        return self / len
    }

    /// Kolmice otočená o +90°.
    public var perpendicular: Vec2 { Vec2(-y, x) }

    public func dot(_ other: Vec2) -> Double { x * other.x + y * other.y }

    /// 2D "kříž" — z-složka vektorového součinu. Kladné = `other` je vlevo.
    public func cross(_ other: Vec2) -> Double { x * other.y - y * other.x }

    public func distance(to other: Vec2) -> Double { (self - other).length }

    /// Rotace kolem počátku, proti směru hodinových ručiček, v radiánech.
    public func rotated(by radians: Double) -> Vec2 {
        let c = cos(radians), s = sin(radians)
        return Vec2(x * c - y * s, x * s + y * c)
    }

    /// Odraz vektoru od plochy s danou (jednotkovou) normálou.
    public func reflected(normal n: Vec2) -> Vec2 {
        self - 2 * dot(n) * n
    }
}

/// Úsečka ve světě — základní stavební kámen zdí i hráčem nakreslených čar.
public struct Segment: Equatable, Codable, Sendable {
    public var a: Vec2
    public var b: Vec2

    public init(_ a: Vec2, _ b: Vec2) {
        self.a = a
        self.b = b
    }

    public var delta: Vec2 { b - a }
    public var length: Double { delta.length }
    public var direction: Vec2 { delta.normalized }

    /// Normála úsečky (jednotková, otočená doleva od směru a→b).
    public var normal: Vec2 { direction.perpendicular }

    /// Nejbližší bod úsečky k zadanému bodu.
    public func closestPoint(to p: Vec2) -> Vec2 {
        let d = delta
        let lenSq = d.lengthSquared
        guard lenSq > 1e-12 else { return a }
        let t = min(max((p - a).dot(d) / lenSq, 0), 1)
        return a + d * t
    }

    public func distance(to p: Vec2) -> Double {
        closestPoint(to: p).distance(to: p)
    }
}

/// Obdélník zarovnaný s osami. Jednotka = milimetr.
public struct Rect: Equatable, Codable, Sendable {
    public var origin: Vec2   // levý dolní roh
    public var size: Vec2     // šířka, výška

    public init(origin: Vec2, size: Vec2) {
        self.origin = origin
        self.size = size
    }

    public init(centeredAt center: Vec2, size: Vec2) {
        self.origin = center - size / 2
        self.size = size
    }

    public var center: Vec2 { origin + size / 2 }
    public var minX: Double { origin.x }
    public var minY: Double { origin.y }
    public var maxX: Double { origin.x + size.x }
    public var maxY: Double { origin.y + size.y }
    public var width: Double { size.x }
    public var height: Double { size.y }

    public func contains(_ p: Vec2) -> Bool {
        p.x >= minX && p.x <= maxX && p.y >= minY && p.y <= maxY
    }

    /// Sjednocení dvou obdélníků — použito pro spočítání rozměru celého stolu.
    public func union(_ other: Rect) -> Rect {
        let lo = Vec2(min(minX, other.minX), min(minY, other.minY))
        let hi = Vec2(max(maxX, other.maxX), max(maxY, other.maxY))
        return Rect(origin: lo, size: hi - lo)
    }

    public func inset(by d: Double) -> Rect {
        Rect(origin: origin + Vec2(d, d), size: size - Vec2(2 * d, 2 * d))
    }
}
