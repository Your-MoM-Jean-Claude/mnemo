import Foundation

struct Deck: Identifiable, Codable, Sendable {
    var id: UUID = UUID()
    var name: String
    var cards: [Card] = []
    var folderID: UUID?
    var createdAt: Date = Date()
    var lastStudied: Date?
    var isTemporary: Bool = false
    var parentDeckID: UUID?      // set when isTemporary == true
    var sortOrder: Int = 0
    /// Marks the starter decks that builds 41–46 seeded. The app no longer ships
    /// them; `LibraryCleanup` removes any that are still around.
    var isBundled: Bool = false
    /// Number of the "Mistakes" deck (1, 2, …) inside the mistakes folder;
    /// nil for every ordinary deck. Added in build 50.
    var mistakeBoxIndex: Int?

    var isMistakeBox: Bool { mistakeBoxIndex != nil }

    init(id: UUID = UUID(), name: String, cards: [Card] = []) {
        self.id = id
        self.name = name
        self.cards = cards
    }

    // Tolerant decoding — see Persistence.swift. `isBundled` was added in build
    // 41 and, with the synthesized decoder, made every deck saved by an earlier
    // build undecodable. Only `name` is genuinely required now.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name         = try c.decode(String.self, forKey: .name)
        id           = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        cards        = try c.decodeIfPresent([Failable<Card>].self, forKey: .cards)?.compactMap { $0.value } ?? []
        folderID     = try c.decodeIfPresent(UUID.self, forKey: .folderID)
        createdAt    = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        lastStudied  = try c.decodeIfPresent(Date.self, forKey: .lastStudied)
        isTemporary  = try c.decodeIfPresent(Bool.self, forKey: .isTemporary) ?? false
        parentDeckID = try c.decodeIfPresent(UUID.self, forKey: .parentDeckID)
        sortOrder    = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        isBundled    = try c.decodeIfPresent(Bool.self, forKey: .isBundled) ?? false
        mistakeBoxIndex = try c.decodeIfPresent(Int.self, forKey: .mistakeBoxIndex)
    }
}

/// The permanent "Mistakes" folder: every word answered wrong lands in a deck
/// of at most `deckCapacity` cards and stays until the user deletes it.
/// Folder and deck ids are fixed so two devices build the same folder instead
/// of two copies.
enum MistakeBox {
    static let folderID = UUID(uuidString: "6D6E656D-6F00-4000-8000-00000000C0DE")!
    static let deckCapacity = 40
    static let colorIndex = 6          // coral
    static func deckID(_ n: Int) -> UUID {
        UUID(uuidString: String(format: "6D6E656D-6F00-4000-8000-%012d", n))!
    }
    /// Same word = same front and back, ignoring case, accents and spaces.
    static func key(_ c: Card) -> String {
        Card.fold(c.front.trimmingCharacters(in: .whitespaces)) + "\u{1F}" +
        Card.fold(c.back.trimmingCharacters(in: .whitespaces))
    }
}

struct DeckFolder: Identifiable, Codable, Sendable {
    var id: UUID = UUID()
    var name: String
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    /// Index into the folder palette (DesignSystem `FolderPalette`). Added in
    /// build 47; older blobs decode to 0 and older builds ignore the key.
    var colorIndex: Int = 0

    init(id: UUID = UUID(), name: String, sortOrder: Int = 0, colorIndex: Int = 0) {
        self.id = id
        self.name = name
        self.sortOrder = sortOrder
        self.colorIndex = colorIndex
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name       = try c.decode(String.self, forKey: .name)
        id         = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        sortOrder  = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        createdAt  = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        colorIndex = try c.decodeIfPresent(Int.self, forKey: .colorIndex) ?? 0
    }
}
