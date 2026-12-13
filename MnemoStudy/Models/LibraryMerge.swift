import Foundation

/// Per-day rollup used by the streak counter and the weekly chart, so neither
/// has to walk the whole session history on every SwiftUI render.
///
/// Lives here rather than next to the view model so the merge below stays
/// Foundation-only and can be exercised by the regression harness.
struct DayStat: Codable {
    var sessions: Int = 0
    var minutes: Double = 0

    init() {}
    init(sessions: Int, minutes: Double) {
        self.sessions = sessions
        self.minutes  = minutes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sessions = try c.decodeIfPresent(Int.self, forKey: .sessions) ?? 0
        minutes  = try c.decodeIfPresent(Double.self, forKey: .minutes) ?? 0
    }
}

/// Everything one store holds — the local copy or the iCloud copy.
struct LibrarySnapshot {
    var decks: [Deck] = []
    var folders: [DeckFolder] = []
    var stats: [UUID: DeckStats] = [:]
    var days: [String: DayStat] = [:]

    init(decks: [Deck] = [], folders: [DeckFolder] = [],
         stats: [UUID: DeckStats] = [:], days: [String: DayStat] = [:]) {
        self.decks   = decks
        self.folders = folders
        self.stats   = stats
        self.days    = days
    }
}

/// Housekeeping applied to every snapshot that is loaded or arrives from iCloud.
///
/// * Starter decks (`isBundled`, seeded by builds 41–46) are removed. They came
///   back after deletion because another device or the iCloud copy still held
///   them and the merge adopts decks it has not seen. Filtering every snapshot,
///   not just the local one, is what stops that. A starter deck the user added
///   cards of their own to is kept and becomes an ordinary deck.
/// * The folders those decks lived in go too, if nothing else is in them.
/// * "Wrong answers" decks without a live parent are dropped — including the
///   hidden temp-of-temp decks that studying a temp deck used to create.
/// * Stats of decks that no longer exist are dropped.
/// One small folder of sample decks, offered once per Apple ID (build 48).
///
/// Ids are fixed, so the same sample deck on two devices is one deck to the
/// iCloud merge, not two. Deleting a sample deck or the folder records a
/// tombstone (synced), and `LibraryCleanup` drops tombstoned samples from every
/// snapshot — otherwise another device still holding them would bring them
/// back, which is exactly the complaint about the old starter decks.
enum SampleLibrary {
    static let folderID = UUID(uuidString: "5A3D1E00-0000-4000-8000-0000000000F0")!

    struct Source { let index: Int; let name: String; let text: String }

    static let sources: [Source] = [
        Source(index: 1, name: "Angličtina · pozdravy", text: """
        ahoj / čau - hi / hello
        sbohem - bye / goodbye
        měj se - take care
        díky / děkuji - thanks / thank you
        prosím - please
        promiň - sorry
        promiňte / s dovolením - excuse me
        žádný problém - no problem
        není zač - you're welcome
        jasně - sure
        dobře - okay
        samozřejmě - of course
        přesně - exactly
        možná - maybe
        pravděpodobně - probably
        """),
        Source(index: 2, name: "Angličtina · fráze", text: """
        Co je nového? - what's up?
        Jak se máš? - how's it going?
        Dlouho jsme se neviděli - long time no see
        Nevadí - never mind
        Vážně? - for real?
        No tak! - come on!
        Moment - hang on / hold on
        To je super - that's cool
        Moje chyba - my bad
        Abych byl upřímný - to be honest
        Aspoň - at least
        Mimochodem - by the way
        Jen do toho - go ahead
        """),
        Source(index: 3, name: "Español → English", text: """
        hola - hi / hello
        adiós - bye / goodbye
        gracias - thanks / thank you
        por favor - please
        lo siento - sorry
        de nada - you're welcome
        claro - sure
        está bien - alright
        por supuesto - of course
        quizás / tal vez - maybe
        """),
    ]

    static func deckID(_ i: Int) -> UUID {
        UUID(uuidString: String(format: "5A3D1E00-0000-4000-8000-%012lX", i))!
    }
    static func cardID(deck i: Int, card j: Int) -> UUID {
        UUID(uuidString: String(format: "5A3D1E00-0000-4000-8001-%04lX%08lX", i, j))!
    }
    static var deckIDs: Set<UUID> { Set(sources.map { deckID($0.index) }) }
    static var allIDs: Set<UUID> { deckIDs.union([folderID]) }

