import SwiftUI
import UIKit
import ArenaCore

/// Živé ladění herního citu přímo v telefonu — bez nového buildu.
///
/// Každý posuvník zapisuje rovnou do `ArenaRules` / `VisualTuning`, které
/// simulace i renderer čtou každý snímek. Většina hodnot se tak projeví
/// okamžitě; jen tvar zdí (`wallJag`) se peče při stavbě arény, takže se aréna
/// po jeho změně přegeneruje (viz `onRebuildArena` v God View).
final class Tuning: ObservableObject {

    @Published var launchSpeed: Double = ArenaRules.launchSpeed {
        didSet { ArenaRules.launchSpeed = launchSpeed }
    }
    @Published var rampHold: Double = ArenaRules.rampHoldSeconds {
        didSet { ArenaRules.rampHoldSeconds = rampHold }
    }
    @Published var rampWindow: Double = ArenaRules.rampWindowSeconds {
        didSet { ArenaRules.rampWindowSeconds = rampWindow }
    }
    @Published var slowMotion: Double = ArenaRules.slowMotionScale {
        didSet { ArenaRules.slowMotionScale = slowMotion }
    }
    @Published var servePause: Double = ArenaRules.serveFreezeSeconds {
        didSet { ArenaRules.serveFreezeSeconds = servePause }
    }
    @Published var noDraw: Double = ArenaRules.noDrawRadius {
        didSet { ArenaRules.noDrawRadius = noDraw }
    }
    @Published var ballRadius: Double = ArenaRules.ballRadius {
        didSet { ArenaRules.ballRadius = ballRadius }
    }
    @Published var glow: Double = VisualTuning.glowScale {
        didSet { VisualTuning.glowScale = glow }
    }

    /// Hloubka zubů zdi (mm). Strukturální — mění tvar arény, ne jen chování.
    @Published var wallJag: Double = 7 {
        didSet { ArenaRules.wallJag = wallLow ... max(wallLow + 0.1, wallJag) }
    }
    private let wallLow: Double = 1.5

    /// Textový výpis všech hodnot — pro tlačítko „Zkopírovat".
    var summary: String {
        String(format:
            "launchSpeed=%.0f rampHoldSeconds=%.0f rampWindowSeconds=%.0f slowMotionScale=%.2f serveFreezeSeconds=%.1f noDrawRadius=%.0f ballRadius=%.1f wallJag=%.0f glowScale=%.2f",
            launchSpeed, rampHold, rampWindow, slowMotion, servePause, noDraw, ballRadius, wallJag, glow)
    }

    func copyToClipboard() {
        UIPasteboard.general.string = summary
    }
}

/// Panel s posuvníky. Otevírá se z God View a nechává hru běžet nad sebou.
struct TuningPanel: View {
    @ObservedObject var tuning: Tuning

    /// Zavolá se, když se má aréna přegenerovat (změna tvaru zdí).
    let onRebuildArena: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    group("Pohyb kuličky") {
                        slider("Základní rychlost", $tuning.launchSpeed, 15...150, "%.0f")
                        slider("Pomalá fáze (s)", $tuning.rampHold, 0...180, "%.0f")
                        slider("Krok náběhu (s)", $tuning.rampWindow, 30...240, "%.0f")
                    }
                    group("Cit hry") {
                        slider("Slow-mo u branky", $tuning.slowMotion, 0.1...1.0, "%.2f")
                        slider("Pauza výhozu (s)", $tuning.servePause, 0...3.0, "%.1f")
                        slider("Zákaz kreslení (mm)", $tuning.noDraw, 0...40, "%.0f")
                        slider("Velikost kuličky", $tuning.ballRadius, 1.5...6.0, "%.1f")
                    }
                    group("Vzhled") {
                        slider("Záře", $tuning.glow, 0...2.5, "%.2f")
                    }
                    group("Zdi (přegeneruje arénu)") {
                        slider("Divokost zdí", $tuning.wallJag, 0...20, "%.0f",
                               onCommit: onRebuildArena)
                    }

                    copyButton
                }
                .padding(20)
            }
            .navigationTitle("Ladění")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                }
            }
        }
    }

    private var copyButton: some View {
        Button {
            tuning.copyToClipboard()
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
        } label: {
            Label(copied ? "Zkopírováno — pošli mi to" : "Zkopírovat hodnoty",
                  systemImage: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(.tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(.top, 6)
    }

    // MARK: - Stavební kameny

    private func group<Content: View>(_ title: String,
                                      @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .tracking(1.5)
                .foregroundStyle(.secondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func slider(_ label: String,
                        _ value: Binding<Double>,
                        _ range: ClosedRange<Double>,
                        _ format: String,
                        onCommit: (() -> Void)? = nil) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(label)
                    .font(.system(size: 14, design: .rounded))
                Spacer()
                Text(String(format: format, value.wrappedValue))
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range) { editing in
                // Tvar zdí se peče při stavbě — přegeneruj až po puštění posuvníku,
                // ne při každém záškubu.
                if !editing { onCommit?() }
            }
        }
    }
}
