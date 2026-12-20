// Mnemo Study — logic test suite.
//
// Runs with plain swiftc (see run-tests.sh), on Windows and on the macOS CI
// runner. Covers everything below the SwiftUI layer: parsing, answer
// checking, the study queue, SRS, the library view model (folders, temp
// decks, stats, iCloud merge, cleanup of built-in decks) and the Pro gate.

import Foundation

// MARK: - Mini test framework

var passed = 0
var failed: [String] = []
var currentTest = ""

func test(_ name: String, _ body: () throws -> Void) {
    currentTest = name
    resetStores()
    do { try body() } catch { fail("threw \(error)") }
}

func check(_ cond: @autoclosure () -> Bool, _ msg: String, line: Int = #line) {
    if cond() { passed += 1 } else { fail("\(msg) (line \(line))") }
}

func fail(_ msg: String) {
    failed.append("[\(currentTest)] \(msg)")
}

func resetStores() {
    for k in ["ms_decks", "ms_folders", "ms_stats", "ms_days", "ms_syncDate",
              "ms_userTouched", "ms_cleanupVersion", "ms_samplesSeeded", "ms_sampleTombstones"] {
        UserDefaults.standard.removeObject(forKey: k)
    }
    #if !canImport(Darwin)
    NSUbiquitousKeyValueStore.default.storage = [:]
    #endif
    ReviewLog.shared = ReviewLog(url: FileManager.default.temporaryDirectory
        .appendingPathComponent("mnemo-test-reviews-\(ProcessInfo.processInfo.processIdentifier).jsonl"))
    ReviewLog.shared.clear()
}

func cards(_ n: Int, prefix: String = "w") -> [Card] {
    (0..<n).map { Card(front: "\(prefix)\($0)", back: "t\($0)") }
}

func result(deck: Deck, wrong: Set<UUID> = [], answered: [Card]? = nil) -> SessionResult {
    let a = answered ?? deck.cards
    var times: [UUID: Double] = [:]
    for c in a { times[c.id] = 2.0 }
    return SessionResult(deckID: deck.id, duration: 60, mode: .typing,
                         totalAnswered: a.count, totalCorrect: a.count - wrong.count,
                         wrongCardIDs: wrong, cardAdjustedTimes: times)
}

/// Drives a StudyViewModel to the end. `answer` decides correctness per step.
@discardableResult
func runSession(_ vm: StudyViewModel, maxSteps: Int = 5000,
                answer: (Int, SessionItem) -> Bool) -> Int {
    var steps = 0
    while !vm.isSessionFinished, steps < maxSteps {
        guard let item = vm.currentItem else { break }
        let ok = answer(steps, item)
        switch vm.config.mode {
        case .typing: vm.submitTyping(ok ? vm.currentBack.components(separatedBy: "/")[0] : "@@wrong@@")
        case .show:   vm.submitShow(knows: ok)
        case .quiz:   vm.submitQuiz(choice: ok ? vm.currentExpectedAnswer : "@@wrong@@")
        }
        vm.advanceAfterResult()
        steps += 1
    }
    return steps
}

// MARK: - Parser

test("parser: basic pairs, comments, blanks") {
    let c = try FileParser.parse(text: "# title\n\ndog - pes\ncat - kočka / kocour\n  \n")
    check(c.count == 2, "two cards")
    check(c[1].backAlternatives == ["kočka", "kocour"], "alternatives split")
}

test("parser: hyphen inside a word is not a separator; a second ' - ' starts the note") {
    let c = try FileParser.parse(text: "e-mail - e-mail - mail")
    check(c.first?.front == "e-mail", "front keeps its hyphen")
    check(c.first?.back == "e-mail" && c.first?.note == "mail", "back + note")
}

test("parser: Windows line endings") {
    let c = try FileParser.parse(text: "a - b\r\nc - d\r\n")
    check(c.count == 2 && c[0].back == "b" && c[1].front == "c", "CRLF handled")
}

test("parser: UTF-8 BOM from Notepad/Excel is not part of the first word") {
    let c = try FileParser.parse(text: "\u{FEFF}hello - ahoj\nbye - čau")
    check(c.first?.front == "hello", "BOM stripped, got \(c.first?.front.unicodeScalars.map { String($0.value, radix: 16) } ?? [])")
}

test("parser: tab-separated export (Quizlet/Anki/Excel)") {
    let c = (try? FileParser.parse(text: "dog\tpes\ncat\tkočka")) ?? []
    check(c.count == 2, "tab pairs imported, got \(c.count)")
}

test("parser: en dash / em dash typed by autocorrect") {
    let c = (try? FileParser.parse(text: "dog – pes\ncat — kočka")) ?? []
    check(c.count == 2, "dash variants imported, got \(c.count)")
}

test("parser: nothing valid throws") {
    var threw = false
    do { _ = try FileParser.parse(text: "no separator here\nnor here") } catch { threw = true }
    check(threw, "noValidPairs thrown")
}

test("parser: export → parse round trip") {
    var d = Deck(name: "RT", cards: [Card(front: "a", back: "b / c"), Card(front: "x y", back: "z")])
    d.folderID = nil
    let back = try FileParser.parse(text: FileParser.export(deck: d))
    check(back.map { $0.front } == ["a", "x y"] && back.map { $0.back } == ["b / c", "z"], "round trip")
}

// MARK: - Answer checking

test("answers: case-insensitive, any alternative, trimmed") {
    let c = Card(front: "pot", back: "hrnec / Květináč")
    check(c.isCorrect("HRNEC"), "uppercase ok")
    check(c.isCorrect("  květináč "), "trimmed + alternative ok")
    check(!c.isCorrect("hrn"), "no partial match")
    check(!c.isCorrect(""), "empty is wrong")
}

test("answers: reverse direction accepts any front alternative") {
    // Front written as "the cup / the mug" — reverse typing compared against the
    // whole raw string, so neither alternative was ever accepted.
    let d = Deck(name: "R", cards: [Card(front: "cup / mug", back: "hrnek")])
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .typing, direction: .backToFront,
                                                         order: .ascending, sectionSize: 1, requiredCorrect: 1))
    vm.submitTyping("mug")
    check(vm.lastAnswerCorrect, "\"mug\" accepted for front \"cup / mug\"")
}

// MARK: - Study queue

for mode in StudyMode.allCases {
    for dir in StudyDirection.allCases {
        test("queue: \(mode) \(dir) all-correct finishes exactly") {
            let d = Deck(name: "Q", cards: cards(12))
            let cfg = StudyConfig(mode: mode, direction: dir, order: .random, sectionSize: 5, requiredCorrect: 2)
            let vm = StudyViewModel(deck: d, config: cfg)
            let steps = runSession(vm) { _, _ in true }
            check(vm.isSessionFinished, "finished")
            check(steps == 24, "12 cards × 2 = 24 answers, got \(steps)")
            check(abs(vm.progress - 1) < 0.0001, "progress 100 %")
        }
    }
}

test("queue: random mistakes never dead-end") {
    for seed in 0..<40 {
        let d = Deck(name: "Q", cards: cards(2 + seed % 9))
        let cfg = StudyConfig(mode: .typing, direction: .random, order: .random,
                              sectionSize: 2 + seed % 5, requiredCorrect: 1 + seed % 3)
        let vm = StudyViewModel(deck: d, config: cfg)
        var rng = UInt64(seed + 1) &* 6364136223846793005
        runSession(vm) { _, _ in
            rng = rng &* 6364136223846793005 &+ 1442695040888963407
            return (rng >> 33) % 10 < 7          // ~70 % correct, deterministic per seed
        }
        check(vm.isSessionFinished, "seed \(seed) finished")
        check(vm.progress <= 1.0001, "progress never above 100 %")
    }
}

