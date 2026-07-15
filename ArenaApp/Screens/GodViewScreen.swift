import SwiftUI
import SpriteKit
import ArenaCore

/// Vývojářský režim: celý stůl na jedné obrazovce.
///
/// Do 3. 8. 2026 je k dispozici jediný iPhone, takže tohle je jediný způsob,
/// jak hru vidět běžet. Není to atrapa — běží tu **stejná fyzika a renderer**
/// jako v ostré hře, jen jinak zvětšené. Co se tady odladí, platí i na čtyřech telefonech.
///
/// Přepínačem dole se dá projít všechna rozložení (souboj i oba čtyřhráčové),
/// takže se dají otestovat bez druhého zařízení.
public struct GodViewScreen: View {

    private let phone: PhoneModel

    @State private var layout: TableLayout
    @State private var seed: UInt64 = 42

    public init(layout: TableLayout = .duel,
                phone: PhoneModel = DeviceDetector.currentModel()) {
        self.phone = phone
        _layout = State(initialValue: layout)
    }

    public var body: some View {
        GeometryReader { geometry in
            let table = makeTable()

            SpriteView(scene: makeScene(table: table, size: geometry.size),
                       options: [.ignoresSiblingOrder])
                .id("\(layout.rawValue)-\(seed)")   // nové rozložení/seed = nová scéna
                .ignoresSafeArea()
                .overlay(alignment: .top) { header(table: table) }
                .overlay(alignment: .bottom) { controls }
        }
        .background(.black)
    }

    private func header(table: ArenaCore.Table) -> some View {
        VStack(spacing: 3) {
            Text(layout.displayName.uppercased())
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(2.5)

            Text(verbatim: "\(table.playerCount) hráči · \(Int(table.bounds.width)) × \(Int(table.bounds.height)) mm")
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))

            if !layout.isPerfectlyFair {
                Text("není dokonale férové")
                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.orange.opacity(0.9))
            }
        }
        .padding(.top, 10)
        .foregroundStyle(.white)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            // Přepínač rozložení
            HStack(spacing: 8) {
                ForEach(TableLayout.allCases, id: \.self) { option in
                    Button {
                        layout = option
                    } label: {
                        VStack(spacing: 1) {
                            Text(option.displayName)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                            Text("\(option.playerRange.lowerBound)")
                                .font(.system(size: 9, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(layout == option ? .white.opacity(0.16) : .white.opacity(0.05),
                                    in: RoundedRectangle(cornerRadius: 12))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(layout == option ? .white.opacity(0.35) : .clear,
                                              lineWidth: 1)
                        }
                    }
                    .foregroundStyle(.white)
                }
            }

            Button {
                // Nový seed = nová zeď. Rychlá kontrola, že generátor nedělá
                // zákeřné tvary (slepé kapsy, zuby přes celé pole).
                seed = UInt64.random(in: 1...999_999)
            } label: {
                Label("Nová aréna", systemImage: "dice")
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(.white.opacity(0.10), in: Capsule())
            }
            .foregroundStyle(.white)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }

    private func makeTable() -> ArenaCore.Table {
        let count = layout.playerRange.lowerBound
        return TableBuilder.build(layout: layout,
                                  phones: Array(repeating: phone, count: count))
    }

    private func makeScene(table: ArenaCore.Table, size: CGSize) -> ArenaScene {
        let geometry = ArenaBuilder.build(table: table, seed: seed)

        let ball = Ball(position: startingPosition(for: table),
                        velocity: Vec2(0.55, 0.83).normalized * ArenaRules.launchSpeed)

        let scene = ArenaScene(size: size)
        scene.configure(table: table,
                        geometry: geometry,
                        state: GameState(ball: ball, playerCount: table.playerCount),
                        viewport: .god(table: table, screenSize: size, padding: 30),
                        localPlayer: 0,
                        isAuthoritative: true)
        return scene
    }

    /// Kulička nesmí začít uvnitř ostrova — u větrníku je přesně uprostřed stolu.
    private func startingPosition(for table: ArenaCore.Table) -> Vec2 {
        guard let island = table.island else { return table.bounds.center }
        return table.bounds.center + Vec2(island.width * 0.9, 0)
    }
}
