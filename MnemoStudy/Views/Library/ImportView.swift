import SwiftUI
import UniformTypeIdentifiers

struct ImportView: View {
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) var dismiss

    /// Folder the imported deck goes into.
    var folderID: UUID? = nil

    @State private var showFilePicker = false
    @State private var deckName       = ""
    @State private var errorText: String?
    @State private var reportText: String?

    var lang: AppLanguage { settings.language }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBg()

                VStack(spacing: 20) {
                    // Format info card
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "doc.text").foregroundStyle(Color.mnemoGreen)
                            Text(lang.importSupported)
                                .font(.subheadline).foregroundStyle(.white)
                        }
                        Text("word - translation / alternative")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(Color.mnemoGold)
                        Text("word<TAB>translation  ·  Quizlet / Anki / Excel")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .glassCard()
                    .padding(.horizontal)

                    // Optional custom name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(lang.editorDeckName) — \(lang.commonOptional)")
                            .font(.caption).foregroundStyle(.secondary)
                        TextField(lang.editorDeckName, text: $deckName)
                            .textFieldStyle(.plain).padding(14)
                            .background(Color.mnemoSurface, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal)

                    PrimaryButton(title: lang.importChooseFile, icon: "doc.badge.plus") {
                        showFilePicker = true
                    }
                    .padding(.horizontal)

                    Text(lang.importMultiHint)
                        .font(.caption).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)

                    if let reportText {
                        Text(reportText)
                            .font(.subheadline).foregroundStyle(Color.mnemoGreenBright)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Shown here, inside the sheet: the library's own alert sits
                    // under this sheet and could never appear while it was open.
                    if let errorText {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                            Text(errorText).font(.subheadline).foregroundStyle(.red)
                        }
                        .padding(.horizontal)
                    }

                    Spacer()
                }
                .padding(.top, 24)
            }
            .navigationTitle(lang.importTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.editorCancel) { dismiss() }.foregroundStyle(.secondary)
                }
            }
            .fileImporter(isPresented: $showFilePicker,
                          allowedContentTypes: [UTType.folder, UTType.plainText, UTType.text, UTType.utf8PlainText,
                                                UTType.commaSeparatedText, UTType.tabSeparatedText, UTType.data],
                          allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    guard !urls.isEmpty else { return }
                    let n = deckName.trimmingCharacters(in: .whitespaces)
                    let slots = settings.hasPro ? Int.max
                        : max(0, AccessPolicy.freeCustomDecks - library.customDeckCount)
                    let r = library.importBatch(urls, folderID: folderID,
                                                singleName: n.isEmpty ? nil : n, maxNewDecks: slots)
                    errorText = nil; reportText = nil
                    if r.decks > 0 && r.failed.isEmpty && r.skippedForLimit == 0 {
                        dismiss()
                        return
                    }
                    if r.decks > 0 { reportText = lang.importReport(decks: r.decks, cards: r.cards) }
                    var problems: [String] = []
                    if !r.failed.isEmpty { problems.append(lang.importFailed(r.failed)) }
                    if r.skippedForLimit > 0 { problems.append(lang.importLimit(r.skippedForLimit)) }
                    if r.decks == 0 && problems.isEmpty { problems.append(lang.importNothing) }
                    errorText = problems.isEmpty ? nil : problems.joined(separator: "\n")
                case .failure(let err):
                    errorText = err.localizedDescription
                }
            }
        }
    }
}