test("queue: last two cards wrong in a row still continue") {
    let d = Deck(name: "Q", cards: cards(2))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .show, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 2, requiredCorrect: 1))
    vm.submitShow(knows: false); vm.advanceAfterResult()
    vm.submitShow(knows: false); vm.advanceAfterResult()
    check(vm.currentItem != nil, "a card is still offered")
}

test("quiz: options unique, contain the answer, 4 when possible") {
    let d = Deck(name: "Q", cards: cards(10))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .quiz, direction: .frontToBack,
                                                         order: .random, sectionSize: 10, requiredCorrect: 1))
    for _ in 0..<10 {
        check(Set(vm.quizOptions).count == vm.quizOptions.count, "no duplicate options")
        check(vm.quizOptions.contains(vm.currentExpectedAnswer), "answer present")
        check(vm.quizOptions.count == 4, "four options")
        vm.submitQuiz(choice: vm.currentExpectedAnswer); vm.advanceAfterResult()
        if vm.isSessionFinished { break }
    }
}

test("study again: restart resets counters") {
    let d = Deck(name: "Q", cards: cards(3))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .show, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 3, requiredCorrect: 1))
    runSession(vm) { _, _ in true }
    vm.restart()
    check(!vm.isSessionFinished && !vm.hasAnswers && vm.progress == 0, "fresh after restart")
}

// MARK: - SRS

test("srs: intervals grow on good, reset on again") {
    var s = CardStats()
    s = SRSEngine.update(s, rating: .good); check(s.srsInterval == 3, "1 → 3")
    s = SRSEngine.update(s, rating: .good); check(s.srsInterval == 7, "3 → 7")
    s = SRSEngine.update(s, rating: .good); check(s.srsInterval > 7, "7 → more")
    s = SRSEngine.update(s, rating: .again); check(s.srsInterval == 1, "again → 1")
    check(s.srsEaseFactor >= 1.3, "EF floor")
}

test("srs: hard never shrinks the interval below 1") {
    var s = CardStats()
    for _ in 0..<20 { s = SRSEngine.update(s, rating: .hard) }
    check(s.srsInterval >= 1 && s.srsEaseFactor >= 1.3, "bounded")
}

test("srs: rating thresholds") {
    check(SRSRating.from(correct: false, adjusted: 1, median: 4, calibrated: false) == .again, "wrong → again")
    check(SRSRating.from(correct: true, adjusted: 2, median: 4, calibrated: false) == .easy, "fast → easy")
    check(SRSRating.from(correct: true, adjusted: 12, median: 4, calibrated: false) == .hard, "very slow but correct → hard, not again")
    check(SRSRating.from(correct: true, adjusted: 40, median: 4, calibrated: true) == .hard, "calibrated: slow correct → hard")
}

test("srs: easy schedules further than good") {
    let g = SRSEngine.update(CardStats(), rating: .good)
    let e = SRSEngine.update(CardStats(), rating: .easy)
    check(e.srsInterval > g.srsInterval, "easy \(e.srsInterval) > good \(g.srsInterval)")
}

test("srs: due date lands on the start of a day") {
    let cal = Calendar.current
    let evening = cal.date(bySettingHour: 20, minute: 0, second: 0, of: Date())!
    let s = SRSEngine.update(CardStats(), rating: .again, now: evening)
    let nextMorning = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: evening))!
    check(s.srsDueDate == nextMorning, "1-day card due at midnight, got \(String(describing: s.srsDueDate))")
}

test("srs: studying a deck daily does not inflate intervals of cards not yet due") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d), settings: s)
    let first = lib.deckStats[d.id]!.cardStats[d.cards[0].id]!
    for _ in 0..<4 { lib.recordSession(result: result(deck: d), settings: s) }
    let after = lib.deckStats[d.id]!.cardStats[d.cards[0].id]!
    check(after.srsInterval == first.srsInterval && after.srsDueDate == first.srsDueDate,
          "interval stays \(first.srsInterval), got \(after.srsInterval)")
    check(after.attempts == 5, "attempts still counted")
}

test("srs: a mistake on a card not yet due still resets it") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d), settings: s)
    lib.recordSession(result: result(deck: d), settings: s)   // early, correct: no change
    lib.deckStats[d.id]!.cardStats[d.cards[0].id]!.srsInterval = 20
    lib.deckStats[d.id]!.cardStats[d.cards[0].id]!.srsDueDate = Date(timeIntervalSinceNow: 86400 * 10)
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    check(lib.deckStats[d.id]!.cardStats[d.cards[0].id]!.srsInterval == 1, "wrong → back to 1 day")
}

test("srs: a due card grows when answered") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d), settings: s)
    let id = d.cards[0].id
    let before = lib.deckStats[d.id]!.cardStats[id]!.srsInterval
    lib.deckStats[d.id]!.cardStats[id]!.srsDueDate = Date(timeIntervalSinceNow: -60)
    lib.recordSession(result: result(deck: d), settings: s)
    check(lib.deckStats[d.id]!.cardStats[id]!.srsInterval > before, "due + correct → longer interval")
}

test("study: response time comes from the first attempt; background time excluded") {
    let d = Deck(name: "T", cards: cards(6))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .show, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 5, requiredCorrect: 2))
    vm.pause(); Thread.sleep(forTimeInterval: 0.4); vm.resume()
    let id = vm.currentItem!.card.id
    vm.submitShow(knows: true)
    let t1 = vm.cardAdjustedTimes[id]!
    check(t1 < 0.3, "paused time not counted (\(t1))")
    Thread.sleep(forTimeInterval: 0.3)
    vm.submitShow(knows: true)                // same card again, later
    check(vm.cardAdjustedTimes[id] == t1, "second attempt does not overwrite the first")
}

test("answers: accent tolerance") {
    let c = Card(front: "pot", back: "hrnec / květináč")
    check(c.check("květináč", reversed: false, accentTolerant: true) == .exact, "exact")
    check(c.check("KVETINAC", reversed: false, accentTolerant: true) == .accentSlip, "no accents → slip")
    check(c.check("kvetinac", reversed: false, accentTolerant: false) == .wrong, "tolerance off → wrong")
    check(c.check("kvetinak", reversed: false, accentTolerant: true) == .typo, "one letter off → typo")
    check(c.check("kvetnak", reversed: false, accentTolerant: true) == .wrong, "two letters off → wrong")
    check(c.check("hrenc", reversed: false, accentTolerant: true) == .typo, "swapped neighbours → typo")
    check(c.check("hrnc", reversed: false, accentTolerant: true) == .typo, "missing letter → typo")
    let short = Card(front: "x", back: "kos")
    check(short.check("kot", reversed: false, accentTolerant: true) == .wrong, "short words: no typo leniency")
    check(!AnswerMatch.typo.isCorrect, "typo is not correct")
    let r = Card(front: "café", back: "kavárna")
    check(r.check("cafe", reversed: true, accentTolerant: true) == .accentSlip, "reverse direction too")
    check(Card.fold("Žluťoučký kůň") == "zlutoucky kun", "fold czech")
}

