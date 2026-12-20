import Foundation
import Combine

class StudyViewModel: ObservableObject {
    @Published var currentItem: SessionItem?
    @Published var isSessionFinished: Bool = false
    @Published var showResult: Bool = false     // inline answer reveal
    @Published var lastAnswerCorrect: Bool = false
    /// Last typed answer was accepted only thanks to accent tolerance.
    @Published var lastAnswerAccentSlip: Bool = false
    /// Last typed answer was one letter off — shown as "almost".
    @Published var lastAnswerTypo: Bool = false

    private(set) var config: StudyConfig
    private(set) var deck: Deck

    private var queue: [SessionItem] = []
    private var drawStep: Int = 0
    private var completedCount: Int  = 0
    private var pendingCards: [Card] = []

    private(set) var wrongCardIDs: Set<UUID> = []
    private(set) var cardAdjustedTimes: [UUID: Double] = [:]
    private var totalAnswered: Int   = 0
    private var totalCorrect: Int    = 0
    private var startTime: Date      = Date()
    private var lastCardID: UUID?    = nil
    private var cardAppearTime: Date = Date()

    // Quiz options for current card
    @Published var quizOptions: [String] = []

    private let srsEnabled: Bool
    private let cardStats: [UUID: CardStats]
    /// SRS deck study: only due cards + this many new ones per day. nil = all
    /// cards (daily review, "practise whole deck").
    private let newCardLimit: Int?
    /// Cards this session contains (whole deck unless SRS narrowed it).
    private(set) var sessionCardCount: Int = 0

    init(deck: Deck, config: StudyConfig, srsEnabled: Bool = false,
         cardStats: [UUID: CardStats] = [:], newCardLimit: Int? = nil) {
        self.deck         = deck
        self.config       = config
        self.srsEnabled   = srsEnabled
        self.cardStats    = cardStats
        self.newCardLimit = newCardLimit
        buildQueue()
    }

    // MARK: - Setup

    private func buildQueue() {
        startTime = Date()
        var cards = deck.cards

        if srsEnabled, let limit = newCardLimit {
            cards = SRSQueue.build(cards: cards, stats: cardStats, newLimit: limit).cards
        } else if srsEnabled {
            // SRS is the primary selector: most-overdue and new cards first.
            // New cards (no due date) sort first (treated as .distantPast).
            cards.sort { a, b in
                let da = cardStats[a.id]?.srsDueDate ?? .distantPast
                let db = cardStats[b.id]?.srsDueDate ?? .distantPast
                return da < db
            }
        } else {
            switch config.order {
            case .ascending:  break
            case .descending: cards.reverse()
            case .random:     cards.shuffle()
            }
        }

        sessionCardCount = cards.count
        pendingCards = Array(cards.dropFirst(config.sectionSize))
        let initial  = Array(cards.prefix(config.sectionSize))
        queue = initial.map { makeItem($0) }
        currentItem = nextItem()
        if config.mode == .quiz { buildQuizOptions() }
    }

    private func makeItem(_ card: Card) -> SessionItem {
        var item = SessionItem(card: card)
        if config.direction == .random { item.reversed = Bool.random() }
        return item
    }

    // Effective direction for an item (handles .random per-card)
    private func reversed(_ item: SessionItem) -> Bool {
        switch config.direction {
        case .frontToBack: return false
        case .backToFront: return true
        case .random:      return item.reversed
        }
    }

