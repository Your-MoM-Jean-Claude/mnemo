import SwiftUI
import SpriteKit
import ArenaCore

/// Vývojářský režim: celý stůl na jedné obrazovce, s živým ladicím panelem.
///
/// Do 3. 8. 2026 je k dispozici jediný iPhone, takže tohle je jediný způsob,
/// jak hru vidět běžet. Není to atrapa — běží tu **stejná fyzika a renderer**
/// jako v ostré hře.
///
/// ### Proč posuvníky nerestartují hru
/// Scéna se drží v `SceneBox` a přestaví se jen při změně rozložení, seedu nebo
/// tvaru zdí (klíč `box.key`). Ladicí hodnoty zapisují do `ArenaRules`/`VisualTuning`,
/// které běžící scéna čte každý snímek — proto se projeví okamžitě, bez restartu.
/// `tuning` je proto `@State` (drží instanci), ne `@StateObject` (který by nutil
/// tělo překreslovat při každém záškubu posuvníku).
public struct GodViewScreen: View {

    private let phone: PhoneModel

    @State private var tuning = Tuning()
    @State private var layout: TableLayout
    @State private var seed: UInt64 = 42
    @State private var arenaRev: Int = 0
    @State private var showingPanel = false
    @State private var box = SceneBox()

    public init(layout: TableLayout = .duel,
                phone: PhoneModel = DeviceDetector.currentModel()) {
        self.phone = phone
        _layout = State(initialValue: layout)
    }

    public var body: some View {
        GeometryReader { geometry in
            SpriteView(scene: scene(size: geometry.size), options: [.ignoresSiblingOrder])
                // Přepnutí rozložení / seedu / tvaru zdí = jiné id = nová SpriteView.
                // Ladicí posuvníky id NEmění, takže hru nerestartují.
                .id("\(layout.rawValue)-\(seed)-\(arenaRev)")
                .ignoresSafeArea()
                .overlay(alignment: .top) { header }
                .overlay(alignment: .topTrailing) { gearButton }
                .overlay(alignment: .bottom) { controls }
        }
        .background(.black)
        .sheet(isPresented: $showingPanel) {
            TuningPanel(tuning: tuning, onRebuildArena: { arenaRev += 1 })
                .presentationDetents([.medium, .large])
                .presentationBackground(.ultraThinMaterial)
        }
    }

    // MARK: - Scéna (memoizovaná)

    /// Vrátí scénu pro daný rozměr. Přestaví ji jen když se změní strukturní klíč
    /// (rozložení / seed / tvar zdí / velikost plátna) — jinak vrací tu samou
    /// instanci, takže ladění posuvníky hru nerestartuje.
    private func scene(size: CGSize) -> ArenaScene {
        let key = "\(layout.rawValue)-\(seed)-\(arenaRev)-\(Int(size.width))x\(Int(size.height))"
        if box.key != key || box.scene == nil {
            box.scene = makeScene(size: size)
            box.key = key
        }
        return box.scene!
    }

    private func makeScene(size: CGSize) -> ArenaScene {
        let table = makeTable()
        // Zeď se staví S dírami pro branky — stejně jako v ostré hře, jinak
        // branky vypadají „zastavěné zdivem". Ven kulička stejně nemůže:
        // sandbox (goalsAreSolid) dělá z ústí branek neviditelné odrazové čáry.
        let geometry = ArenaBuilder.build(table: table, seed: seed, sealGoals: false)

        let ball = Ball(position: startingPosition(for: table),
                        velocity: Vec2(0.55, 0.83).normalized * ArenaRules.launchSpeed)

        let scene = ArenaScene(size: size)
        scene.configure(table: table,
                        geometry: geometry,
                        // Hodně životů: God View je ladicí pohled, má běžet
                        // pořád dokola, ne skončit po třech gólech.
                        state: GameState(ball: ball,
                                         playerCount: table.playerCount,
                                         livesEach: 99),
                        viewport: .god(table: table, screenSize: size, padding: 30),
                        localPlayer: 0,
                        isAuthoritative: true,
                        // Branky platí i tady. Dřív byl God View „sandbox" se
                        // zapečetěnými brankami — jenže právě v něm se hra
                        // testuje, takže se prostě nedal dát gól.
                        sandbox: false)
        return scene
    }

    private func makeTable() -> ArenaCore.Table {
        let count = layout.playerRange.lowerBound
        return TableBuilder.build(layout: layout,
                                  phones: Array(repeating: phone, count: count))
    }

    private func startingPosition(for table: ArenaCore.Table) -> Vec2 {
        guard let island = table.island else { return table.bounds.center }
        return table.bounds.center + Vec2(island.width * 0.9, 0)
    }

    // MARK: - Překryvy

    private var header: some View {
        let table = makeTable()
        return VStack(spacing: 3) {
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

    private var gearButton: some View {
        Button {
            showingPanel = true
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .padding(11)
                .background(.black.opacity(0.35), in: Circle())
        }
        .padding(.trailing, 16)
        .padding(.top, 8)
    }

    private var controls: some View {
        VStack(spacing: 12) {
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

            HStack(spacing: 8) {
                Button {
                    seed = UInt64.random(in: 1...999_999)
                } label: {
                    Label("Nová aréna", systemImage: "dice")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(.white.opacity(0.10), in: Capsule())
                }

                Button {
                    seed = DailySeed.today()
                } label: {
                    Label("Aréna dne", systemImage: "calendar")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(seed == DailySeed.today() ? .orange.opacity(0.25)
                                                             : .white.opacity(0.10),
                                    in: Capsule())
                }
            }
            .foregroundStyle(.white)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 14)
    }
}

/// Drží živou instanci scény přes překreslení SwiftUI. Reference typ ve `@State`,
/// takže se scéna nepřetváří při každém vyhodnocení těla.
final class SceneBox {
    var scene: ArenaScene?
    var key: String = ""
}
