import SwiftUI
import UniformTypeIdentifiers
import PhotosUI
import Vision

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

// MARK: - Cards from a photo


/// Photograph (or pick) a vocabulary list, let the phone read the text, check
/// the pairs, save them as a deck. Text recognition runs on the device.
struct PhotoCardsView: View {
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) var dismiss

    var folderID: UUID? = nil

    @State private var picked: [PhotosPickerItem] = []
    @State private var showCamera = false
    @State private var working = false
    @State private var scanned = false
    @State private var cards: [Card] = []
    @State private var unpaired: [String] = []
    @State private var deckName = ""

    var lang: AppLanguage { settings.language }

    private var validCards: [Card] {
        cards.filter { !$0.front.trimmingCharacters(in: .whitespaces).isEmpty &&
                       !$0.back.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBg()
                if working {
                    VStack(spacing: 14) {
                        ProgressView().tint(Color.mnemoGreen)
                        Text(lang.photoWorking).foregroundStyle(.secondary)
                    }
                } else if !scanned {
                    intro
                } else {
                    review
                }
            }
            .navigationTitle(lang.photoTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.editorCancel) { dismiss() }.foregroundStyle(.secondary)
                }
                if scanned {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(lang.editorSave) { save() }
                            .foregroundStyle(Color.mnemoGreen)
                            .disabled(validCards.isEmpty)
                    }
                }
            }
            .onChange(of: picked) { items in
                guard !items.isEmpty else { return }
                Task { await load(items) }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in Task { await process([image]) } }
                    .ignoresSafeArea()
            }
        }
    }

    // Step 1: where the photo comes from
    private var intro: some View {
        VStack(spacing: 18) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 52)).foregroundStyle(Color.mnemoGreen)
            Text(lang.photoIntro)
                .font(.subheadline).foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
            sources
            Spacer()
        }
        .padding(.top, 40)
    }

    private var sources: some View {
        VStack(spacing: 10) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                PrimaryButton(title: lang.photoCamera, icon: "camera.fill") { showCamera = true }
            }
            PhotosPicker(selection: $picked, maxSelectionCount: 10, matching: .images) {
                Label(lang.photoPick, systemImage: "photo.on.rectangle")
                    .font(.headline).foregroundStyle(Color.mnemoGreen)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color.mnemoGreen.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .padding(.horizontal, 24)
    }

    // Step 2: check and fix what was read
    private var review: some View {
        List {
            Section {
                TextField(lang.editorDeckName, text: $deckName)
                    .foregroundStyle(.white)
                    .listRowBackground(Color.mnemoSurface)
            }
            Section {
                ForEach($cards) { $card in
                    VStack(alignment: .leading, spacing: 6) {
                        TextField(lang.editorFront, text: $card.front)
                            .font(.body.weight(.semibold)).foregroundStyle(.white)
                        TextField(lang.editorBack, text: $card.back)
                            .foregroundStyle(Color.mnemoGold)
                    }
                    .listRowBackground(Color.mnemoSurface)
                }
                .onDelete { cards.remove(atOffsets: $0) }
                Button {
                    for i in cards.indices { (cards[i].front, cards[i].back) = (cards[i].back, cards[i].front) }
                } label: {
                    Label(lang.photoSwap, systemImage: "arrow.left.arrow.right")
                        .foregroundStyle(Color.mnemoGreenBright)
                }
                .listRowBackground(Color.mnemoSurface)
            } header: {
                Text("\(validCards.count) \(lang.libraryCards)").foregroundStyle(.secondary)
            } footer: {
                if cards.isEmpty { Text(lang.photoNone).foregroundStyle(.secondary) }
            }
            if !unpaired.isEmpty {
                Section {
                    ForEach(Array(unpaired.enumerated()), id: \.offset) { i, line in
                        Button {
                            cards.append(Card(front: line, back: ""))
                            unpaired.remove(at: i)
                        } label: {
                            HStack {
                                Text(line).foregroundStyle(.white.opacity(0.8)).lineLimit(2)
                                Spacer()
                                Image(systemName: "plus.circle").foregroundStyle(Color.mnemoGreen)
                            }
                        }
                        .listRowBackground(Color.mnemoSurface)
                    }
                } header: {
                    Text(lang.photoUnpaired).foregroundStyle(.secondary)
                }
            }
            Section {
                PhotosPicker(selection: $picked, maxSelectionCount: 10, matching: .images) {
                    Label(lang.photoAddMore, systemImage: "plus.viewfinder").foregroundStyle(Color.mnemoGreen)
                }
                .listRowBackground(Color.mnemoSurface)
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showCamera = true } label: {
                        Label(lang.photoCamera, systemImage: "camera").foregroundStyle(Color.mnemoGreen)
                    }
                    .listRowBackground(Color.mnemoSurface)
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private func load(_ items: [PhotosPickerItem]) async {
        working = true
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                images.append(img)
            }
        }
        picked = []
        await process(images)
    }

    private func process(_ images: [UIImage]) async {
        working = true
        let found = await Task.detached(priority: .userInitiated) { () -> ([Card], [String]) in
            var c: [Card] = []; var u: [String] = []
            for img in images {
                let r = PhotoCards.pairs(from: TextRecognizer.lines(in: img))
                c += r.cards; u += r.unpaired
            }
            return (c, u)
        }.value
        cards += found.0
        unpaired += found.1
        if deckName.isEmpty { deckName = lang.photoDefaultName }
        scanned = true
        working = false
    }

    private func save() {
        let clean = validCards.map { c -> Card in
            var x = c
            x.front = x.front.trimmingCharacters(in: .whitespaces)
            x.back = x.back.trimmingCharacters(in: .whitespaces)
            return x
        }
        let name = deckName.trimmingCharacters(in: .whitespaces)
        if library.addDeck(name: name.isEmpty ? lang.photoDefaultName : name, folderID: folderID, cards: clean) != nil {
            dismiss()
        }
    }
}

/// On-device text recognition (Vision). Returns lines with top-left based
/// positions for `PhotoCards.pairs`.
enum TextRecognizer {
    static func lines(in image: UIImage) -> [OCRLine] {
        guard let cg = image.cgImage else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Language correction "fixes" foreign words into English ones.
        request.usesLanguageCorrection = false
        request.automaticallyDetectsLanguage = true
        let handler = VNImageRequestHandler(cgImage: cg, orientation: image.visionOrientation, options: [:])
        try? handler.perform([request])
        return (request.results ?? []).compactMap { obs in
            guard let text = obs.topCandidates(1).first?.string else { return nil }
            let b = obs.boundingBox
            return OCRLine(text: text, minX: Double(b.minX), midY: Double(1 - b.midY), height: Double(b.height))
        }
    }
}

private extension UIImage {
    var visionOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}

/// The system camera, for one photo.
struct CameraPicker: UIViewControllerRepresentable {
    var onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImage(img) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
