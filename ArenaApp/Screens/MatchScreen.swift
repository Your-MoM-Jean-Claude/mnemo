import SwiftUI
import SpriteKit
import ArenaCore

/// Hratelný zápas pro dva — zatím na **jednom sdíleném telefonu** (síť mezi
/// dvěma přístroji přijde, až budou k dispozici dva). Telefon leží mezi hráči,
/// každý brání svou hranu a kreslí na své polovině. Kdo dostane tři góly, prohrál.
///
/// Běží tu stejná scéna jako v God View, jen se scoringem (`sandbox: false`)
/// a s rozdělením kreslení podle poloviny pole (`sharedScreen: true`).
struct MatchScreen: View {

    let phone: PhoneModel

    /// Čím se hraje: kreslení čar, odpalování prstem, prak, nebo vše dohromady.
    var controlMode: ArenaScene.ControlMode = .draw

    /// Kolik gólů hráč vydrží, než prohraje. Volí se v menu.
    var livesEach: Int = 3

    @State private var box = MatchSceneBox()
    @State private var lives: [Int] = []
    @State private var winner: Int? = nil
    @State private var matchRev = 0

    /// Aréna dne: celý den stejný seed pro všechny hráče na světě —
    /// dá se porovnávat, kdo si s dnešní zdí poradil líp.
    @State private var dailyArena = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                SpriteView(scene: scene(size: geometry.size), options: [.ignoresSiblingOrder])
                    .id(matchRev)
                    .ignoresSafeArea()

                VStack {
                    livesRow(player: 1)             // horní hráč
                        .rotationEffect(.degrees(180))
                        .padding(.top, 14)
                    Spacer()
                    livesRow(player: 0)             // dolní hráč
                        .padding(.bottom, 14)
                }

                // Aréna dne — ikona na pravé hraně, v neutrálním pásmu mezi hráči.
                Button {
                    dailyArena.toggle()
                    restart()
                } label: {
                    Image(systemName: dailyArena ? "calendar.circle.fill" : "calendar.circle")
                        .font(.system(size: 22))
                        .foregroundStyle(dailyArena ? .orange : .white.opacity(0.35))
                        .padding(10)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 4)

                if let winner {
                    gameOver(winner: winner)
                }
            }
        }
        .background(.black)
    }

    // MARK: - Skóre

    private func livesRow(player: Int) -> some View {
        let remaining = lives.indices.contains(player) ? lives[player] : livesEach
        return HStack(spacing: 6) {
            ForEach(0..<livesEach, id: \.self) { i in
                Circle()
                    .fill(i < remaining
                          ? Color(red: 1, green: 0.85, blue: 0.55)
                          : .white.opacity(0.12))
                    .frame(width: 7, height: 7)
            }
        }
    }

    private func gameOver(winner: Int) -> some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            // Telefon leží mezi hráči — výsledek se píše oběma směry,
            // ať ho nikdo nečte vzhůru nohama.
            VStack {
                winnerLabel(winner)
                    .rotationEffect(.degrees(180))
                    .padding(.top, 60)
                Spacer()
                winnerLabel(winner)
                    .padding(.bottom, 8)

                Button {
                    restart()
                } label: {
                    Label("Znovu", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .padding(.horizontal, 22)
                        .padding(.vertical, 13)
                        .background(.white, in: Capsule())
                        .foregroundStyle(.black)
                }
                .padding(.bottom, 60)
            }
        }
    }

    private func winnerLabel(_ winner: Int) -> some View {
        Text("Hráč \(winner + 1) vyhrál")
            .font(.system(size: 24, weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
    }

    // MARK: - Scéna

    private func restart() {
        lives = [livesEach, livesEach]
        winner = nil
        matchRev += 1
    }

    private func scene(size: CGSize) -> ArenaScene {
        let key = "\(matchRev)-\(dailyArena)-\(controlMode)-\(Int(size.width))x\(Int(size.height))"
        if box.key != key || box.scene == nil {
            box.scene = makeScene(size: size)
            box.key = key
        }
        return box.scene!
    }

    private func makeScene(size: CGSize) -> ArenaScene {
        let phones = [phone, phone]
        let table = TableBuilder.build(layout: .duel, phones: phones)
        let seed = dailyArena ? DailySeed.today() : UInt64.random(in: 1...999_999)
        let geometry = ArenaBuilder.build(table: table, seed: seed)

        // První rozehrání losem — pevný směr by pokaždé zvýhodnil stejného hráče.
        let dx: Double = Bool.random() ? 0.35 : -0.35
        let dy: Double = Bool.random() ? 0.94 : -0.94
        let ball = Ball(position: table.bounds.center,
                        velocity: Vec2(dx, dy).normalized * ArenaRules.launchSpeed)

        var state = GameState(ball: ball,
                              playerCount: 2,
                              livesEach: livesEach)
        // I první míč začíná výhozem — hráči stihnou položit prsty na sklo.
        state.serveUntil = ArenaRules.serveFreezeSeconds

        let scene = ArenaScene(size: size)
        scene.configure(table: table,
                        geometry: geometry,
                        state: state,
                        viewport: .god(table: table, screenSize: size, padding: 26),
                        localPlayer: 0,
                        isAuthoritative: true,
                        sandbox: false,
                        sharedScreen: true,
                        controlMode: controlMode)

        scene.onLivesChanged = { newLives in
            lives = newLives
            if let dead = newLives.firstIndex(of: 0) {
                winner = (dead == 0) ? 1 : 0
                box.scene?.isPaused = true
            }
        }
        return scene
    }
}

/// Drží živou instanci scény přes překreslení SwiftUI (viz `SceneBox` v God View).
final class MatchSceneBox {
    var scene: ArenaScene?
    var key: String = ""
}
