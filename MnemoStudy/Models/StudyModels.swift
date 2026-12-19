import Foundation

// MARK: - Study mode

enum StudyMode: String, CaseIterable, Codable {
    case typing   // user types the answer
    case show     // know / don't know flip
    case quiz     // 4 multiple choice options
}

enum CardOrder: String, CaseIterable, Codable {
    case ascending
    case descending
    case random
}

enum StudyDirection: String, CaseIterable, Codable {
    case frontToBack   // show front, answer back
    case backToFront   // show back, answer front
    case random
}

// MARK: - Session config

struct StudyConfig: Identifiable {
    let id = UUID()
    var mode: StudyMode = .typing
    var direction: StudyDirection = .frontToBack
    var order: CardOrder = .random
    var sectionSize: Int = 10        // 2–20
    var requiredCorrect: Int = 2     // 1–5
    var accentTolerant: Bool = true  // "kvetinac" accepted for "květináč" (typing)
}

// MARK: - Study setup rules (what the setup screen offers and what it starts)

/// Pure rules behind StudySettingsView, kept out of the view so they can be
/// tested: the stored choices are remembered across decks, so they have to be
/// clamped to whatever the current deck allows — without overwriting them.
struct StudySetup: Equatable {
    static let minBatch = 5
    static let maxBatch = 20
    static let requiredRange = 1...5
    static let quizMinCards = 4

    var cardCount: Int
    var storedBatch: Int
    var storedRequired: Int
    var storedMode: StudyMode

    /// 5, or the whole deck when it is smaller.
    var batchFloor: Int { min(Self.minBatch, cardCount) }
    var batchCeiling: Int { max(batchFloor, min(Self.maxBatch, cardCount)) }
    var batch: Int { min(max(storedBatch, batchFloor), batchCeiling) }
    var required: Int { min(max(storedRequired, Self.requiredRange.lowerBound), Self.requiredRange.upperBound) }
    var quizAvailable: Bool { cardCount >= Self.quizMinCards }
    var mode: StudyMode { !quizAvailable && storedMode == .quiz ? .typing : storedMode }
    var isSmallDeck: Bool { cardCount < Self.minBatch }

    func config(direction: StudyDirection, order: CardOrder, accentTolerant: Bool = true) -> StudyConfig {
        StudyConfig(mode: mode, direction: direction, order: order,
                    sectionSize: batch, requiredCorrect: required, accentTolerant: accentTolerant)
    }
}

// MARK: - Active session item

struct SessionItem {
    var card: Card
    var correctCount: Int = 0
    var showAfter: Int = 0           // skip counter after wrong answer
    var isComplete: Bool = false
    var reversed: Bool = false       // for .random direction: per-card fixed direction
    var lastShownStep: Int = -1      // when it was last drawn; -1 = not yet
}

// MARK: - Session result

struct SessionResult {
    var deckID: UUID
    var date: Date = Date()
    var duration: TimeInterval
    var mode: StudyMode
    var totalAnswered: Int
    var totalCorrect: Int
    var wrongCardIDs: Set<UUID>
    var cardAdjustedTimes: [UUID: Double] = [:]   // response time adjusted for word length

    var accuracy: Double {
        guard totalAnswered > 0 else { return 0 }
        return Double(totalCorrect) / Double(totalAnswered)
    }

    // Adjusted times of correctly answered cards — fed into calibration
    var correctAdjustedTimes: [Double] {
        cardAdjustedTimes.compactMap { (id, t) in wrongCardIDs.contains(id) ? nil : t }
    }
}

// MARK: - User tempo profile (behavioral SRS calibration)

struct UserTempoProfile: Codable {
    var samples: [Double] = []       // adjusted response times of correct answers (rolling)
    var sessions: Int = 0            // completed study sessions observed

    static let calibrationSessions = 5
    var isCalibrated: Bool { sessions >= UserTempoProfile.calibrationSessions }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        samples  = try c.decodeIfPresent([Double].self, forKey: .samples) ?? []
        sessions = try c.decodeIfPresent(Int.self, forKey: .sessions) ?? 0
    }

    // Median of observed times — personal baseline
    var median: Double {
        guard !samples.isEmpty else { return 4.0 }
        let s = samples.sorted()
        return s[s.count / 2]
    }
}

// MARK: - Per-card statistics