test("study: accent slip counts as correct and is flagged") {
    let d = Deck(name: "A", cards: [Card(front: "pot", back: "květináč")] + cards(4))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .typing, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 5, requiredCorrect: 1))
    check(vm.currentItem?.card.front == "pot", "first card")
    vm.submitTyping("kvetinac")
    check(vm.lastAnswerCorrect && vm.lastAnswerAccentSlip, "correct + flagged")
    check(vm.wrongCardIDs.isEmpty, "not recorded as a mistake")
}

test("srs queue: new cards limited per day, due cards first") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "Big", cards: cards(40)); lib.decks = [d]
    var q = SRSQueue.build(cards: d.cards, stats: [:], newLimit: 15)
    check(q.due.isEmpty && q.new.count == 15, "15 new of 40")
    check(q.new.map { $0.id } == d.cards.prefix(15).map { $0.id }, "introduced in deck order")
    lib.recordSession(result: result(deck: d, answered: q.new), settings: s)
    let st = lib.stats(for: d.id).cardStats
    check(SRSQueue.introducedToday(st) == 15, "15 introduced today")
    q = SRSQueue.build(cards: d.cards, stats: st, newLimit: 15)
    check(q.isEmpty && q.newLeftToday == 0, "nothing more today")
    check(q.nextDue != nil, "next review known")
    // two learned cards come due
    var st2 = st
    st2[d.cards[3].id]!.srsDueDate = Date(timeIntervalSinceNow: -100)
    st2[d.cards[1].id]!.srsDueDate = Date(timeIntervalSinceNow: -5000)
    q = SRSQueue.build(cards: d.cards, stats: st2, newLimit: 20)
    check(q.due.map { $0.id } == [d.cards[1].id, d.cards[3].id], "due, most overdue first")
    check(q.new.count == 5, "limit 20 − 15 already today = 5")
}

test("study: SRS session holds only the queue") {
    let d = Deck(name: "Big", cards: cards(40))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .show, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 7, requiredCorrect: 1),
                            srsEnabled: true, cardStats: [:], newCardLimit: 10)
    check(vm.sessionCardCount == 10, "10 cards, got \(vm.sessionCardCount)")
    check(vm.completedOfTotal == "0 / 10", "progress label")
    let all = StudyViewModel(deck: d, config: StudyConfig(mode: .show), srsEnabled: true)
    check(all.sessionCardCount == 40, "no limit = whole deck")
}

// MARK: - Library: temp decks and stats

test("mistakes: wrong answers land in the permanent mistakes folder") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.settings.language = .cs
    let d = Deck(name: "P", cards: cards(4)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id, d.cards[1].id]), settings: s)
    let box = lib.mistakeDecks
    check(box.count == 1 && box[0].cards.count == 2, "one mistakes deck with 2 cards")
    check(box[0].name == "Chyby 1" && box[0].folderID == MistakeBox.folderID, "named + filed")
    check(lib.folders.contains { $0.id == MistakeBox.folderID && $0.name == "Chybná slovíčka" }, "folder exists")
    check(!lib.decks.contains { $0.isTemporary }, "no temporary decks any more")
}

test("mistakes: same word twice is filed once; mistakes inside the box are not re-filed") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: cards(4)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    let box = lib.mistakeDecks[0]
    check(box.cards.count == 1, "still one card")
    lib.recordSession(result: result(deck: box, wrong: [box.cards[0].id]), settings: s)
    check(lib.mistakeDecks.count == 1 && lib.mistakeDecks[0].cards.count == 1, "box unchanged")
}

test("mistakes: cards stay after correct answers; 40 per deck, then the next deck") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "Big", cards: cards(95)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: Set(d.cards.map { $0.id })), settings: s)
    check(lib.mistakeDecks.map { $0.cards.count } == [40, 40, 15], "40 + 40 + 15")
    check(lib.mistakeDecks.map { $0.mistakeBoxIndex } == [1, 2, 3], "numbered")
    let box = lib.mistakeDecks[0]
    for _ in 0..<5 { lib.recordSession(result: result(deck: box), settings: s) }
    check(lib.mistakeDecks[0].cards.count == 40, "nothing removed automatically")
    lib.deleteDeck(id: lib.mistakeDecks[2].id)
    let more = Deck(name: "M", cards: cards(3, prefix: "m")); lib.decks.append(more)
    lib.recordSession(result: result(deck: more, wrong: Set(more.cards.map { $0.id })), settings: s)
    check(lib.mistakeDecks.last?.mistakeBoxIndex == 3 && lib.mistakeDecks.last?.cards.count == 3, "new deck 3 after deleting old 3")
    check(lib.customDeckCount == 2, "mistake decks are not own decks, got \(lib.customDeckCount)")
}

test("mistakes: old temporary decks migrate into the box") {
    let lib = LibraryViewModel()
    let d = Deck(name: "P", cards: cards(3))
    var t = Deck(name: "P", cards: [d.cards[0], d.cards[1]]); t.isTemporary = true; t.parentDeckID = d.id
    lib.decks = [d, t]; lib.deckStats[t.id] = DeckStats(deckID: t.id)
    lib.migrateTemporaryDecks(lang: .en)
    check(!lib.decks.contains { $0.isTemporary } && lib.deckStats[t.id] == nil, "temp deck + stats gone")
    check(lib.mistakeDecks.count == 1 && lib.mistakeDecks[0].cards.count == 2 && lib.mistakeDecks[0].name == "Mistakes 1", "cards moved")
}

test("mistakes: decks are not SRS-scheduled and not in daily review") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    let box = lib.mistakeDecks[0]
    lib.recordSession(result: result(deck: box), settings: s)
    check(lib.stats(for: box.id).cardStats.values.allSatisfy { $0.srsDueDate == nil }, "no schedule")
    check(lib.dueCount(for: box) == 0, "no badge")
}

test("stats: a session for a deck that no longer exists leaves no orphan stats") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let ghost = Deck(name: "gone", cards: cards(2))
    lib.recordSession(result: result(deck: ghost), settings: s)
    check(lib.deckStats[ghost.id] == nil, "no stats for a deleted deck")
}

test("stats: only answered cards get card stats") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: cards(5)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, answered: Array(d.cards.prefix(2))), settings: s)
    check(lib.stats(for: d.id).cardStats.count == 2, "2 card stats")
}

test("stats: deleting a deck keeps its words in the mistakes folder, drops its stats") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    lib.deleteDeck(id: d.id)
    check(lib.decks.allSatisfy { $0.isMistakeBox } && lib.decks.count == 1, "only the mistakes deck left")
    check(lib.deckStats[d.id] == nil, "deck stats gone")
}

test("srs: review count agrees with review list") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(6)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    // Pretend everything came due.
    for k in lib.deckStats[d.id]!.cardStats.keys {
        lib.deckStats[d.id]!.cardStats[k]!.srsDueDate = Date(timeIntervalSinceNow: -60)
    }
    check(lib.dueReviewCount == lib.dueReviewCards().count, "count == list")
    check(lib.dueCount(for: d) == 6, "deck badge counts 6")
}

test("review: a review over 3 decks counts as one session for trial and day") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let ds = (0..<3).map { Deck(name: "D\($0)", cards: cards(2, prefix: "d\($0)")) }
    lib.decks = ds
    var all: [Card] = []; var origins: [UUID: UUID] = [:]
    for d in ds { for c in d.cards { all.append(c); origins[c.id] = d.id } }
    let review = Deck(name: "R", cards: all)
    lib.recordReviewSession(result: result(deck: review), origins: origins, settings: s)
    check(s.settings.tempoProfile.sessions == 1, "trial counted once")
    check(lib.dayStats.values.reduce(0) { $0 + $1.sessions } == 1, "one day session")
    check(ds.allSatisfy { lib.stats(for: $0.id).cardStats.count == 2 }, "each deck got its card stats")
}

