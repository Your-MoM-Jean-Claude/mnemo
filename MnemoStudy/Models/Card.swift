import Foundation

struct Card: Identifiable, Codable, Equatable, Sendable {
    var id: UUID = UUID()
    var front: String
    var back: String          // raw: "hrnec / kvetinac"
    var createdAt: Date = Date()
    /// Optional example sentence or note, shown after the answer. Never
    /// checked. Third column of an import ("house - dům - The house is big").
    var note: String = ""

    init(id: UUID = UUID(), front: String, back: String, createdAt: Date = Date(), note: String = "") {
        self.id = id
        self.front = front
        self.back = back
        self.createdAt = createdAt
        self.note = note
    }

    // Tolerant decoding — see Persistence.swift. front/back are the only fields
    // a card cannot exist without; everything else falls back to a default.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        front     = try c.decode(String.self, forKey: .front)
        back      = try c.decode(String.self, forKey: .back)
        id        = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        note      = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }

    var backAlternatives: [String] { Card.alternatives(of: back) }
    var frontAlternatives: [String] { Card.alternatives(of: front) }

    static func alternatives(of side: String) -> [String] {
        side.components(separatedBy: "/")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    /// Typed answer against the back side.
    func isCorrect(_ input: String) -> Bool {
        Card.matches(input, Card.alternatives(of: back))
    }

    /// Typed answer against the front side (reverse direction). This used to
    /// compare with the raw front, so a front written as "cup / mug" accepted
    /// neither word.
    func isCorrectFront(_ input: String) -> Bool {
        Card.matches(input, Card.alternatives(of: front) + [front])
    }

    private static func matches(_ input: String, _ options: [String]) -> Bool {
        match(input, options, accentTolerant: false) == .exact
    }

    /// Checks a typed answer. `reversed` = the user is answering the front side.
    func check(_ input: String, reversed: Bool, accentTolerant: Bool) -> AnswerMatch {
        let options = reversed ? Card.alternatives(of: front) + [front] : Card.alternatives(of: back)
        return Card.match(input, options, accentTolerant: accentTolerant)
    }

    static func match(_ input: String, _ options: [String], accentTolerant: Bool) -> AnswerMatch {
        let typed = input.trimmingCharacters(in: .whitespaces).lowercased()
        guard !typed.isEmpty else { return .wrong }
        let clean = options.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        if clean.contains(typed) { return .exact }
        if accentTolerant {
            let folded = fold(typed)
            if clean.contains(where: { fold($0) == folded }) { return .accentSlip }
        }
        // One slip of the finger on a longer word: a letter missing, extra,
        // wrong or two letters swapped. Short words are left out — one letter
        // there is usually a different word.
        let norm: (String) -> String = accentTolerant ? fold : { $0 }
        let t = norm(typed)
        let near = clean.contains { opt in
            let o = norm(opt)
            return o.count >= typoMinLength && editDistanceIsOne(t, o)
        }
        return near ? .typo : .wrong
    }

    static let typoMinLength = 4

    /// True when `a` and `b` differ by exactly one insertion, deletion,
    /// substitution or swap of two neighbouring characters.
    static func editDistanceIsOne(_ a: String, _ b: String) -> Bool {
        let x = Array(a), y = Array(b)
        if x == y || abs(x.count - y.count) > 1 { return false }
        if x.count == y.count {
            let diff = x.indices.filter { x[$0] != y[$0] }
            if diff.count == 1 { return true }
            if diff.count == 2, diff[1] == diff[0] + 1,
               x[diff[0]] == y[diff[1]], x[diff[1]] == y[diff[0]] { return true }
            return false
        }
        let (long, short) = x.count > y.count ? (x, y) : (y, x)
        var i = 0
        while i < short.count && long[i] == short[i] { i += 1 }
        return Array(long[(i + 1)...]) == Array(short[i...])
    }

    /// Lower-case, accents removed: "Květináč" → "kvetinac".
    static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }
}

/// Result of checking a typed answer.
enum AnswerMatch: Equatable {
    case exact
    case accentSlip     // right word, wrong or missing accents — counted as correct
    case typo           // one letter off — shown as "almost", counted as a mistake
    case wrong

    var isCorrect: Bool { self == .exact || self == .accentSlip }
}