struct CardStats: Codable {
    var attempts: Int = 0
    var correct: Int = 0
    var consecutiveCorrect: Int = 0   // for temp-deck removal
    var lastAnswered: Date?
    // SRS
    var srsInterval: Int = 1          // days
    var srsDueDate: Date?
    var srsEaseFactor: Double = 2.5
    /// When SRS scheduled this card for the first time — drives the daily
    /// new-card limit.
    var srsIntroduced: Date?

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        attempts           = try c.decodeIfPresent(Int.self, forKey: .attempts) ?? 0
        correct            = try c.decodeIfPresent(Int.self, forKey: .correct) ?? 0
        consecutiveCorrect = try c.decodeIfPresent(Int.self, forKey: .consecutiveCorrect) ?? 0
        lastAnswered       = try c.decodeIfPresent(Date.self, forKey: .lastAnswered)
        srsInterval        = try c.decodeIfPresent(Int.self, forKey: .srsInterval) ?? 1
        srsDueDate         = try c.decodeIfPresent(Date.self, forKey: .srsDueDate)
        srsEaseFactor      = try c.decodeIfPresent(Double.self, forKey: .srsEaseFactor) ?? 2.5
        srsIntroduced      = try c.decodeIfPresent(Date.self, forKey: .srsIntroduced)
    }

    var accuracy: Double {
        guard attempts > 0 else { return 0 }
        return Double(correct) / Double(attempts)
    }

    /// A card counts as due only once SRS has actually scheduled it. Cards that
    /// have never been studied are "new", not "due" — the daily review queue and
    /// the deck badge must agree on that.
    var isScheduled: Bool { srsDueDate != nil }

    var isDue: Bool {
        guard let due = srsDueDate else { return false }
        return due <= Date()
    }
}

// MARK: - Per-session record (for history)

struct SessionRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var duration: TimeInterval
    var totalAnswered: Int
    var totalCorrect: Int
    var mode: StudyMode
    var deckID: UUID

    init(date: Date, duration: TimeInterval, totalAnswered: Int,
         totalCorrect: Int, mode: StudyMode, deckID: UUID) {
        self.date = date
        self.duration = duration
        self.totalAnswered = totalAnswered
        self.totalCorrect = totalCorrect
        self.mode = mode
        self.deckID = deckID
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date          = try c.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        duration      = try c.decodeIfPresent(TimeInterval.self, forKey: .duration) ?? 0
        totalAnswered = try c.decodeIfPresent(Int.self, forKey: .totalAnswered) ?? 0
        totalCorrect  = try c.decodeIfPresent(Int.self, forKey: .totalCorrect) ?? 0
        mode          = try c.decodeIfPresent(StudyMode.self, forKey: .mode) ?? .typing
        deckID        = try c.decodeIfPresent(UUID.self, forKey: .deckID) ?? UUID()
        id            = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
    }

    var accuracy: Double {
        guard totalAnswered > 0 else { return 0 }
        return Double(totalCorrect) / Double(totalAnswered)
    }
}

// MARK: - Per-deck statistics

struct DeckStats: Codable {
    var deckID: UUID
    var sessions: [SessionRecord] = []
    var cardStats: [UUID: CardStats] = [:]

    // Rolled-up totals for sessions that have aged out of `sessions`. The detail
    // history is capped because the whole stats blob has to fit inside the
    // iCloud key-value store's 1 MB budget; without a cap sync dies silently
    // once a heavy user accumulates a few hundred sessions.
    var archivedSessions: Int = 0
    var archivedAnswers: Int = 0
    var archivedCorrect: Int = 0

    static let maxStoredSessions = 200

    init(deckID: UUID) { self.deckID = deckID }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        deckID           = try c.decodeIfPresent(UUID.self, forKey: .deckID) ?? UUID()
        sessions         = try c.decodeIfPresent([Failable<SessionRecord>].self, forKey: .sessions)?.compactMap { $0.value } ?? []
        cardStats        = try c.decodeIfPresent([UUID: Failable<CardStats>].self, forKey: .cardStats)?.compactMapValues { $0.value } ?? [:]
        archivedSessions = try c.decodeIfPresent(Int.self, forKey: .archivedSessions) ?? 0
        archivedAnswers  = try c.decodeIfPresent(Int.self, forKey: .archivedAnswers) ?? 0
        archivedCorrect  = try c.decodeIfPresent(Int.self, forKey: .archivedCorrect) ?? 0
    }

    var totalSessions: Int { sessions.count + archivedSessions }

    var totalAnswers: Int { sessions.reduce(0) { $0 + $1.totalAnswered } + archivedAnswers }
    var totalCorrect: Int { sessions.reduce(0) { $0 + $1.totalCorrect } + archivedCorrect }

    var overallAccuracy: Double {
        guard totalAnswers > 0 else { return 0 }
        return Double(totalCorrect) / Double(totalAnswers)
    }

    mutating func apply(_ result: SessionResult) {
        sessions.append(SessionRecord(
            date: result.date,
            duration: result.duration,
            totalAnswered: result.totalAnswered,
            totalCorrect: result.totalCorrect,
            mode: result.mode,
            deckID: result.deckID
        ))
        trimHistory()
    }

    /// Fold the oldest records into the archived totals so headline statistics
    /// stay correct while the stored payload stays bounded.
    mutating func trimHistory() {
        let overflow = sessions.count - DeckStats.maxStoredSessions
        guard overflow > 0 else { return }
        for r in sessions.prefix(overflow) {
            archivedSessions += 1
            archivedAnswers  += r.totalAnswered
            archivedCorrect  += r.totalCorrect
        }
        sessions.removeFirst(overflow)
    }
}