    private func nextItem() -> SessionItem? {
        for i in queue.indices { if queue[i].showAfter > 0 { queue[i].showAfter -= 1 } }

        var ready = queue.filter { $0.showAfter == 0 && !$0.isComplete }

        if ready.isEmpty {
            // Every remaining card is still on its post-mistake cooldown. Returning
            // nil here left the session with no card to draw and no way to finish —
            // StudyView rendered an empty screen whose only exit was the X button.
            // Reachable simply by getting the last two cards of a deck wrong in a
            // row. Release the card that has waited longest instead.
            guard let soonest = queue.filter({ !$0.isComplete })
                .min(by: { $0.showAfter < $1.showAfter }) else { return nil }
            for i in queue.indices where queue[i].card.id == soonest.card.id {
                queue[i].showAfter = 0
            }
            ready = queue.filter { $0.showAfter == 0 && !$0.isComplete }
            guard !ready.isEmpty else { return nil }
        }

        // avoid consecutive repeat
        if ready.count > 1, let last = lastCardID {
            let noRepeat = ready.filter { $0.card.id != last }
            if !noRepeat.isEmpty { ready = noRepeat }
        }

        // In fixed order, the card that has waited longest goes next. Taking
        // simply the first ready card starved the last card of a batch: while
        // you kept missing words, earlier cards came off cooldown first every
        // time and the fifth word could go a dozen turns without appearing.
        let pick = config.order == .random
            ? ready.randomElement()
            : ready.min { $0.lastShownStep < $1.lastShownStep }
        if let p = pick, let i = queue.firstIndex(where: { $0.id == p.id }) {
            drawStep += 1
            queue[i].lastShownStep = drawStep
        }
        return pick
    }

    /// Ends the session where it stands and hands control to the results screen.
    func finishNow() {
        showResult        = false
        isSessionFinished = true
    }

    // MARK: - Pauses

    /// Longest time one answer can take; anything above is a distraction.
    static let maxAnswerTime: TimeInterval = 60
    private var pausedAt: Date?

    /// Time spent with the app in the background must not count as thinking
    /// time — StudyView calls these on scene phase changes.
    func pause() {
        if pausedAt == nil { pausedAt = Date() }
    }

    func resume() {
        guard let p = pausedAt else { return }
        cardAppearTime = cardAppearTime.addingTimeInterval(Date().timeIntervalSince(p))
        pausedAt = nil
    }

    // MARK: - Restart

    /// Replays the same deck and config in place. Used by "Study again" so the
    /// results screen does not have to stack another StudyView on top of itself.
    func restart() {
        queue.removeAll()
        pendingCards.removeAll()
        completedCount    = 0
        totalAnswered     = 0
        totalCorrect      = 0
        wrongCardIDs.removeAll()
        cardAdjustedTimes.removeAll()
        lastCardID        = nil
        drawStep          = 0
        showResult        = false
        lastAnswerCorrect = false
        isSessionFinished = false
        buildQueue()
        cardAppearTime = Date()
    }

    // MARK: - Answer

    func submitTyping(_ input: String) {
        guard let item = currentItem else { return }
        let match = item.card.check(input, reversed: reversed(item), accentTolerant: config.accentTolerant)
        lastAnswerAccentSlip = match == .accentSlip
        lastAnswerTypo       = match == .typo
        // "Almost" is shown differently, but it is a mistake like any other.
        handleResult(item: item, correct: match.isCorrect)
    }

    private func recordTime(_ item: SessionItem) {
        if cardAdjustedTimes[item.card.id] == nil {
            let elapsed = min(Date().timeIntervalSince(cardAppearTime), StudyViewModel.maxAnswerTime)
            let wordLen = max(item.card.front.count, item.card.back.count)
            cardAdjustedTimes[item.card.id] = SRSRating.adjustedTime(elapsed: elapsed, wordLen: wordLen)
        }
    }

    func submitShow(knows: Bool) {
        guard let item = currentItem else { return }
        lastAnswerAccentSlip = false
        lastAnswerTypo       = false
        handleResult(item: item, correct: knows)
    }

    func submitQuiz(choice: String) {
        guard let item = currentItem else { return }
        let correct = resolveAnswer(item: item, userInput: nil, choice: choice)
        lastAnswerAccentSlip = false
        lastAnswerTypo       = false
        handleResult(item: item, correct: correct)
    }

    private func resolveAnswer(item: SessionItem, userInput: String?, choice: String?) -> Bool {
        let rev = reversed(item)
        switch config.mode {
        case .typing:
            if rev {
                return item.card.isCorrectFront(userInput ?? "")   // front alternatives via "/"
            } else {
                return item.card.isCorrect(userInput ?? "")   // back alternatives via "/"
            }
        case .show:
            return true   // "know" branch is handled in submitShow
        case .quiz:
            return (choice ?? "") == primaryAnswer(item.card, reversed: rev)
        }
    }

