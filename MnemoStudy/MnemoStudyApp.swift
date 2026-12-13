import SwiftUI

@main
struct MnemoStudyApp: App {
    @StateObject private var library  = LibraryViewModel()
    @StateObject private var settings = SettingsViewModel()

    @State private var showSplash = true

    init() { MnemoAppearance.apply() }

    var body: some Scene {
        WindowGroup {
            Group {
                if !settings.settings.hasSeenOnboarding {
                    OnboardingView {
                        settings.settings.hasSeenOnboarding = true
                    }
                    .environmentObject(settings)
                } else if showSplash {
                    SplashView(lastDeck: library.lastStudiedEntry,
                               lang: settings.language,
                               onDismiss: dismissSplash)
                        .task {
                            // Auto-dismiss backstop. Cancelled automatically if the
                            // view goes away first, unlike the old asyncAfter block.
                            try? await Task.sleep(nanoseconds: 7 * 1_000_000_000)
                            dismissSplash()
                        }
                } else {
                    // No hard paywall — soft free tier + contextual Pro upsell
                    MainTabView()
                        .environmentObject(library)
                        .environmentObject(settings)
                }
            }
            .preferredColorScheme(.dark)
            .tint(.mnemoGreen)
            // No starter content any more: the library starts empty and the
            // empty state walks the user to their first deck.
        }
    }

    private func dismissSplash() {
        guard showSplash else { return }
        withAnimation(.easeOut(duration: 0.4)) { showSplash = false }
    }
}