// MARK: - Review log (long-term memory of every answer)

/// One answer to one card. Kept on this device only (not iCloud: the key-value
/// store has 1 MB for everything), so it can hold years of history.
struct ReviewEvent: Codable, Equatable {
    var date: Date
    var cardID: UUID
    var deckID: UUID
    var front: String
    var correct: Bool
    /// The card was scheduled and its review was due — a real memory test.
    var wasDue: Bool
    /// Interval (days) before / after this answer; nil = not scheduled.
    var intervalBefore: Int?
    var intervalAfter: Int?
    var seconds: Double
}

final class ReviewLog {
    static var shared = ReviewLog(url: ReviewLog.defaultURL)
    static let maxEvents = 100_000

    let url: URL
    init(url: URL) { self.url = url }

    static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Mnemo", isDirectory: true)
                   .appendingPathComponent("reviews.jsonl")
    }

    /// One JSON object per line, appended — a session never rewrites history.
    func append(_ events: [ReviewEvent]) {
        guard !events.isEmpty else { return }
        let enc = JSONEncoder()
        var blob = Data()
        for e in events {
            guard let d = try? enc.encode(e) else { continue }
            blob.append(d); blob.append(0x0A)
        }
        let fm = FileManager.default
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !fm.fileExists(atPath: url.path) {
            try? blob.write(to: url)
            return
        }
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(blob)
            try? h.close()
        }
    }

    /// All events, oldest first. Unreadable lines are skipped.
    func load() -> [ReviewEvent] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let dec = JSONDecoder()
        return data.split(separator: 0x0A).compactMap { try? dec.decode(ReviewEvent.self, from: Data($0)) }
    }

    /// Drops the oldest events beyond `maxEvents`.
    func trimIfNeeded() {
        let all = load()
        guard all.count > ReviewLog.maxEvents else { return }
        try? FileManager.default.removeItem(at: url)
        append(Array(all.suffix(ReviewLog.maxEvents)))
    }

    func clear() { try? FileManager.default.removeItem(at: url) }
}

/// What the review log says about memory.
struct MemoryStats: Equatable {
    struct Bucket: Equatable { var label: String; var reviews: Int; var recalled: Int
        var rate: Double { reviews > 0 ? Double(recalled) / Double(reviews) : 0 } }
    struct Missed: Equatable { var front: String; var count: Int }

    var totalAnswers = 0
    /// Share of due reviews answered correctly — true retention.
    var reviews30 = 0, recalled30 = 0
    var reviewsAll = 0, recalledAll = 0
    var buckets: [Bucket] = []
    var topMissed: [Missed] = []
    /// Answers per day, last 30 days, oldest first.
    var daily: [Int] = []

    var retention30: Double? { reviews30 > 0 ? Double(recalled30) / Double(reviews30) : nil }
    var retentionAll: Double? { reviewsAll > 0 ? Double(recalledAll) / Double(reviewsAll) : nil }

    static let bucketBounds: [(String, ClosedRange<Int>)] =
        [("1–2", 1...2), ("3–7", 3...7), ("8–30", 8...30), ("31+", 31...Int.max)]

    init() {}

    init(events: [ReviewEvent], now: Date = Date()) {
        totalAnswers = events.count
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let from30 = cal.date(byAdding: .day, value: -29, to: today)!
        var perBucket = MemoryStats.bucketBounds.map { Bucket(label: $0.0, reviews: 0, recalled: 0) }
        var missed: [String: Int] = [:]
        var perDay = [Int](repeating: 0, count: 30)
        for e in events {
            if e.date >= from30,
               let d = cal.dateComponents([.day], from: from30, to: cal.startOfDay(for: e.date)).day,
               d >= 0 && d < 30 { perDay[d] += 1 }
            if !e.correct { missed[e.front, default: 0] += 1 }
            guard e.wasDue else { continue }
            reviewsAll += 1; if e.correct { recalledAll += 1 }
            if e.date >= from30 { reviews30 += 1; if e.correct { recalled30 += 1 } }
            if let iv = e.intervalBefore,
               let b = MemoryStats.bucketBounds.firstIndex(where: { $0.1.contains(iv) }) {
                perBucket[b].reviews += 1
                if e.correct { perBucket[b].recalled += 1 }
            }
        }
        buckets = perBucket
        daily = perDay
        topMissed = missed.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .prefix(5).map { Missed(front: $0.key, count: $0.value) }
    }
}
