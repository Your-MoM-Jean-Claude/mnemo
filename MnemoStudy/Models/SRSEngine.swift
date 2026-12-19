import Foundation

// Behavioral SM-2: rating derived from response time, not user self-assessment
enum SRSRating: Int, Codable {
    case again = 0   // wrong
    case hard  = 2   // correct but slow (> 6s adjusted)
    case good  = 4   // correct, normal speed (3–6s adjusted)
    case easy  = 5   // correct, fast (< 3s adjusted)

    // Word-length adjusted elapsed time: +0.4s allowance per char above 5
    static func adjustedTime(elapsed: TimeInterval, wordLen: Int) -> Double {
        let bonus = max(0.0, Double(wordLen - 5)) * 0.4
        return max(0, elapsed - bonus)
    }

    // Rating from adjusted time. Before calibration uses universal thresholds;
    // after calibration uses thresholds relative to the user's personal median.
    // A correct answer is never rated `.again`: slowness is not forgetting, and
    // a phone call in the middle of a card used to reset it to one day.
    static func from(correct: Bool, adjusted: Double, median: Double, calibrated: Bool) -> SRSRating {
        if !correct { return .again }
        if !calibrated {
            if adjusted < 3 { return .easy }
            if adjusted < 6 { return .good }
            return .hard
        }
        // personalized relative to median
        if adjusted < median * 0.7 { return .easy }
        if adjusted < median * 1.3 { return .good }
        return .hard
    }
}

struct SRSEngine {
    /// Extra interval for an `.easy` answer on top of the ease factor.
    static let easyBonus = 1.3

    /// Updates only the scheduling fields. `consecutiveCorrect` is owned by
    /// `LibraryViewModel.recordSession` — incrementing it here too made it climb
    /// twice per answer whenever SRS was on, which retired "wrong answer" cards
    /// a whole session early.
    ///
    /// Due dates fall on the start of a calendar day, so a card learned at 20:00
    /// with a 1-day interval is due the next morning, not the next evening.
    static func update(_ stats: CardStats, rating: SRSRating, now: Date = Date()) -> CardStats {
        var s = stats
        let q = Double(rating.rawValue)

        switch rating {
        case .again:
            s.srsInterval   = 1
            s.srsEaseFactor = max(1.3, s.srsEaseFactor - 0.2)
        case .hard:
            s.srsInterval   = max(1, Int((Double(s.srsInterval) * 1.2).rounded()))
            s.srsEaseFactor = max(1.3, s.srsEaseFactor - 0.15)
        case .good, .easy:
            let newEF = max(1.3, s.srsEaseFactor + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)))
            s.srsEaseFactor = newEF
            var next = nextInterval(current: s.srsInterval, ef: newEF)
            if rating == .easy { next = Int((Double(next) * easyBonus).rounded()) }
            s.srsInterval = max(1, next)
        }

        let cal = Calendar.current
        s.srsDueDate = cal.date(byAdding: .day, value: s.srsInterval, to: cal.startOfDay(for: now))
        return s
    }

    /// Whether an answer given at `now` should move the card's schedule.
    /// New cards and cards that are due are scheduled as usual. A card studied
    /// before its due date only reacts to a mistake: a correct early answer
    /// says little about long-term memory, and counting it made intervals
    /// explode (3 → 7 → 19 → 55 → 165 days over five days of daily study).
    static func shouldReschedule(_ stats: CardStats?, correct: Bool, now: Date = Date()) -> Bool {
        guard let due = stats?.srsDueDate else { return true }
        return due <= now || !correct
    }

    private static func nextInterval(current: Int, ef: Double) -> Int {
        switch current {
        case 1:  return 3
        case 3:  return 7
        default: return Int((Double(current) * ef).rounded())
        }
    }
}

/// What an SRS session of one deck contains: the cards due today (most overdue
/// first) plus a limited number of never-scheduled cards. Without the limit a
/// session ran through the whole deck — 500 cards for a 500-card deck.
struct SRSQueue: Equatable {
    var due: [Card]
    var new: [Card]
    var newLeftToday: Int
    /// Earliest future due date, for "next review" when nothing is due.
    var nextDue: Date?

    var cards: [Card] { due + new }
    var isEmpty: Bool { due.isEmpty && new.isEmpty }

    static func introducedToday(_ stats: [UUID: CardStats], now: Date = Date()) -> Int {
        let cal = Calendar.current
        return stats.values.filter { $0.srsIntroduced.map { cal.isDate($0, inSameDayAs: now) } ?? false }.count
    }

    static func build(cards: [Card], stats: [UUID: CardStats], newLimit: Int, now: Date = Date()) -> SRSQueue {
        var due: [(Card, Date)] = []
        var new: [Card] = []
        var next: Date?
        for c in cards {
            if let d = stats[c.id]?.srsDueDate {
                if d <= now { due.append((c, d)) }
                else if next == nil || d < next! { next = d }
            } else {
                new.append(c)            // deck order: cards are introduced as written
            }
        }
        let left = max(0, newLimit - introducedToday(stats, now: now))
        return SRSQueue(due: due.sorted { $0.1 < $1.1 }.map { $0.0 },
                        new: Array(new.prefix(left)),
                        newLeftToday: left, nextDue: next)
    }
}