// MARK: - Library: names and folders

test("names: whitespace-only folder / deck names are rejected") {
    let lib = LibraryViewModel()
    lib.addFolder(name: "   ")
    lib.addDeck(name: "  \n ")
    check(lib.folders.isEmpty, "no nameless folder")
    check(lib.decks.isEmpty, "no nameless deck")
}

test("import: empty name falls back to something readable") {
    let lib = LibraryViewModel()
    lib.importFromText("a - b", name: "  ")
    check(lib.decks.first.map { !$0.name.isEmpty } ?? false, "deck has a name")
}

test("folders: moving a deck leaves the mistakes folder alone") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: cards(2)); lib.decks = [d]
    lib.addFolder(name: "F"); let f = lib.folders[0]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    lib.moveDeck(id: d.id, toFolder: f.id)
    check(lib.deck(id: d.id)?.folderID == f.id, "deck moved")
    check(lib.mistakeDecks.allSatisfy { $0.folderID == MistakeBox.folderID }, "mistakes stayed")
}

test("folders: reorder keeps sortOrder in step") {
    let lib = LibraryViewModel()
    for n in ["A", "B", "C"] { lib.addFolder(name: n) }
    lib.moveFolder(id: lib.folders[2].id, before: lib.folders[0].id)
    check(lib.folders.map { $0.name } == ["C", "A", "B"], "order C A B")
    check(lib.folders.map { $0.sortOrder } == [0, 1, 2], "sortOrder renumbered")
}

test("folders: delete with contents removes decks and stats, mistakes stay") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    lib.addFolder(name: "F"); let f = lib.folders[0]
    var d = Deck(name: "P", cards: cards(2)); d.folderID = f.id; lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    lib.deleteFolder(id: f.id)
    check(!lib.decks.contains { $0.id == d.id } && lib.deckStats[d.id] == nil, "deck + stats gone")
    check(lib.folders.map { $0.id } == [MistakeBox.folderID] && lib.mistakeDecks.count == 1, "mistakes folder kept")
}

test("persistence: save → reload restores everything") {
    let s = SettingsViewModel()
    do {
        let lib = LibraryViewModel()
        lib.addFolder(name: "F")
        lib.addDeck(name: "D", folderID: lib.folders[0].id)
        lib.addCard(Card(front: "a", back: "b"), toDeck: lib.decks[0].id)
        lib.recordSession(result: result(deck: lib.decks[0]), settings: s)
    }
    let again = LibraryViewModel()
    check(again.folders.count == 1 && again.decks.count == 1, "folder + deck back")
    check(again.decks[0].cards.count == 1 && again.decks[0].folderID == again.folders[0].id, "cards + folder link back")
    check(again.totalSessions == 1, "stats back")
}

test("persistence: corrupt card in the blob does not lose the library") {
    let json = """
    [{"name":"Good","cards":[{"front":"a","back":"b"},{"front":42}]},{"nope":1},{"name":"Also"}]
    """
    UserDefaults.standard.set(json.data(using: .utf8), forKey: "ms_decks")
    let lib = LibraryViewModel()
    check(lib.decks.map { $0.name } == ["Good", "Also"], "both readable decks survive")
    check(lib.decks.first?.cards.count == 1, "readable card survives")
}

test("icloud: payload size for a big library (1 MB KVS ceiling)") {
    let lib = LibraryViewModel()
    let big = Deck(name: "Big", cards: (0..<3000).map { Card(front: "word number \($0)", back: "slovo číslo \($0)") })
    lib.decks = [big]
    let bytes = (try? JSONEncoder().encode(lib.decks).count) ?? 0
    let perCard = Double(bytes) / 3000
    print("    info: \(Int(perCard)) B/card → about \(Int(1_000_000 / perCard)) cards fit in iCloud KVS")
    check(bytes > 0, "measured")
}

// MARK: - Starter decks removed (build 47)

func starterLibrary() -> (decks: [Deck], folders: [DeckFolder]) {
    let f = DeckFolder(name: "CZ → AJ")
    var d1 = Deck(name: "Pozdravy", cards: cards(3)); d1.isBundled = true; d1.folderID = f.id
    var d2 = Deck(name: "Slovesa", cards: cards(3)); d2.isBundled = true; d2.folderID = f.id
    return ([d1, d2], [f])
}

func store(_ decks: [Deck], _ folders: [DeckFolder], stats: [UUID: DeckStats] = [:]) {
    UserDefaults.standard.set(try! JSONEncoder().encode(decks), forKey: "ms_decks")
    UserDefaults.standard.set(try! JSONEncoder().encode(folders), forKey: "ms_folders")
    UserDefaults.standard.set(try! JSONEncoder().encode(stats), forKey: "ms_stats")
}

test("cleanup: starter decks, their folder, temp decks and stats disappear on launch") {
    var (ds, fs) = starterLibrary()
    var temp = Deck(name: "Pozdravy", cards: [ds[0].cards[0]])
    temp.isTemporary = true; temp.parentDeckID = ds[0].id; temp.folderID = fs[0].id
    let mine = Deck(name: "Moje", cards: cards(2))
    ds += [temp, mine]
    store(ds, fs, stats: [ds[0].id: DeckStats(deckID: ds[0].id), temp.id: DeckStats(deckID: temp.id),
                          mine.id: DeckStats(deckID: mine.id)])
    let lib = LibraryViewModel()
    check(lib.decks.map { $0.name } == ["Moje"], "only the user's deck is left, got \(lib.decks.map { $0.name })")
    check(lib.folders.isEmpty, "empty starter folder removed")
    check(Set(lib.deckStats.keys) == [mine.id], "only the user's stats are left")
}

test("cleanup: a starter folder the user put their own deck in stays") {
    var (ds, fs) = starterLibrary()
    var mine = Deck(name: "Moje", cards: cards(2)); mine.folderID = fs[0].id
    ds.append(mine)
    store(ds, fs)
    let lib = LibraryViewModel()
    check(lib.folders.count == 1 && lib.decks.map { $0.name } == ["Moje"], "folder kept with the user's deck")
}

test("cleanup: a starter deck the user added own cards to is kept as a normal deck") {
    var (ds, fs) = starterLibrary()
    ds[0].cards.append(Card(front: "own", back: "vlastní", createdAt: ds[0].createdAt.addingTimeInterval(86_400)))
    store(ds, fs)
    let lib = LibraryViewModel()
    check(lib.decks.count == 1 && lib.decks[0].name == "Pozdravy", "edited starter deck kept")
    check(lib.decks.first?.isBundled == false, "it is no longer flagged as a starter deck")
    check(lib.folders.count == 1, "its folder stays")
}

test("cleanup: launch-time cleanup never pushes to iCloud") {
    let (ds, fs) = starterLibrary()
    store(ds, fs)
    UserDefaults.standard.set(true, forKey: "ms_userTouched")
    _ = LibraryViewModel()
    #if !canImport(Darwin)
    check(NSUbiquitousKeyValueStore.default.storage.isEmpty, "nothing written to iCloud")
    #endif
}

