import Foundation

struct Card: Identifiable, Codable, Equatable, Sendable {
    var id: UUID = UUID()
    var front: String
    var back: String          // raw: "hrnec / kvetinac"
    var createdAt: Date = Date()

    init(id: UUID = UUID(), front: String, back: String, createdAt: Date = Date()) {
        self.id = id
        self.front = front
        self.back = back
        self.createdAt = createdAt
    }

    // Tolerant decoding — see Persistence.swift. front/back are the only fields
    // a card cannot exist without; everything else falls back to a default.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        front     = try c.decode(String.self, forKey: .front)
        back      = try c.decode(String.self, forKey: .back)
        id        = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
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
        let typed = input.trimmingCharacters(in: .whitespaces).lowercased()
        guard !typed.isEmpty else { return false }
        return options.contains { $0.trimmingCharacters(in: .whitespaces).lowercased() == typed }
    }
}
