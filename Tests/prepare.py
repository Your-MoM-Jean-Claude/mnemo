"""Copies the app sources the test harness can compile into a build folder.

The harness runs with plain `swiftc` — on Windows (no Apple SDK) and on the
macOS CI runner alike. Anything that needs SwiftUI/UIKit/StoreKit stays out.
LibraryViewModel is included, with the handful of Apple-only bits rewritten:
  * `import Combine`           -> removed (Shims.swift supplies ObservableObject/@Published)
  * `@objc`                    -> removed (no Objective-C runtime on Windows)
  * the iCloud observer block  -> removed (tests drive sync by hand)
FileParser.parse(url:) uses NSFileCoordinator, which Windows Foundation lacks,
so that one function is cut out.

usage: python prepare.py <repo root> <build dir>
"""
import os
import re
import sys

repo, out = sys.argv[1], sys.argv[2]
src = os.path.join(repo, "MnemoStudy")
os.makedirs(out, exist_ok=True)

FILES = [
    "Models/Card.swift",
    "Models/Deck.swift",
    "Models/StudyModels.swift",
    "Models/SRSEngine.swift",
    "Models/AppSettings.swift",
    "Models/Strings.swift",
    "Models/Persistence.swift",
    "Models/LibraryMerge.swift",
    "Models/FileParser.swift",
    "Models/AccessPolicy.swift",
    "Models/LibraryCleanup.swift",
    "ViewModels/StudyViewModel.swift",
    "ViewModels/LibraryViewModel.swift",
]


def strip_function(text, signature):
    """Remove a whole `static func ...` body starting at `signature`."""
    start = text.find(signature)
    if start < 0:
        return text
    i = text.index("{", start)
    depth = 0
    while True:
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[:start] + text[i + 1:]
        i += 1


def strip_call(text, head):
    """Remove `head ... )` with balanced parentheses."""
    start = text.find(head)
    i = start + len(head)
    depth = 1
    while depth:
        if text[i] == "(":
            depth += 1
        elif text[i] == ")":
            depth -= 1
        i += 1
    return text[:start] + text[i:]


for rel in FILES:
    path = os.path.join(src, rel)
    if not os.path.exists(path):
        continue  # optional files (added in later builds)
    with open(path, encoding="utf-8") as f:
        text = f.read()

    text = text.replace("import Combine\n", "")
    text = re.sub(r"@objc\s+", "", text)
    # NotificationCenter.default.addObserver( ... #selector(...) ... )
    while "NotificationCenter.default.addObserver(" in text:
        text = strip_call(text, "NotificationCenter.default.addObserver(")
    if rel.endswith("FileParser.swift"):
        text = strip_function(text, "static func parse(url: URL)")
        text = text.replace("struct FileParser {", """struct FileParser {
    // test build: NSFileCoordinator is unavailable off Apple platforms
    static func parse(url: URL) throws -> [Card] {
        try parse(text: String(contentsOf: url, encoding: .utf8))
    }
""", 1)

    with open(os.path.join(out, os.path.basename(rel)), "w", encoding="utf-8") as f:
        f.write(text)

print("prepared", len(os.listdir(out)), "files in", out)
