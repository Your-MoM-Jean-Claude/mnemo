import Foundation

enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case cs, en, de, es, pl
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: "English"
        case .cs: "Čeština"
        case .es: "Español"
        case .de: "Deutsch"
        case .pl: "Polski"
        }
    }

    /// The phone's language if the app speaks it, otherwise English.
    static var systemDefault: AppLanguage {
        for id in Locale.preferredLanguages {
            if let l = AppLanguage(rawValue: String(id.prefix(2))) { return l }
        }
        return .en
    }
}

struct NotificationTime: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var hour: Int
    var minute: Int

    init(id: UUID = UUID(), hour: Int, minute: Int) {
        self.id = id
        self.hour = hour
        self.minute = minute
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hour   = try c.decodeIfPresent(Int.self, forKey: .hour) ?? 8
        minute = try c.decodeIfPresent(Int.self, forKey: .minute) ?? 0
        id     = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
    }

    var displayString: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

/// The Pro gate, as a plain value so it can be tested without StoreKit.
///
/// Model: the first `trialSessions` study sessions run with full access. After
/// that the free tier keeps studying, audio and basic stats, plus
/// `freeCustomDecks` decks of the user's own. Pro (one-time purchase) unlocks
/// everything. Nothing is ever locked away from a user who already has it —
/// decks over the limit stay studyable, only *adding* more is gated.
struct AccessPolicy: Equatable {
    static let trialSessions   = 5
    static let freeCustomDecks = 1

    var allAccess: Bool
    var isProUnlocked: Bool
    var sessionsUsed: Int

    var inTrial: Bool { sessionsUsed < AccessPolicy.trialSessions }
    var trialSessionsRemaining: Int { max(0, AccessPolicy.trialSessions - sessionsUsed) }

    /// Full access = purchased, still within the trial, or the global override.
    var hasPro: Bool { allAccess || isProUnlocked || inTrial }
    /// What Settings shows as "Pro active" — the trial does not count.
    var showsProActive: Bool { allAccess || isProUnlocked }

    func srsActive(enabled: Bool) -> Bool { enabled && hasPro }
    func canAddDeck(customDeckCount: Int) -> Bool {
        hasPro || customDeckCount < AccessPolicy.freeCustomDecks
    }
}

struct AppSettings: Codable {
    var language: AppLanguage = AppLanguage.systemDefault
    var dailyGoalMinutes: Int = 15
    var notifications: [NotificationTime] = []
    var srsEnabled: Bool = false
    /// SRS: how many never-seen cards one deck introduces per day.
    var newCardsPerDay: Int = 15
    static let newCardsRange = 5...50
    /// Typing: accept an answer whose only fault is accents ("kvetinac").
    var accentTolerant: Bool = true
    /// Retained only so blobs written by builds ≤44 keep round-tripping. The
    /// access model is session-based (see SettingsViewModel.inTrial) and no
    /// longer reads this.
    var trialStartDate: Date = Date()
    var hasSeenOnboarding: Bool = false
    var tempoProfile: UserTempoProfile = UserTempoProfile()

    init() {}

    // Tolerant decoding — see Persistence.swift. `hasSeenOnboarding` (build 15)
    // and `tempoProfile` (build 37) each made every previously saved settings
    // blob undecodable, which silently reset the user's language, reminders and
    // daily goal on upgrade.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        language          = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .en
        dailyGoalMinutes  = try c.decodeIfPresent(Int.self, forKey: .dailyGoalMinutes) ?? 15
        notifications     = try c.decodeIfPresent([Failable<NotificationTime>].self, forKey: .notifications)?
                                .compactMap { $0.value } ?? []
        srsEnabled        = try c.decodeIfPresent(Bool.self, forKey: .srsEnabled) ?? false
        newCardsPerDay    = try c.decodeIfPresent(Int.self, forKey: .newCardsPerDay) ?? 15
        accentTolerant    = try c.decodeIfPresent(Bool.self, forKey: .accentTolerant) ?? true
        trialStartDate    = try c.decodeIfPresent(Date.self, forKey: .trialStartDate) ?? Date()
        hasSeenOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? false
        tempoProfile      = try c.decodeIfPresent(UserTempoProfile.self, forKey: .tempoProfile) ?? UserTempoProfile()
    }
}
