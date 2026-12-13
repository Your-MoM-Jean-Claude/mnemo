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
                          allowedContentTypes: [UTType.plainText, UTType.text, UTType.utf8PlainText, UTType.data],
                          allowsMultipleSelection: false) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let n = deckName.trimmingCharacters(in: .whitespaces)
                    // Dismiss on the actual outcome. The old check read a stale
                    // `errorMessage` that was never cleared, so after one failed
                    // import the sheet stopped closing on success.
                    if library.importFromURL(url, folderID: folderID, name: n.isEmpty ? nil : n) {
                        dismiss()
                    } else {
                        errorText = library.errorMessage
                        library.clearError()
                    }
                case .failure(let err):
                    errorText = err.localizedDescription
                }
            }
        }
    }
}
