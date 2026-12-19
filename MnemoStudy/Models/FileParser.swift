import Foundation

enum ParseError: LocalizedError {
    case emptyFile
    case noValidPairs
    case invalidFormat(line: Int)
    case tooLarge(limitMB: Int)

    var errorDescription: String? {
        switch self {
        case .emptyFile:            return "The file is empty."
        case .noValidPairs:         return "No valid pairs found. Use format: front - back"
        case .invalidFormat(let l): return "Invalid format on line \(l). Use: front - back"
        case .tooLarge(let mb):     return "That file is too large (limit \(mb) MB)."
        }
    }
}

struct FileParser {
    /// Import ceiling. A .txt of word pairs runs to tens of KB; this only exists
    /// so a multi-megabyte file cannot be read whole into memory.
    static let maxBytes = 4 * 1024 * 1024

    /// Separators accepted between the two sides. " - " is the documented
    /// format; a tab is what Quizlet, Anki and Excel export; the dashes are what
    /// iOS and Word autocorrect turn " - " into. The leftmost one on a line wins.
    static let separators = [" - ", "\t", " – ", " — "]

    static func parse(text: String) throws -> [Card] {
        // A UTF-8 BOM (Notepad, Excel "CSV UTF-8") survived decoding as an
        // invisible U+FEFF glued to the first word, so that card could never be
        // answered correctly.
        let clean = text.replacingOccurrences(of: "\u{FEFF}", with: "")
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        guard !clean.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ParseError.emptyFile }

        let header = AnkiHeader(clean)
        let body = clean.components(separatedBy: "\n")
            .filter { !$0.hasPrefix("#") }
            .joined(separator: "\n")

