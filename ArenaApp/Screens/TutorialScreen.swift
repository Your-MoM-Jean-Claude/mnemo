import SwiftUI
import ArenaCore

/// Nápověda: čtyři stránky, každá s **živou animací** místo odstavce textu.
///
/// Pravidel je mezitím dost (odraz, svod, inkoust, ochranné pásmo, prak,
/// zlatonka) a hra je nikde nevysvětlovala — půlka mechanik proto zůstávala
/// neobjevená. Ukazovat se musí pohybem: co hráč uvidí, to si zapamatuje;
/// co si přečte, přeskočí.
struct TutorialScreen: View {

    /// Ukázalo se to už někdy? Nápověda naskočí sama jen při prvním spuštění.
    @AppStorage("tutorialSeen") private var seen = false

    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private let pages: [TutorialPage] = [
        TutorialPage(
            title: "Braň svou branku",
            body: "Kulička putuje arénou. Když projde tvým totemem, ztrácíš život. "
                + "Před brankou je posvátný kruh — tam kreslit nesmíš.",
            demo: .goal),
        TutorialPage(
            title: "Rovná čára odrazí",
            body: "Táhni prstem rovně a kulička se od čáry odrazí jako od zdi. "
                + "Čára po jednom doteku zmizí — je to rozhodnutí, ne hradba.",
            demo: .bounce),
        TutorialPage(
            title: "Oblouk je rampa",
            body: "Zahnutý tah se stane svodem: kulička se ho chytí, jede po něm, zrychluje "
                + "a z konce vyletí do vzduchu. Ve vzduchu přeletí nakreslené čáry — "
                + "podle stínu poznáš, jak je vysoko. Tak se obchází obrana.",
            demo: .rail),
        TutorialPage(
            title: "Zlatonka a prak",
            body: "Po chvíli výměny přilétne zlatonka — trefit ji kuličkou znamená odměnu. "
                + "V prakovém režimu kuličku přidrž, natáhni a pusť. Jedna rána, "
                + "dokud ti kulička neodejde z displeje.",
            demo: .snitch),
        TutorialPage(
            title: "Hoď soupeři kaňku",
            body: "Dvojklep na soupeřovu polovinu mu šplíchne přes displej inkoust. "
                + "Chvíli přes ni nevidí — ale kuličky se to nedotkne. "
                + "Platí se tvým inkoustem, takže je to volba: bránit, nebo škodit.",
            demo: .blot)
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.11),
                                    Color(red: 0.02, green: 0.02, blue: 0.04)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        TutorialPageView(page: pages[index])
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    if page < pages.count - 1 {
                        withAnimation { page += 1 }
                    } else {
                        seen = true
                        dismiss()
                    }
                } label: {
                    Text(page < pages.count - 1 ? "Dál" : "Jdeme hrát")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.black)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)
            }
        }
    }
}

private struct TutorialPage {
    enum Demo { case goal, bounce, rail, snitch, blot }

    let title: String
    let body: String
    let demo: Demo
}

private struct TutorialPageView: View {
    let page: TutorialPage

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            TutorialDemo(demo: page.demo)
                .frame(height: 230)
                .padding(.horizontal, 30)

            Spacer()

            Text(page.title)
                .font(.system(size: 25, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .padding(.bottom, 10)

            Text(page.body)
                .font(.system(size: 14.5, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 34)

            Spacer()
            Spacer()
        }
    }
}

/// Animovaná ukázka. Kreslí se ručně přes `Canvas` a hýbe ji jedna smyčka
/// 0→1, takže je celá stránka bez videa i bez herního enginu.
private struct TutorialDemo: View {
    let demo: TutorialPage.Demo

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                    .truncatingRemainder(dividingBy: 3) / 3     // 0…1

                let plate = CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6)
                context.fill(Path(roundedRect: plate, cornerRadius: 14),
                             with: .color(.white.opacity(0.045)))
                context.stroke(Path(roundedRect: plate, cornerRadius: 14),
                               with: .color(.white.opacity(0.10)), lineWidth: 1)

