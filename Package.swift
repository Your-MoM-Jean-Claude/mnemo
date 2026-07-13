// swift-tools-version: 5.9
import PackageDescription

// ArenaCore je schválně čistý Swift — žádné UIKit, SpriteKit ani CoreGraphics.
// Díky tomu se zkompiluje a otestuje i na Windows, takže se fyzika dá ladit
// lokálně za sekundy místo přes patnáctiminutový cloud build.
let package = Package(
    name: "Arena",
    products: [
        .library(name: "ArenaCore", targets: ["ArenaCore"]),
    ],
    targets: [
        .target(name: "ArenaCore", path: "ArenaCore"),
        .testTarget(name: "ArenaCoreTests", dependencies: ["ArenaCore"], path: "Tests"),
    ]
)