        let cards: [Card]
        switch header.separator ?? detectFormat(body) {
        case .dash:
            cards = parseDashLines(body)
        case .delimited(let ch):
            cards = parseDelimited(body, delimiter: ch, skipColumns: header.metaColumns,
                                   html: header.html ?? looksLikeHTML(body))
        }
        if cards.isEmpty { throw ParseError.noValidPairs }
        return cards
    }

    enum Format: Equatable { case dash, delimited(Character) }

    /// Which layout a file without an Anki header uses: tab (Quizlet, Anki,
    /// Excel), the documented " - ", or CSV with ; or , — judged by what most
    /// lines contain.
    static func detectFormat(_ body: String) -> Format {
        let lines = body.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else { return .dash }
        func share(_ test: (String) -> Bool) -> Double {
            Double(lines.filter(test).count) / Double(lines.count)
        }
        if share({ $0.contains("\t") }) >= 0.5 { return .delimited("\t") }
        if share({ firstSeparator(in: $0) != nil }) >= 0.5 { return .dash }
        if share({ $0.contains(";") }) >= 0.5 { return .delimited(";") }
        if share({ $0.contains(",") }) >= 0.5 { return .delimited(",") }
        return .dash
    }

    private static func parseDashLines(_ body: String) -> [Card] {
        var cards: [Card] = []
        for raw in body.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            guard let range = firstSeparator(in: line) else { continue }
            let front = String(line[line.startIndex..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
            let back  = String(line[range.upperBound...]).trimmingCharacters(in: .whitespaces)
            guard !front.isEmpty, !back.isEmpty else { continue }
            cards.append(Card(front: front, back: back))
        }
        return cards
    }

    /// CSV/TSV with quoted fields ("a, b" and "" inside quotes, newlines
    /// inside quotes). The first two content columns become front and back;
    /// further columns (tags, notes) are ignored.
    private static func parseDelimited(_ body: String, delimiter: Character,
                                       skipColumns: Set<Int>, html: Bool) -> [Card] {
        var cards: [Card] = []
        for row in splitRows(body, delimiter: delimiter) {
            let fields = row.enumerated()
                .filter { !skipColumns.contains($0.offset + 1) }
                .map { html ? stripHTML($0.element) : $0.element }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            guard fields.count >= 2 else { continue }
            cards.append(Card(front: oneLine(fields[0]), back: oneLine(fields[1])))
        }
        return cards
    }

    static func splitRows(_ text: String, delimiter: Character) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var atFieldStart = true
        var chars = Array(text)
        chars.append("\n")
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if inQuotes {
                if c == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" { field.append("\""); i += 1 }
                    else { inQuotes = false }
                } else { field.append(c) }
            } else if c == "\"" && atFieldStart {
                inQuotes = true
            } else if c == delimiter {
                row.append(field); field = ""; atFieldStart = true; i += 1; continue
            } else if c == "\n" {
                row.append(field); field = ""
                if row.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) { rows.append(row) }
                row = []; atFieldStart = true; i += 1; continue
            } else {
                field.append(c)
            }
            atFieldStart = false
            i += 1
        }
        return rows
    }

    /// Anki's own markup: <br>, <div>, &nbsp;, [sound:…], {{c1::cloze}}.
    static func stripHTML(_ s: String) -> String {
        var t = s
        for br in ["<br>", "<br/>", "<br />", "</div>", "</p>"] {
            t = t.replacingOccurrences(of: br, with: " ", options: .caseInsensitive)
        }
        t = t.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "\\[sound:[^\\]]*\\]", with: "", options: .regularExpression)
        t = t.replacingOccurrences(of: "\\{\\{c\\d+::([^:}]*)(::[^}]*)?\\}\\}", with: "$1", options: .regularExpression)
        let entities = ["&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&apos;": "'"]
        for (k, v) in entities { t = t.replacingOccurrences(of: k, with: v) }
        return t
    }

    private static func looksLikeHTML(_ s: String) -> Bool {
        s.range(of: "<(br|div|p|span|b|i)[ />]", options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func oneLine(_ s: String) -> String {
        s.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// Header lines Anki writes into "Notes in Plain Text" exports:
    /// #separator:tab, #html:true, #guid column:1, #notetype column:2, …
    struct AnkiHeader {
        var separator: Format?
        var html: Bool?
        var metaColumns: Set<Int> = []

        init(_ text: String) {
            for line in text.components(separatedBy: "\n") where line.hasPrefix("#") {
                let l = line.dropFirst().lowercased()
                guard let colon = l.firstIndex(of: ":") else { continue }
                let key = l[..<colon].trimmingCharacters(in: .whitespaces)
                let val = l[l.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                switch key {
                case "separator":
                    switch val {
                    case "tab": separator = .delimited("\t")
                    case "comma": separator = .delimited(",")
                    case "semicolon": separator = .delimited(";")
                    case "pipe": separator = .delimited("|")
                    case "space": separator = .delimited(" ")
                    default: if let c = val.first, val.count == 1 { separator = .delimited(c) }
                    }
                case "html": html = (val == "true")
                case "guid column", "notetype column", "deck column", "tags column":
                    if let n = Int(val) { metaColumns.insert(n) }
                default: break
                }
            }
        }
    }

    private static func firstSeparator(in line: String) -> Range<String.Index>? {
        separators
            .compactMap { line.range(of: $0) }
            .min { $0.lowerBound < $1.lowerBound }
    }

    static func parse(url: URL) throws -> [Card] {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        var coordinatorError: NSError?
        var parseResult: Result<[Card], Error> = .failure(ParseError.emptyFile)

        NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: &coordinatorError) { coordURL in
            do {
                if let size = try? coordURL.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                   size > FileParser.maxBytes {
                    parseResult = .failure(ParseError.tooLarge(limitMB: FileParser.maxBytes / (1024 * 1024)))
                    return
                }
                let data = try Data(contentsOf: coordURL, options: .mappedIfSafe)
                guard data.count <= FileParser.maxBytes else {
                    parseResult = .failure(ParseError.tooLarge(limitMB: FileParser.maxBytes / (1024 * 1024)))
                    return
                }
                let text = String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .isoLatin1)
                    ?? String(data: data, encoding: .windowsCP1252)
                    ?? ""
                parseResult = .success(try parse(text: text))
            } catch {
                parseResult = .failure(error)
            }
        }

        if let e = coordinatorError { throw e }
        switch parseResult {
        case .success(let cards): return cards
        case .failure(let error): throw error
        }
    }

    static func export(deck: Deck) -> String {
        "# \(deck.name)\n" + deck.cards.map { "\($0.front) - \($0.back)" }.joined(separator: "\n")
    }
}
