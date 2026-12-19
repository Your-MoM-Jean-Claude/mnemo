import SwiftUI
import ArenaCore

@main
struct ArenaApp: App {

    init() {
        // Hra se ovládá krátkými doteky a mezi nimi se jen kouká. Bez tohohle
        // by telefon uprostřed partie zhasl.
        UIApplication.shared.isIdleTimerDisabled = true

        // Kulička (19. 12. 2026): čistá verze bez doplňků z Areny.
        // Karty a zlatonka se vypínají tady, jádro je umí dál (testy Areny).
        CardRules.bandDepth = 0                                   // bez pásu karet
        ArenaRules.snitchAppearsAfter = .greatestFiniteMagnitude  // bez zlatonky
        ArenaRules.wallJag = 0...0                                // rovné zdi
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .statusBarHidden()
        }
    }
}