#if !canImport(Darwin)
test("cleanup: starter decks still in iCloud do not come back") {
    // This device: one deck of the user's, edited earlier than the cloud copy.
    let mine = Deck(name: "Moje", cards: cards(2))
    store([mine], [])
    UserDefaults.standard.set(true, forKey: "ms_userTouched")
    UserDefaults.standard.set(100.0, forKey: "ms_syncDate")
    // iCloud: an older device's library with the starter decks + one real deck.
    let (ds, fs) = starterLibrary()
    let other = Deck(name: "Z druhého iPhonu", cards: cards(2))
    let kvs = NSUbiquitousKeyValueStore.default
    kvs.set(try! JSONEncoder().encode(ds + [other]), forKey: "ms_decks")
    kvs.set(try! JSONEncoder().encode(fs), forKey: "ms_folders")
    kvs.set(200.0, forKey: "ms_syncDate")
    let lib = LibraryViewModel()
    check(Set(lib.decks.map { $0.name }) == ["Moje", "Z druhého iPhonu"], "real decks merged, starters not: \(lib.decks.map { $0.name })")
    check(lib.folders.isEmpty, "starter folder not adopted")
}

test("cleanup: local copy newer — cloud starter decks are not adopted either") {
    let mine = Deck(name: "Moje", cards: cards(2))
    store([mine], [])
    UserDefaults.standard.set(true, forKey: "ms_userTouched")
    UserDefaults.standard.set(300.0, forKey: "ms_syncDate")
    let (ds, fs) = starterLibrary()
    let kvs = NSUbiquitousKeyValueStore.default
    kvs.set(try! JSONEncoder().encode(ds), forKey: "ms_decks")
    kvs.set(try! JSONEncoder().encode(fs), forKey: "ms_folders")
    kvs.set(200.0, forKey: "ms_syncDate")
    let lib = LibraryViewModel()
    check(lib.decks.map { $0.name } == ["Moje"], "no starter deck adopted: \(lib.decks.map { $0.name })")
}
#endif

test("cleanup: hidden temp-of-temp decks left by build ≤46 are removed") {
    let parent = Deck(name: "P", cards: cards(2))
    var t1 = Deck(name: "P", cards: [parent.cards[0]]); t1.isTemporary = true; t1.parentDeckID = parent.id
    var t2 = Deck(name: "P", cards: [parent.cards[0]]); t2.isTemporary = true; t2.parentDeckID = t1.id
    store([parent, t1, t2], [])
    let lib = LibraryViewModel()
    check(lib.decks.count == 2 && lib.decks.contains { $0.id == t1.id }, "real temp deck kept, ghost removed")
}

// MARK: - Folder management (build 47)

test("folders: blank names rejected, colours cycle") {
    let lib = LibraryViewModel()
    check(lib.addFolder(name: " ") == nil, "blank refused")
    let a = lib.addFolder(name: "A"), b = lib.addFolder(name: "B")
    check(a != nil && b != nil, "created")
    check(lib.folders[0].colorIndex != lib.folders[1].colorIndex, "neighbours get different colours")
    lib.setFolderColor(id: a!, colorIndex: 5)
    check(lib.folders[0].colorIndex == 5, "colour set")
}

test("folders: delete but keep decks moves them to the top level with stats") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let f = lib.addFolder(name: "F")!
    let d = lib.addDeck(name: "D", folderID: f, cards: cards(3))!
    lib.recordSession(result: result(deck: lib.deck(id: d)!, wrong: [lib.deck(id: d)!.cards[0].id]), settings: s)
    lib.deleteFolder(id: f, keepDecks: true)
    check(!lib.folders.contains { $0.id == f }, "folder gone")
    check(lib.deck(id: d)?.folderID == nil, "deck now unfiled")
    check(lib.deckStats[d] != nil, "stats kept")
}

test("folders: bulk move takes temp decks along") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let f = lib.addFolder(name: "F")!
    let a = lib.addDeck(name: "A", cards: cards(2))!
    let b = lib.addDeck(name: "B", cards: cards(2))!
    _ = lib.addDeck(name: "C", cards: cards(2))!
    lib.recordSession(result: result(deck: lib.deck(id: a)!, wrong: [lib.deck(id: a)!.cards[0].id]), settings: s)
    lib.moveDecks(ids: [a, b], toFolder: f)
    check(lib.decks(inFolder: f).map { $0.name } == ["A", "B"], "A and B in folder")
    check(lib.decks(inFolder: nil).map { $0.name } == ["C"], "C stayed")
}

test("folders: bulk delete removes temp decks and stats") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let a = lib.addDeck(name: "A", cards: cards(2))!
    let b = lib.addDeck(name: "B", cards: cards(2))!
    let c = lib.addDeck(name: "C", cards: cards(2))!
    lib.recordSession(result: result(deck: lib.deck(id: a)!, wrong: [lib.deck(id: a)!.cards[0].id]), settings: s)
    lib.deleteDecks(ids: [a, b])
    check(lib.decks.filter { !$0.isMistakeBox }.map { $0.id } == [c], "only C left")
    check(lib.deckStats[a] == nil && lib.deckStats[b] == nil, "no stats left behind")
}

test("folders: reorder inside a folder leaves other decks in place") {
    let lib = LibraryViewModel()
    let f = lib.addFolder(name: "F")!
    _ = lib.addDeck(name: "x1")
    _ = lib.addDeck(name: "A", folderID: f)
    _ = lib.addDeck(name: "x2")
    _ = lib.addDeck(name: "B", folderID: f)
    _ = lib.addDeck(name: "C", folderID: f)
    lib.reorderDecks(inFolder: f, from: IndexSet(integer: 2), to: 0)   // C to the top
    check(lib.decks(inFolder: f).map { $0.name } == ["C", "A", "B"], "folder order C A B")
    check(lib.decks(inFolder: nil).map { $0.name } == ["x1", "x2"], "unfiled order untouched")
    check(lib.decks.map { $0.sortOrder } == Array(0..<5), "sortOrder renumbered")
}

test("folders: list reorder of folders") {
    let lib = LibraryViewModel()
    for n in ["A", "B", "C"] { lib.addFolder(name: n) }
    lib.moveFolders(from: IndexSet(integer: 0), to: 3)
    check(lib.folders.map { $0.name } == ["B", "C", "A"], "A moved to the end")
}

test("decks: rename leaves the mistakes deck alone; blank rename refused") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let a = lib.addDeck(name: "Old", cards: cards(2))!
    lib.recordSession(result: result(deck: lib.deck(id: a)!, wrong: [lib.deck(id: a)!.cards[0].id]), settings: s)
    lib.renameDeck(id: a, name: "New")
    check(lib.deck(id: a)?.name == "New" && lib.mistakeDecks[0].name == "Mistakes 1", "only the deck renamed")
    lib.renameDeck(id: a, name: "   ")
    check(lib.deck(id: a)?.name == "New", "blank rename ignored")
}

test("decoding: folders saved before colours existed still load") {
    UserDefaults.standard.set(#"[{"name":"Stará","sortOrder":0}]"#.data(using: .utf8), forKey: "ms_folders")
    let lib = LibraryViewModel()
    check(lib.folders.first?.name == "Stará" && lib.folders.first?.colorIndex == 0, "decoded with default colour")
}

test("session on a deck deleted meanwhile still counts toward trial and day") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    lib.recordSession(result: result(deck: Deck(name: "gone", cards: cards(2))), settings: s)
    check(s.settings.tempoProfile.sessions == 1, "trial counted")
    check(lib.todayMinutes > 0, "minutes counted")
}