                switch demo {
                case .goal:   drawGoalDemo(&context, plate, t)
                case .bounce: drawBounceDemo(&context, plate, t)
                case .rail:   drawRailDemo(&context, plate, t)
                case .snitch: drawSnitchDemo(&context, plate, t)
                case .blot:   drawBlotDemo(&context, plate, t)
                }
            }
        }
    }

    // MARK: - Ukázky

    private func drawGoalDemo(_ context: inout GraphicsContext, _ r: CGRect, _ t: Double) {
        drawTotem(&context, at: CGPoint(x: r.midX, y: r.maxY - 10), width: 60)

        // Posvátný kruh, kde se nesmí kreslit.
        let ring = CGRect(x: r.midX - 46, y: r.maxY - 56, width: 92, height: 92)
        context.stroke(Path(ellipseIn: ring),
                       with: .color(Color(red: 1, green: 0.36, blue: 0.44).opacity(0.35)),
                       style: StrokeStyle(lineWidth: 1, dash: [4, 5]))

        let x = r.midX + sin(t * .pi * 2) * r.width * 0.24
        let y = r.minY + 24 + (r.height - 74) * t
        drawBall(&context, CGPoint(x: x, y: y))
    }

    private func drawBounceDemo(_ context: inout GraphicsContext, _ r: CGRect, _ t: Double) {
        let lineY = r.midY + 26
        var stroke = Path()
        stroke.move(to: CGPoint(x: r.midX - 52, y: lineY))
        stroke.addLine(to: CGPoint(x: r.midX + 52, y: lineY))
        context.stroke(stroke,
                       with: .color(Color(red: 0.55, green: 0.82, blue: 1).opacity(t < 0.5 ? 1 : 0.25)),
                       style: StrokeStyle(lineWidth: 3, lineCap: .round))

        // Do půlky padá, od půlky se odráží zpátky nahoru.
        let phase = t < 0.5 ? t * 2 : (1 - t) * 2
        let y = r.minY + 26 + (lineY - r.minY - 34) * phase
        drawBall(&context, CGPoint(x: r.midX, y: y))
    }

    private func drawRailDemo(_ context: inout GraphicsContext, _ r: CGRect, _ t: Double) {
        var curve = Path()
        let start = CGPoint(x: r.midX - 60, y: r.midY - 30)
        let end = CGPoint(x: r.midX + 60, y: r.midY - 30)
        curve.move(to: start)
        curve.addQuadCurve(to: end, control: CGPoint(x: r.midX, y: r.midY + 70))
        context.stroke(curve,
                       with: .color(Color(red: 1, green: 0.68, blue: 0.34)),
                       style: StrokeStyle(lineWidth: 3, lineCap: .round))

        // Kulička jede po oblouku; za koncem už letí vzduchem a stín se od ní
        // odlepí — přesně to hráč uvidí ve hře.
        if t <= 0.77 {
            let p = pointOnQuad(start: start, control: CGPoint(x: r.midX, y: r.midY + 70),
                                end: end, t: t / 0.77)
            drawShadow(&context, at: p, height: 0)
            drawBall(&context, p)
        } else {
            let flight = (t - 0.77) / 0.23              // 0…1 po vystřelení
            let height = sin(flight * .pi)              // oblouk letu
            let p = CGPoint(x: end.x + 70 * flight, y: end.y - 34 * height)
            drawShadow(&context, at: CGPoint(x: p.x, y: end.y), height: height)
            drawBall(&context, p, scale: 1 + 0.4 * height)
        }
    }

    private func drawSnitchDemo(_ context: inout GraphicsContext, _ r: CGRect, _ t: Double) {
        let sx = r.midX + sin(t * .pi * 2 * 1.7) * r.width * 0.3
        let sy = r.midY + cos(t * .pi * 2 * 1.3) * r.height * 0.22

        let snitch = CGRect(x: sx - 6, y: sy - 6, width: 12, height: 12)
        context.fill(Path(ellipseIn: snitch.insetBy(dx: -5, dy: -5)),
                     with: .color(Color(red: 0.65, green: 1, blue: 0.62).opacity(0.25)))
        context.fill(Path(ellipseIn: snitch),
                     with: .color(Color(red: 0.65, green: 1, blue: 0.62)))

        // Prak: guma a tečkovaná dráha k zlatonce.
        let ball = CGPoint(x: r.midX - 40, y: r.maxY - 44)
        var aim = Path()
        aim.move(to: ball)
        aim.addLine(to: CGPoint(x: sx, y: sy))
        context.stroke(aim, with: .color(.white.opacity(0.35)),
                       style: StrokeStyle(lineWidth: 1.4, dash: [4, 5]))

        var band = Path()
        band.move(to: CGPoint(x: ball.x - 26, y: ball.y + 20))
        band.addLine(to: ball)
        context.stroke(band, with: .color(Color(red: 1, green: 0.68, blue: 0.34)),
                       style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

        drawBall(&context, ball)
    }

    /// Kaňka: dvojklep na soupeřově půlce a přes ni se rozlije inkoust.
    private func drawBlotDemo(_ context: inout GraphicsContext, _ r: CGRect, _ t: Double) {
        // Dělicí čára mezi půlkami.
        var divider = Path()
        divider.move(to: CGPoint(x: r.minX + 14, y: r.midY))
        divider.addLine(to: CGPoint(x: r.maxX - 14, y: r.midY))
        context.stroke(divider, with: .color(.white.opacity(0.12)),
                       style: StrokeStyle(lineWidth: 1, dash: [5, 6]))

        let target = CGPoint(x: r.midX + 20, y: r.midY - 40)

        // Prst dvakrát klepne, pak se rozlije kaňka.
        if t < 0.35 {
            let tap = (t * 3).truncatingRemainder(dividingBy: 1)
            let radius = 10 + 8 * (1 - tap)
            context.stroke(Path(ellipseIn: CGRect(x: target.x - radius, y: target.y - radius,
                                                  width: radius * 2, height: radius * 2)),
                           with: .color(.white.opacity(0.5 * (1 - tap))), lineWidth: 1.5)
        } else {
            let grow = min(1, (t - 0.35) / 0.25)
            let fade = t > 0.8 ? 1 - (t - 0.8) / 0.2 : 1
            let radius = 34 * grow
            context.fill(Path(ellipseIn: CGRect(x: target.x - radius, y: target.y - radius,
                                                width: radius * 2, height: radius * 2)),
                         with: .color(.black.opacity(0.85 * fade)))
            for k in 0..<5 {
                let angle = Double(k) / 5 * 2 * .pi + 0.6
                let d = radius * 1.05
                let s = radius * 0.28
                let p = CGPoint(x: target.x + cos(angle) * d, y: target.y + sin(angle) * d)
                context.fill(Path(ellipseIn: CGRect(x: p.x - s, y: p.y - s,
                                                    width: s * 2, height: s * 2)),
                             with: .color(.black.opacity(0.85 * fade)))
            }
        }

        drawBall(&context, CGPoint(x: r.midX - 30, y: r.midY - 18))
    }

    // MARK: - Stavební kameny

    private func drawBall(_ context: inout GraphicsContext, _ point: CGPoint,
                          scale: Double = 1) {
        let r = 5 * scale
        let core = CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
        context.fill(Path(ellipseIn: core.insetBy(dx: -7, dy: -7)),
                     with: .color(Color(red: 1, green: 0.72, blue: 0.36).opacity(0.22)))
        context.fill(Path(ellipseIn: core), with: .color(.white))
    }

    /// Stín na desce — v pohledu shora je to jediné, co prozradí výšku.
    private func drawShadow(_ context: inout GraphicsContext, at point: CGPoint,
                            height: Double) {
        let r = 5 * (1 + 0.9 * height)
        let rect = CGRect(x: point.x - r + 6 * height, y: point.y - r + 6 * height,
                          width: r * 2, height: r * 2)
        context.fill(Path(ellipseIn: rect),
                     with: .color(.black.opacity(0.45 - 0.25 * height)))
    }

    private func drawTotem(_ context: inout GraphicsContext, at center: CGPoint, width: Double) {
        let color = Color(red: 1, green: 0.36, blue: 0.44)
        for side in [-1.0, 1.0] {
            let x = center.x + width / 2 * side
            let body = CGRect(x: x - 4, y: center.y - 34, width: 8, height: 34)
            context.fill(Path(roundedRect: body, cornerRadius: 3),
                         with: .color(.white.opacity(0.16)))
            context.stroke(Path(roundedRect: body, cornerRadius: 3),
                           with: .color(color.opacity(0.7)), lineWidth: 1)

            var crown = Path()
            let cy = center.y - 40
            crown.move(to: CGPoint(x: x, y: cy - 8))
            crown.addLine(to: CGPoint(x: x + 7, y: cy))
            crown.addLine(to: CGPoint(x: x, y: cy + 8))
            crown.addLine(to: CGPoint(x: x - 7, y: cy))
            crown.closeSubpath()
            context.fill(crown, with: .color(color.opacity(0.85)))
        }
    }

    private func pointOnQuad(start: CGPoint, control: CGPoint,
                             end: CGPoint, t: Double) -> CGPoint {
        let mt = 1 - t
        return CGPoint(
            x: mt * mt * start.x + 2 * mt * t * control.x + t * t * end.x,
            y: mt * mt * start.y + 2 * mt * t * control.y + t * t * end.y)
    }
}
