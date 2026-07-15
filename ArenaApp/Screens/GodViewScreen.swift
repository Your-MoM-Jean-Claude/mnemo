import SwiftUI
import SpriteKit
import ArenaCore

/// Vývojářský režim: celý stůl na jedné obrazovce.
///
/// Do 3. 8. 2026 je k dispozici jediný iPhone, takže tohle je jediný způsob,
/// jak hru vůbec vidět běžet. Zároveň to není atrapa — běží tu **stejná fyzika
/// a stejný renderer** jako v ostré hře, jen jinak zvětšené. Co se tady odladí,
/// platí i na čtyřech telefonech.
public struct GodViewScreen: View {

    private let layout: TableLayout
    private let phone: PhoneModel

    @State private var seed: UInt64 = 42

    public init(layout: TableLayout = .pinwheel,
                phone: PhoneModel = DeviceDetector.currentModel()) {
        self.layout = layout
        self.phone = phone
    }

    public var body: some View {
        GeometryReader { geometry in
            let table = makeTable()

            SpriteView(scene: makeScene(table: table, size: geometry.size))
                .ignoresSafeArea()
                .overlay(alignment: .top) { header(table: table) }
                .overlay(alignment: .bottom) { controls }
        }
        .background(.black)
    }

    private func header(table: ArenaCore.Table) -> some View {
        VStack(spacing: 2) {
            Text(layout.displayName.uppercased())
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(2)

            Text(verbatim: "\(table.playerCount) hráči · stůl \(Int(table.bounds.width)) × \(Int(table.bounds.height)) mm")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)

            if !layout.isPerfectlyFair {
                Text("není dokonale férové")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.orange)
            }
        }
        .padding(.top, 8)
        .foregroundStyle(.white)
    }

    private var controls: some View {
        Button {
            // Nový seed = nová zeď. Takhle se dá rychle proklikat, jestli
            // generátor nevyrábí zákeřné tvary (slepé kapsy, zuby přes celé pole).
            seed = UInt64.random(in: 1...999_999)
        } label: {
            Label("Nová aréna", systemImage: "dice")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(.white.opacity(0.12), in: Capsule())
        }
        .foregroundStyle(.white)
        .padding(.bottom, 16)
    }

    // ArenaCore.Table se jmenuje stejně jako SwiftUI.Table — a tenhle soubor
    // importuje obojí. Bez upřesnění by překladač nevěděl, který myslíme.
    private func makeTable() -> ArenaCore.Table {
        let count = layout.playerRange.lowerBound
        return TableBuilder.build(layout: layout,
                                  phones: Array(repeating: phone, count: count))
    }

    private func makeScene(table: ArenaCore.Table, size: CGSize) -> ArenaScene {
        let geometry = ArenaBuilder.build(table: table, seed: seed)

        let ball = Ball(position: startingPosition(for: table),
                        velocity: Vec2(0.7, 0.7).normalized * ArenaRules.launchSpeed)

        let scene = ArenaScene(size: size)
        scene.configure(table: table,
                        geometry: geometry,
                        state: GameState(ball: ball, playerCount: table.playerCount),
                        viewport: .god(table: table, screenSize: size, padding: 28),
                        localPlayer: 0,
                        isAuthoritative: true)
        return scene
    }

    /// Kulička nesmí začít uvnitř ostrova — u větrníku je přesně uprostřed stolu.
    private func startingPosition(for table: ArenaCore.Table) -> Vec2 {
        guard let island = table.island else { return table.bounds.center }
        return table.bounds.center + Vec2(island.width, 0)
    }
}