// MARK: - Sample folder (build 48)

test("samples: one folder, 3 decks, seeded once, not counted as own decks") {
    let lib = LibraryViewModel()
    check(lib.seedSamplesIfNeeded(folderName: "Ukázkové knihovny"), "seeded on first launch")
    check(lib.folders.count == 1 && lib.folders[0].id == SampleLibrary.folderID, "one sample folder")
    check(lib.decks(inFolder: SampleLibrary.folderID).count == 3, "three decks in it")
    check(lib.decks.allSatisfy { $0.cards.count >= 10 }, "each has cards")
    check(lib.customDeckCount == 0, "samples don't use up the free deck")
    check(!lib.seedSamplesIfNeeded(folderName: "x"), "second call does nothing")
    let again = LibraryViewModel()
    check(!again.seedSamplesIfNeeded(folderName: "x") && again.decks.count == 3, "relaunch: kept, not duplicated")
}

test("samples: ids are stable across devices") {
    let a = SampleLibrary.content(folderName: "A"), b = SampleLibrary.content(folderName: "B")
    check(a.decks.map { $0.id } == b.decks.map { $0.id }, "deck ids identical")
    check(a.decks[0].cards.map { $0.id } == b.decks[0].cards.map { $0.id }, "card ids identical")
    check(Set(a.decks.flatMap { $0.cards.map { $0.id } }).count == a.decks.reduce(0) { $0 + $1.cards.count }, "card ids unique")
}

test("samples: survive launch cleanup (unlike the old starter decks)") {
    let lib = LibraryViewModel()
    lib.seedSamplesIfNeeded(folderName: "S")
    let again = LibraryViewModel()
    check(again.decks.count == 3 && again.folders.count == 1, "still there after relaunch")
}

test("samples: deleting the folder is permanent, also against iCloud") {
    let lib = LibraryViewModel()
    lib.seedSamplesIfNeeded(folderName: "S")
    let snapshot = (lib.decks, lib.folders)
    lib.deleteFolder(id: SampleLibrary.folderID)
    check(lib.decks.isEmpty && lib.folders.isEmpty, "gone")
    // Another device still has them and they reach us through iCloud.
    #if !canImport(Darwin)
    UserDefaults.standard.set(true, forKey: "ms_userTouched")
    UserDefaults.standard.set(100.0, forKey: "ms_syncDate")
    let kvs = NSUbiquitousKeyValueStore.default
    kvs.set(try! JSONEncoder().encode(snapshot.0), forKey: "ms_decks")
    kvs.set(try! JSONEncoder().encode(snapshot.1), forKey: "ms_folders")
    kvs.set(200.0, forKey: "ms_syncDate")
    #endif
    UserDefaults.standard.removeObject(forKey: "ms_samplesSeeded")   // even a lost flag must not re-seed
    let again = LibraryViewModel()
    again.seedSamplesIfNeeded(folderName: "S")
    check(again.decks.isEmpty && again.folders.isEmpty, "not back: \(again.decks.map { $0.name })")
}

test("samples: deleting one sample deck keeps the other two") {
    let lib = LibraryViewModel()
    lib.seedSamplesIfNeeded(folderName: "S")
    lib.deleteDeck(id: SampleLibrary.deckID(1))
    let again = LibraryViewModel()
    check(again.decks.count == 2 && !again.decks.contains { $0.id == SampleLibrary.deckID(1) }, "two left")
}

// MARK: - Study batch (build 48)

test("batch: with 5 words at a time only the first 5 appear until one is learned") {
    let d = Deck(name: "B", cards: cards(12))
    let vm = StudyViewModel(deck: d, config: StudyConfig(mode: .show, direction: .frontToBack,
                                                         order: .ascending, sectionSize: 5, requiredCorrect: 3))
    let firstFive = Set(d.cards.prefix(5).map { $0.id })
    var seen = Set<UUID>()
    // Answer wrong a few times: nothing completes, so no new word may join.
    for _ in 0..<12 {
        guard let item = vm.currentItem else { break }
        seen.insert(item.card.id)
        vm.submitShow(knows: false); vm.advanceAfterResult()
    }
    check(seen.isSubset(of: firstFive), "only the first 5 words in play")
    check(seen.count == 5, "all 5 of them take turns, saw \(seen.count)")
    runSession(vm) { _, _ in true }
    check(vm.isSessionFinished && abs(vm.progress - 1) < 0.0001, "all 12 learned in the end")
}

// MARK: - Study setup rules (build 48)

test("setup: normal deck — stored values used, clamped to 5…20 and 1…5") {
    var s = StudySetup(cardCount: 40, storedBatch: 7, storedRequired: 2, storedMode: .typing)
    check(s.batch == 7 && s.required == 2, "7 words, 2×")
    check(s.batchFloor == 5 && s.batchCeiling == 20, "range 5…20")
    s.storedBatch = 3;  check(s.batch == 5, "below minimum → 5")
    s.storedBatch = 99; check(s.batch == 20, "above maximum → 20")
    s.storedRequired = 0; check(s.required == 1, "required floor 1")
    s.storedRequired = 9; check(s.required == 5, "required ceiling 5")
}

test("setup: deck smaller than 20 caps the batch at its size") {
    let s = StudySetup(cardCount: 12, storedBatch: 20, storedRequired: 2, storedMode: .typing)
    check(s.batch == 12 && s.batchCeiling == 12 && !s.isSmallDeck, "12 of 12")
}

test("setup: decks under 5 cards study all of them, nothing adjustable") {
    for n in 1...4 {
        let s = StudySetup(cardCount: n, storedBatch: 7, storedRequired: 2, storedMode: .typing)
        check(s.batch == n && s.batchFloor == n && s.batchCeiling == n && s.isSmallDeck, "\(n) cards → batch \(n)")
    }
    let five = StudySetup(cardCount: 5, storedBatch: 7, storedRequired: 2, storedMode: .typing)
    check(five.batch == 5 && !five.isSmallDeck, "exactly 5 cards → 5")
}

test("setup: quiz falls back to typing under 4 cards without forgetting the choice") {
    let small = StudySetup(cardCount: 3, storedBatch: 7, storedRequired: 2, storedMode: .quiz)
    check(!small.quizAvailable && small.mode == .typing, "3 cards: typing used")
    check(small.storedMode == .quiz, "remembered choice untouched")
    let big = StudySetup(cardCount: 4, storedBatch: 7, storedRequired: 2, storedMode: .quiz)
    check(big.quizAvailable && big.mode == .quiz, "4 cards: quiz")
}

test("setup → session: every deck size and setting finishes with the right answer count") {
    for n in [1, 3, 4, 5, 6, 12, 25] {
        for req in 1...5 {
            for stored in [5, 7, 20] {
                let s = StudySetup(cardCount: n, storedBatch: stored, storedRequired: req, storedMode: .show)
                let d = Deck(name: "S", cards: cards(n))
                let vm = StudyViewModel(deck: d, config: s.config(direction: .random, order: .random))
                let steps = runSession(vm) { _, _ in true }
                check(vm.isSessionFinished && steps == n * req,
                      "n=\(n) req=\(req) batch=\(stored): \(steps) answers, expected \(n * req)")
            }
        }
    }
}