    // For quiz: the answer side collapsed to its primary alternative (no "/")
    private func primaryAnswer(_ card: Card, reversed: Bool) -> String {
        reversed ? (card.frontAlternatives.first ?? card.front) : (card.backAlternatives.first ?? card.back)
    }

    // Correct option text for the current quiz card (for inline highlight)
    var currentExpectedAnswer: String {
        guard let item = currentItem else { return "" }
        return primaryAnswer(item.card, reversed: reversed(item))
    }

    private func handleResult(item: SessionItem, correct: Bool) {
        lastAnswerCorrect = correct
        showResult        = true
        totalAnswered    += 1
        lastCardID        = item.card.id

        // Behavioral SRS: store word-length-adjusted response time (rating
        // is computed at save time using the user's calibrated tempo profile).
        // Only the FIRST attempt counts: later attempts come a few cards after
        // the card was just shown, so they are fast by construction and rated
        // every card "easy".
        recordTime(item)

        guard let idx = queue.firstIndex(where: { $0.id == item.id }) else { return }

        if correct {
            totalCorrect += 1
            queue[idx].correctCount += 1
            if queue[idx].correctCount >= config.requiredCorrect {
                queue[idx].isComplete = true
                completedCount += 1
                if let next = pendingCards.first {
                    pendingCards.removeFirst()
                    queue.append(makeItem(next))
                }
            }
        } else {
            wrongCardIDs.insert(item.card.id)
            queue[idx].correctCount = 0
            queue[idx].showAfter    = Int.random(in: 3...5)
        }

        let remaining = queue.filter { !$0.isComplete }
        if remaining.isEmpty {
            isSessionFinished = true
        }
    }

    func advanceAfterResult() {
        showResult       = false
        currentItem      = nextItem()
        cardAppearTime   = Date()
        if config.mode == .quiz { buildQuizOptions() }
    }

    // MARK: - Quiz options

    private func buildQuizOptions() {
        guard let item = currentItem else { quizOptions = []; return }
        let rev = reversed(item)
        let correct = primaryAnswer(item.card, reversed: rev)

        var pool = deck.cards
            .filter { $0.id != item.card.id }
            .map { primaryAnswer($0, reversed: rev) }
        pool.removeAll { $0 == correct }      // avoid a distractor identical to the answer
        pool = Array(Set(pool))               // de-duplicate distractors
        pool.shuffle()
        var options = Array(pool.prefix(3))
        options.append(correct)
        options.shuffle()
        quizOptions = options
    }

    // MARK: - Result

    func buildResult() -> SessionResult {
        SessionResult(
            deckID:        deck.id,
            duration:      Date().timeIntervalSince(startTime),
            mode:          config.mode,
            totalAnswered: totalAnswered,
            totalCorrect:  totalCorrect,
            wrongCardIDs:  wrongCardIDs,
            cardAdjustedTimes: cardAdjustedTimes
        )
    }

    // MARK: - Display helpers

    var currentFront: String {
        guard let item = currentItem else { return "" }
        return reversed(item) ? item.card.back : item.card.front
    }

    /// Example sentence / note of the current card ("" when none).
    var currentNote: String { currentItem?.card.note ?? "" }

    var currentBack: String {
        guard let item = currentItem else { return "" }
        return reversed(item) ? item.card.front : item.card.back
    }

    var progress: Double {
        guard sessionCardCount > 0 else { return 0 }
        return Double(completedCount) / Double(sessionCardCount)
    }

    var completedOfTotal: String { "\(completedCount) / \(sessionCardCount)" }

    /// Whether anything was actually answered. An early exit is worth recording
    /// on its own merit — the old condition saved a partial session only if it
    /// contained a mistake, so answering twenty cards correctly and then closing
    /// the screen threw away the stats, the SRS updates and the minutes.
    var hasAnswers: Bool { totalAnswered > 0 }
}

extension SessionItem: Identifiable {
    var id: UUID { card.id }
}