    static func content(folderName: String, colorIndex: Int = 0) -> (folder: DeckFolder, decks: [Deck]) {
        let folder = DeckFolder(id: folderID, name: folderName, sortOrder: 0, colorIndex: colorIndex)
        let decks: [Deck] = sources.map { s in
            let parsed = (try? FileParser.parse(text: s.text)) ?? []
            let cards = parsed.enumerated().map { j, c in
                Card(id: cardID(deck: s.index, card: j), front: c.front, back: c.back)
            }
            var d = Deck(id: deckID(s.index), name: s.name, cards: cards)
            d.folderID  = folderID
            d.isBundled = true          // not counted against the free deck limit
            d.sortOrder = s.index
            return d
        }
        return (folder, decks)
    }
}

enum LibraryCleanup {
    static let starterFolderNames: Set<String> = ["CZ → AJ", "ES → AJ", "FR → AJ", "DE → AJ", "ZH → AJ"]

    /// A card added more than this long after its deck was created is the
    /// user's own; the seed created all of a deck's cards at once.
    static let ownCardGrace: TimeInterval = 120

    static func clean(_ snap: LibrarySnapshot,
                      sampleTombstones: Set<UUID> = []) -> (snapshot: LibrarySnapshot, changed: Bool) {
        var s = snap

        // 0. sample decks / folder the user deleted
        s.decks.removeAll { sampleTombstones.contains($0.id) }
        s.folders.removeAll { sampleTombstones.contains($0.id) }

        // 1. legacy starter decks (build 41–46). The new sample decks are also
        //    flagged isBundled but carry fixed ids and are left alone.
        let samples = SampleLibrary.deckIDs
        var kept: [Deck] = []
        for var d in s.decks {
            guard d.isBundled, !samples.contains(d.id) else { kept.append(d); continue }
            let hasOwnCards = d.cards.contains { $0.createdAt.timeIntervalSince(d.createdAt) > ownCardGrace }
            if hasOwnCards {
                d.isBundled = false
                kept.append(d)
            }
        }
        s.decks = kept

        // 2. temp decks whose parent is gone or is itself a temp deck
        let realIDs = Set(s.decks.filter { !$0.isTemporary }.map { $0.id })
        s.decks.removeAll { $0.isTemporary && !($0.parentDeckID.map(realIDs.contains) ?? false) }

        // 3. empty starter folders
        let usedFolders = Set(s.decks.compactMap { $0.folderID })
        s.folders.removeAll { starterFolderNames.contains($0.name) && !usedFolders.contains($0.id) }

        // 4. decks pointing at a folder that does not exist become unfiled
        let folderIDs = Set(s.folders.map { $0.id })
        for i in s.decks.indices {
            if let f = s.decks[i].folderID, !folderIDs.contains(f) { s.decks[i].folderID = nil }
        }

        // 5. orphan stats
        let allIDs = Set(s.decks.map { $0.id })
        s.stats = s.stats.filter { allIDs.contains($0.key) }

        let changed = s.decks.count != snap.decks.count
            || s.folders.count != snap.folders.count
            || s.stats.count != snap.stats.count
            || zip(s.decks, snap.decks).contains { $0.isBundled != $1.isBundled || $0.folderID != $1.folderID }
        return (s, changed)
    }
}

enum LibraryMerge {
    /// `incoming` is the copy that won on timestamp, so it decides the content of
    /// everything both sides know about. What it must not decide is that content
    /// it has never seen should cease to exist.
    ///
    /// Two devices edited offline is not an exotic case, and the copy that
    /// synced second used to have its entire offline session replaced by the
    /// other one. The price of keeping unknown local content is that deleting a
    /// deck on one device can be undone by another device that still holds it
    /// and has not synced since. A deck coming back is recoverable; a library
    /// being deleted is not.
    static func adopting(_ incoming: LibrarySnapshot, into local: LibrarySnapshot) -> LibrarySnapshot {
        var merged = incoming

        let known     = Set(incoming.decks.map { $0.id })
        let localOnly = local.decks.filter { !known.contains($0.id) }
        merged.decks.append(contentsOf: localOnly)

        // The folders those decks live in have to come along, or they resurface
        // as loose decks at the top level.
        let knownFolders = Set(incoming.folders.map { $0.id })
        let needed       = Set(localOnly.compactMap { $0.folderID })
        merged.folders.append(contentsOf: local.folders.filter {
            !knownFolders.contains($0.id) && needed.contains($0.id)
        })

        for d in localOnly where merged.stats[d.id] == nil {
            if let s = local.stats[d.id] { merged.stats[d.id] = s }
        }

        // Day rollups are plain counters and neither side knows the other's
        // total for a day both devices worked on. Keeping the larger count is a
        // heuristic — it protects the streak without inventing sessions that
        // never happened.
        for (key, mine) in local.days {
            guard let theirs = merged.days[key] else { merged.days[key] = mine; continue }
            if mine.sessions > theirs.sessions { merged.days[key] = mine }
        }

        return merged
    }
}