test("setup → session: a mistake resets that word's count") {
    let d = Deck(name: "S", cards: cards(5))
    let vm = StudyViewModel(deck: d, config: StudySetup(cardCount: 5, storedBatch: 5, storedRequired: 2,
                                                       storedMode: .show).config(direction: .frontToBack, order: .ascending))
    // first answer wrong, everything else right → exactly one extra round for that word: 5×2 + 1
    let steps = runSession(vm) { step, _ in step != 0 }
    check(steps == 11, "11 answers, got \(steps)")
}

// MARK: - Pro gate

test("gate: trial → free tier → purchase") {
    var a = AccessPolicy(allAccess: false, isProUnlocked: false, sessionsUsed: 0)
    check(a.inTrial && a.hasPro && a.trialSessionsRemaining == 5, "fresh install = full access, 5 left")
    check(a.canAddDeck(customDeckCount: 10), "trial: unlimited decks")
    check(a.srsActive(enabled: true), "trial: SRS works")
    check(!a.showsProActive, "trial is not shown as purchased")

    a.sessionsUsed = 4; check(a.hasPro && a.trialSessionsRemaining == 1, "4 used: still in trial")
    a.sessionsUsed = 5; check(!a.hasPro && !a.inTrial && a.trialSessionsRemaining == 0, "5 used: trial over")
    check(a.canAddDeck(customDeckCount: 0), "free: first own deck allowed")
    check(!a.canAddDeck(customDeckCount: 1), "free: second own deck gated")
    check(!a.srsActive(enabled: true), "free: SRS off even if toggled on")

    a.isProUnlocked = true
    check(a.hasPro && a.showsProActive && a.canAddDeck(customDeckCount: 500) && a.srsActive(enabled: true), "Pro: everything")
}

test("gate: allAccess override opens everything") {
    let a = AccessPolicy(allAccess: true, isProUnlocked: false, sessionsUsed: 999)
    check(a.hasPro && a.showsProActive && a.canAddDeck(customDeckCount: 99), "override")
}

test("gate: sessions are counted by real study, temp and review included once") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    for _ in 0..<AccessPolicy.trialSessions {
        lib.recordSession(result: result(deck: d), settings: s)
    }
    let a = AccessPolicy(allAccess: false, isProUnlocked: false, sessionsUsed: s.settings.tempoProfile.sessions)
    check(!a.inTrial, "trial ends after exactly \(AccessPolicy.trialSessions) sessions")
}

test("gate: temp decks and starter decks do not count as own decks") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let a = lib.addDeck(name: "A", cards: cards(2))!
    lib.recordSession(result: result(deck: lib.deck(id: a)!, wrong: [lib.deck(id: a)!.cards[0].id]), settings: s)
    check(lib.customDeckCount == 1, "mistakes deck not counted, got \(lib.customDeckCount)")
}

// MARK: - Review log, memory stats, reminder forecast (build 50)

test("log: every answered card is logged with its SRS context") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(3)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    var ev = ReviewLog.shared.load()
    check(ev.count == 3, "3 events, got \(ev.count)")
    check(ev.filter { !$0.correct }.map { $0.cardID } == [d.cards[0].id], "the wrong one")
    check(ev.allSatisfy { !$0.wasDue && $0.intervalBefore == nil && $0.intervalAfter != nil }, "new cards: not due, now scheduled")
    let id = d.cards[1].id
    lib.deckStats[d.id]!.cardStats[id]!.srsDueDate = Date(timeIntervalSinceNow: -60)
    lib.recordSession(result: result(deck: d, answered: [d.cards[1]]), settings: s)
    ev = ReviewLog.shared.load()
    check(ev.count == 4 && ev.last!.wasDue && (ev.last!.intervalBefore ?? 0) >= 3, "due review logged with its gap")
}

test("memory: retention, gap buckets and most-missed words") {
    let now = Date()
    func e(_ ok: Bool, due: Bool, gap: Int?, front: String, daysAgo: Int = 0) -> ReviewEvent {
        ReviewEvent(date: now.addingTimeInterval(Double(-daysAgo) * 86400), cardID: UUID(), deckID: UUID(),
                    front: front, correct: ok, wasDue: due, intervalBefore: gap, intervalAfter: nil, seconds: 3)
    }
    let ev = [e(true, due: true, gap: 3, front: "a"), e(true, due: true, gap: 3, front: "b"),
              e(false, due: true, gap: 3, front: "c"), e(true, due: true, gap: 20, front: "d"),
              e(false, due: false, gap: nil, front: "c"), e(false, due: false, gap: nil, front: "x"),
              e(false, due: true, gap: 40, front: "old", daysAgo: 60)]
    let m = MemoryStats(events: ev, now: now)
    check(m.reviews30 == 4 && m.recalled30 == 3, "30-day retention 3/4")
    check(m.reviewsAll == 5, "all-time includes the old one")
    check(m.buckets.first { $0.label == "3–7" }.map { $0.reviews == 3 && $0.recalled == 2 } ?? false, "3–7 bucket")
    check(m.topMissed.first == MemoryStats.Missed(front: "c", count: 2), "c missed most")
    check(m.daily.count == 30 && m.daily.last == 6, "today's answers counted")
}

