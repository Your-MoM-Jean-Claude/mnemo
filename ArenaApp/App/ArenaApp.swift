import SwiftUI

@main
struct ArenaApp: App {

    init() {
        // Hra se ovládá krátkými doteky a mezi nimi se jen kouká. Bez tohohle
        // by telefon uprostřed partie zhasl.
        UIApplication.shared.isIdleTimerDisabled = true
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .statusBarHidden()
        }
    }
}