test("reminder: forecast counts scheduled cards due by a date, not mistakes") {
    let lib = LibraryViewModel(); let s = SettingsViewModel(); s.srsActive = true
    let d = Deck(name: "P", cards: cards(4)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    check(lib.dueCount(on: Date()) == 0, "nothing due now")
    let in2 = Date(timeIntervalSinceNow: 86400 * 2)
    check(lib.dueCount(on: in2) == 1, "the missed card is due tomorrow, got \(lib.dueCount(on: in2))")
    check(lib.dueCount(on: Date(timeIntervalSinceNow: 86400 * 4)) == 4, "all within 4 days")
}

// MARK: - Import formats (build 50)

test("import: Anki plain-text export with header, HTML and meta columns") {
    let txt = """
    #separator:tab
    #html:true
    #guid column:1
    #notetype column:2
    abc123\tBasic\tthe <b>house</b>\tdům<br>stavení\ttag1
    def456\tBasic\t{{c1::cat}}[sound:cat.mp3]\tkočka&nbsp;\t
    """
    let c = try FileParser.parse(text: txt)
    check(c.count == 2, "2 cards")
    check(c[0].front == "the house" && c[0].back == "dům stavení", "html stripped: \(c[0].front) | \(c[0].back)")
    check(c[1].front == "cat" && c[1].back == "kočka", "cloze + sound + entity: \(c[1].front) | \(c[1].back)")
}

test("import: Quizlet tab export and CSV with quotes") {
    let q = try FileParser.parse(text: "dog\tpes\ncat\tkočka, kocour\n")
    check(q.count == 2 && q[1].back == "kočka, kocour", "quizlet tab")
    let csv = try FileParser.parse(text: "front,back,notes\n\"hello, hi\",\"ahoj \"\"čau\"\"\",x\nbye,nashle,\n")
    check(csv.count == 3 && csv[1].front == "hello, hi" && csv[1].back == "ahoj \"čau\"", "csv quoting: \(csv.map { $0.front })")
    let semi = try FileParser.parse(text: "jablko;apple\nhruška;pear")
    check(semi.count == 2 && semi[1].back == "pear", "excel semicolon csv")
    let multi = try FileParser.parse(text: "\"line one\nline two\",back\nx,y")
    check(multi.count == 2 && multi[0].front == "line one line two", "newline inside quotes")
}

test("import: the classic ' - ' format still wins when most lines use it") {
    let c = try FileParser.parse(text: "# My deck\nhello, hi - ahoj\ncat - kočka")
    check(c.count == 2 && c[0].front == "hello, hi", "comma inside a dash line is not CSV")
}

// MARK: - Batch import (build 51)

func tempDir(_ name: String) -> URL {
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("mnemo-import-\(name)-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
    return u
}

test("batch import: several files at once") {
    let lib = LibraryViewModel()
    let dir = tempDir("files")
    let a = dir.appendingPathComponent("Animals.txt"), b = dir.appendingPathComponent("Food.csv")
    try "dog - pes\ncat - kočka".write(to: a, atomically: true, encoding: .utf8)
    try "apple,jablko\npear,hruška\nplum,švestka".write(to: b, atomically: true, encoding: .utf8)
    let r = lib.importBatch([a, b], singleName: "ignored for many")
    check(r.decks == 2 && r.cards == 5 && r.failed.isEmpty, "2 decks, 5 cards: \(r)")
    check(Set(lib.decks.map { $0.name }) == ["Animals", "Food"], "named after files")
}

test("batch import: a folder becomes a folder, sub-folders their own, junk reported") {
    let lib = LibraryViewModel()
    let root = tempDir("Spanish")
    let sub = root.appendingPathComponent("Verbs"); try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
    try "hola - ahoj".write(to: root.appendingPathComponent("01 Basics.txt"), atomically: true, encoding: .utf8)
    try "no pairs here".write(to: root.appendingPathComponent("02 Broken.txt"), atomically: true, encoding: .utf8)
    try "x".write(to: root.appendingPathComponent("photo.jpg"), atomically: true, encoding: .utf8)
    try "ser - být\ntener - mít".write(to: sub.appendingPathComponent("Irregular.txt"), atomically: true, encoding: .utf8)
    let r = lib.importBatch([root])
    check(r.decks == 2 && r.folders == 2, "2 decks in 2 folders: \(r)")
    check(r.failed == ["02 Broken.txt"], "broken file reported, jpg ignored: \(r.failed)")
    let verbs = lib.folders.first { $0.name == "Verbs" }
    check(verbs != nil && lib.decks(inFolder: verbs!.id).map { $0.name } == ["Irregular"], "sub-folder kept")
}

test("batch import: into an existing folder, respecting the free-tier slots") {
    let lib = LibraryViewModel()
    let f = lib.addFolder(name: "Mine")!
    let dir = tempDir("limit")
    var urls: [URL] = []
    for i in 1...3 {
        let u = dir.appendingPathComponent("d\(i).txt"); try "a\(i) - b\(i)".write(to: u, atomically: true, encoding: .utf8); urls.append(u)
    }
    let r = lib.importBatch([dir], folderID: f, maxNewDecks: 1)
    check(r.decks == 1 && r.skippedForLimit == 2 && r.folders == 0, "1 imported, 2 skipped: \(r)")
    check(lib.decks.allSatisfy { $0.folderID == f }, "into the chosen folder")
}

// MARK: - Languages and help (build 51)

test("languages: five languages, help complete in each") {
    check(AppLanguage.allCases.count == 5, "cs en de es pl")
    for l in AppLanguage.allCases {
        check(l.infoGuides.count == 6 && l.infoTricks.count == 6, "\(l): topic counts")
        check((l.infoGuides + l.infoTricks).allSatisfy { !$0.title.isEmpty && $0.body.count > 80 }, "\(l): bodies filled")
        check(l.notificationMessages.count == 20, "\(l): 20 reminder messages")
    }
    for l in [AppLanguage.de, .pl] {
        check(l.infoTitle != AppLanguage.en.infoTitle && l.libraryAdd != AppLanguage.en.libraryAdd, "\(l) is translated")
    }
    check(AppLanguage.pl.reminderDue(3).contains("3 karty") && AppLanguage.pl.reminderDue(5).contains("5 kart"), "Polish plural")
    check(AppLanguage.cs.reminderDue(2).contains("2 kartičky"), "Czech plural")
}

// MARK: - Example sentences and cards from photos (build 52)

test("note: third part is the example sentence, in every format, and survives export") {
    let d = try FileParser.parse(text: "house - dům - The house is big.\ncat - kočka")
    check(d[0].back == "dům" && d[0].note == "The house is big.", "dash: \(d[0].back) | \(d[0].note)")
    check(d[1].note.isEmpty, "no note")
    let t = try FileParser.parse(text: "dog\tpes\tThe dog barks.")
    check(t[0].note == "The dog barks.", "tab third column")
    let deck = Deck(name: "N", cards: d)
    let again = try FileParser.parse(text: FileParser.export(deck: deck))
    check(again.map { $0.note } == d.map { $0.note } && again.map { $0.back } == d.map { $0.back }, "export round-trip")
    check(Card(front: "house", back: "dům", note: "x").isCorrect("dům"), "note never checked")
}

test("note: kept when a card lands in the mistakes folder; old cards decode without it") {
    let lib = LibraryViewModel(); let s = SettingsViewModel()
    let d = Deck(name: "P", cards: [Card(front: "a", back: "b", note: "ex")] + cards(2)); lib.decks = [d]
    lib.recordSession(result: result(deck: d, wrong: [d.cards[0].id]), settings: s)
    check(lib.mistakeDecks[0].cards[0].note == "ex", "note copied")
    let old = try JSONDecoder().decode(Card.self, from: Data(#"{"front":"a","back":"b"}"#.utf8))
    check(old.note.isEmpty, "missing note decodes to empty")
}

func ocr(_ t: String, x: Double, y: Double, h: Double = 0.02) -> OCRLine { OCRLine(text: t, minX: x, midY: y, height: h) }

test("photo: two columns become pairs, headings stay unpaired") {
    let lines = [ocr("Lesson 3: Animals", x: 0.1, y: 0.05),
                 ocr("pes", x: 0.55, y: 0.201), ocr("dog", x: 0.1, y: 0.2),
                 ocr("1. cat", x: 0.1, y: 0.25), ocr("kočka", x: 0.56, y: 0.252),
                 ocr("horse", x: 0.1, y: 0.30), ocr("kůň", x: 0.55, y: 0.305),
                 ocr("42", x: 0.5, y: 0.95)]
    let r = PhotoCards.pairs(from: lines)
    check(r.cards.map { "\($0.front)=\($0.back)" } == ["dog=pes", "cat=kočka", "horse=kůň"], "pairs: \(r.cards.map { "\($0.front)=\($0.back)" })")
    check(r.unpaired == ["Lesson 3: Animals", "42"], "unpaired: \(r.unpaired)")
}

test("photo: one-line pairs with separators") {
    let r = PhotoCards.pairs(from: [ocr("house - dům", x: 0.1, y: 0.1), ocr("tree = strom", x: 0.1, y: 0.2),
                                    ocr("• car – auto", x: 0.1, y: 0.3)])
    check(r.cards.map { "\($0.front)=\($0.back)" } == ["house=dům", "tree=strom", "car=auto"], "\(r.cards.map { "\($0.front)=\($0.back)" })")
    check(r.unpaired.isEmpty, "nothing left over")
}

// MARK: - Report

print("")
print("Passed checks: \(passed)")
if failed.isEmpty {
    print("ALL GREEN")
} else {
    print("FAILED (\(failed.count)):")
    for f in failed { print("  ✗ \(f)") }
    exit(1)
}
