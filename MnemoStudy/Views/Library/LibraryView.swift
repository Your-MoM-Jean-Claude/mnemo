import SwiftUI

// MARK: - Router
//
// Everything a deck or folder row can ask for (study, edit, move, delete, new
// deck here, import here, paywall) goes through one router, so the library
// root and a folder screen offer exactly the same actions without duplicating
// a dozen sheets and dialogs.

struct FolderTarget: Identifiable { let id = UUID(); let folderID: UUID? }
struct MoveRequest: Identifiable { let id = UUID(); let deckIDs: Set<UUID> }

final class LibraryRouter: ObservableObject {
    @Published var studyDeck: Deck?
    @Published var editingDeck: Deck?
    @Published var editingCardsDeck: Deck?
    @Published var deckToDelete: Deck?
    @Published var newDeckIn: FolderTarget?
    @Published var importIn: FolderTarget?
    @Published var photoIn: FolderTarget?
    @Published var moving: MoveRequest?
    @Published var folderToRename: DeckFolder?
    @Published var folderToDelete: DeckFolder?
    @Published var showNewFolder = false
    @Published var showPaywall = false
    @Published var showEmptyDeckAlert = false
}

struct LibraryActions {
    let library: LibraryViewModel
    let settings: SettingsViewModel
    let router: LibraryRouter

    func open(_ deck: Deck) {
        if deck.cards.isEmpty { router.showEmptyDeckAlert = true } else { router.studyDeck = deck }
    }

    /// Adding is the one thing the free tier limits. Every entry point — the +
    /// menu, a folder's menu, the empty state — goes through here.
    private var mayAdd: Bool {
        if settings.canAddDeck(customDeckCount: library.customDeckCount) { return true }
        router.showPaywall = true
        return false
    }

    func newDeck(in folderID: UUID?) { if mayAdd { router.newDeckIn = FolderTarget(folderID: folderID) } }
    func importFile(into folderID: UUID?) { if mayAdd { router.importIn = FolderTarget(folderID: folderID) } }
    func fromPhoto(into folderID: UUID?) { if mayAdd { router.photoIn = FolderTarget(folderID: folderID) } }
    func move(_ ids: Set<UUID>) { if !ids.isEmpty { router.moving = MoveRequest(deckIDs: ids) } }
}

// MARK: - Library root

struct LibraryView: View {
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @StateObject private var router = LibraryRouter()

    @State private var path: [UUID] = []
    @State private var searchText = ""
    @State private var editMode: EditMode = .inactive
    @State private var selection = Set<UUID>()
    @State private var confirmBulkDelete = false
    @State private var reviewSession: ReviewSession?

    var lang: AppLanguage { settings.language }
    private var actions: LibraryActions { LibraryActions(library: library, settings: settings, router: router) }
    private var isEditing: Bool { editMode.isEditing }

    private var unfiled: [Deck] { library.decks(inFolder: nil) }
    private var searchHits: [Deck] {
        library.decks.filter { !$0.isTemporary && $0.name.localizedCaseInsensitiveContains(searchText) }
    }
    private var isEmpty: Bool { library.folders.isEmpty && unfiled.isEmpty }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                AppBg()
                if isEmpty && searchText.isEmpty {
                    ScrollView {
                        EmptyStateView(icon: "rectangle.stack.badge.plus",
                                       title: lang.libraryStartTitle,
                                       subtitle: lang.libraryStartHint) {
                            PrimaryButton(title: lang.libraryAdd, icon: "plus") { actions.newDeck(in: nil) }
                            SecondaryButton(title: lang.libraryImport, icon: "square.and.arrow.down") {
                                actions.importFile(into: nil)
                            }
                            SecondaryButton(title: lang.libraryNewFolder, icon: "folder.badge.plus",
                                            color: .mnemoGold) { router.showNewFolder = true }
                        }
                        .padding(.top, 40)
                    }
                } else {
                    list
                }
            }
            .navigationTitle("Mnemo Study")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: lang.librarySearch)
            .toolbar { toolbar }
            .navigationDestination(for: UUID.self) { folderID in
                FolderDetailView(folderID: folderID)
            }
            .environment(\.editMode, $editMode)
            .safeAreaInset(edge: .bottom) {
                if isEditing {
                    BulkBar(count: selection.count, lang: lang,
                            canMove: !decksToMove.isEmpty,
                            onMove: { actions.move(decksToMove) },
                            onDelete: { confirmBulkDelete = true })
                }
            }
            .confirmationDialog(lang.bulkDeleteConfirm, isPresented: $confirmBulkDelete,
                                titleVisibility: .visible) {
                if !selectedFolders.isEmpty {
                    Button(lang.folderDeleteKeep, role: .destructive) { bulkDelete(keepFolderContents: true) }
                    Button(lang.folderDeleteAll, role: .destructive) { bulkDelete(keepFolderContents: false) }
                } else {
                    Button(lang.libraryDelete, role: .destructive) { bulkDelete(keepFolderContents: true) }
                }
                Button(lang.editorCancel, role: .cancel) {}
            }
            .fullScreenCover(item: $reviewSession) { rs in
                StudyView(deck: rs.deck, config: rs.config,
                          srsEnabled: true, cardStats: rs.stats, reviewOrigins: rs.origins)
                    .environmentObject(library)
                    .environmentObject(settings)
            }
            .modifier(LibrarySheets(router: router))
            .onChange(of: editMode) { mode in
                if !mode.isEditing { selection.removeAll() }
            }
            .onChange(of: router.moving == nil) { closed in
                if closed && isEditing { withAnimation { editMode = .inactive } }
            }
        }
    }

    private func beginSelecting(_ id: UUID) {
        withAnimation { editMode = .active }
        selection = [id]
    }

    // MARK: List

    private var list: some View {
        List(selection: $selection) {
            if !searchText.isEmpty {
                searchSection
            } else {
                headerSection
                if !library.folders.isEmpty { foldersSection }
                if !unfiled.isEmpty { decksSection }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: library.folders.map { $0.id })
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: library.decks.map { $0.id })
    }

    @ViewBuilder
    private var headerSection: some View {
        Section {
            HStack(spacing: 10) {
                StatPill(icon: "flame.fill", value: "\(library.studyStreak)",
                         label: lang.homeStreak, color: .orange)
                StatPill(icon: "clock.fill",
                         value: "\(Int(library.todayMinutes.rounded()))/\(settings.dailyGoalMinutes)",
                         label: lang.homeTodayMinutes, color: .mnemoGreenBright)
                StatPill(icon: "rectangle.stack.fill", value: "\(totalCards)",
                         label: lang.libraryCards, color: .mnemoGold)
            }
            .mnemoRow(top: 4, bottom: 8)
            .selectionDisabledCompat()

            if settings.srsActive && library.dueReviewCount > 0 && !isEditing {
                Button { startReview() } label: {
                    HStack(spacing: 14) {
                        IconTile(systemName: "bolt.heart.fill", color: .white.opacity(0.25), size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang.reviewDue)
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("\(library.dueReviewCount) \(lang.reviewCardsDue)")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                        Spacer()
                        Image(systemName: "play.fill").foregroundStyle(.white)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [Color.mnemoGreen, Color.mnemoGold],
                                                 startPoint: .leading, endPoint: .trailing)))
                    .shadow(color: Color.mnemoGreen.opacity(0.4), radius: 14, x: 0, y: 6)
                }
                .buttonStyle(PressableStyle())
                .mnemoRow(top: 2, bottom: 8)
                .selectionDisabledCompat()
            }
        }
    }

    private var foldersSection: some View {
        Section {
            ForEach(library.folders) { folder in
                FolderRow(folder: folder, lang: lang)
                    .contentShape(Rectangle())
                    .onTapGesture { if !isEditing { path.append(folder.id) } }
                    .allowsHitTesting(!isEditing)
                    .dropDestination(for: String.self) { items, _ in
                        let ids = Set(items.compactMap(UUID.init(uuidString:)))
                        guard !ids.isEmpty else { return false }
                        library.moveDecks(ids: ids, toFolder: folder.id)
                        return true
                    }
                    .contextMenu { folderMenu(folder) }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) { router.folderToDelete = folder } label: {
                            Label(lang.libraryDelete, systemImage: "trash")
                        }
                        Button { router.folderToRename = folder } label: {
                            Label(lang.libraryRename, systemImage: "pencil")
                        }
                        .tint(.mnemoGold)
                    }
                    .mnemoRow()
                    .tag(folder.id)
            }
            .onMove { library.moveFolders(from: $0, to: $1) }
        } header: {
            SectionHeader(title: lang.libraryFolders, trailing: "\(library.folders.count)")
        }
    }

    private var decksSection: some View {
        Section {
            ForEach(unfiled) { deck in
                deckRow(deck)
            }
            .onMove { library.reorderDecks(inFolder: nil, from: $0, to: $1) }
        } header: {
            SectionHeader(title: library.folders.isEmpty ? lang.libraryDecksSection : lang.libraryUnfiled,
                          trailing: "\(unfiled.count)")
        }
    }

    private var searchSection: some View {
        Section {
            if searchHits.isEmpty {
                EmptyStateView(icon: "magnifyingglass", title: lang.librarySearchNoResults,
                               subtitle: lang.librarySearchNoResultsHint) { EmptyView() }
                    .mnemoRow()
            }
            ForEach(searchHits) { deck in deckRow(deck, showFolder: true) }
        }
    }

    private func deckRow(_ deck: Deck, showFolder: Bool = false) -> some View {
        DeckRow(deck: deck, lang: lang, showFolder: showFolder, isEditing: isEditing,
                onOpen: { actions.open(deck) },
                onOpenTemp: { actions.open($0) })
            .contextMenu { DeckMenu(deck: deck, actions: actions, lang: lang, onSelect: { beginSelecting(deck.id) }) }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) { router.deckToDelete = deck } label: {
                    Label(lang.libraryDelete, systemImage: "trash")
                }
                Button { actions.move([deck.id]) } label: {
                    Label(lang.libraryMoveSelected, systemImage: "folder")
                }
                .tint(.mnemoGold)
            }
            .swipeActions(edge: .leading) {
                Button { router.editingCardsDeck = deck } label: {
                    Label(lang.libraryEditCards, systemImage: "square.and.pencil")
                }
                .tint(.mnemoGreen)
            }
            .draggable(deck.id.uuidString)
            .mnemoRow()
            .tag(deck.id)
    }

    @ViewBuilder
    private func folderMenu(_ folder: DeckFolder) -> some View {
        Button { path.append(folder.id) } label: { Label(lang.folderOpen, systemImage: "folder") }
        Button { beginSelecting(folder.id) } label: { Label(lang.librarySelect, systemImage: "checkmark.circle") }
        Button { actions.newDeck(in: folder.id) } label: { Label(lang.folderAddDeck, systemImage: "plus") }
        Button { router.folderToRename = folder } label: { Label(lang.libraryRename, systemImage: "pencil") }
        Button(role: .destructive) { router.folderToDelete = folder } label: {
            Label(lang.libraryDelete, systemImage: "trash")
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            if !isEmpty {
                HStack(spacing: 14) {
                    Button(isEditing ? lang.libraryDone : lang.librarySelect) {
                        withAnimation { editMode = isEditing ? .inactive : .active }
                    }
                    .font(.system(size: 17, weight: isEditing ? .semibold : .regular, design: .rounded))
                    if isEditing {
                        let all = !visibleIDs.isEmpty && visibleIDs.isSubset(of: selection)
                        Button(all ? lang.libraryDeselectAll : lang.librarySelectAll) {
                            selection = all ? [] : visibleIDs
                        }
                        .font(.system(size: 17, design: .rounded))
                    }
                }
                .foregroundStyle(Color.mnemoGreenBright)
            }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Button { actions.newDeck(in: nil) } label: { Label(lang.libraryAdd, systemImage: "rectangle.stack.badge.plus") }
                Button { router.showNewFolder = true } label: { Label(lang.libraryNewFolder, systemImage: "folder.badge.plus") }
                Button { actions.importFile(into: nil) } label: { Label(lang.libraryImport, systemImage: "square.and.arrow.down") }
                Button { actions.fromPhoto(into: nil) } label: { Label(lang.photoMenu, systemImage: "camera.viewfinder") }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 22))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.mnemoGreenBright)
            }
        }
    }

    // MARK: Helpers

    private var totalCards: Int {
        library.decks.filter { !$0.isTemporary }.reduce(0) { $0 + $1.cards.count }
    }
    private var selectedDecks: Set<UUID> {
        Set(selection.filter { id in library.decks.contains { $0.id == id } })
    }
    /// Everything the list currently shows — what "Select all" selects.
    private var visibleIDs: Set<UUID> {
        searchText.isEmpty ? Set(library.folders.map { $0.id } + unfiled.map { $0.id })
                           : Set(searchHits.map { $0.id })
    }
    /// Selected decks plus every deck inside a selected folder: moving a
    /// folder's selection merges its decks into the target.
    private var decksToMove: Set<UUID> {
        selectedDecks.union(library.decks.filter { d in d.folderID.map(selectedFolders.contains) ?? false }.map { $0.id })
    }
    private var selectedFolders: Set<UUID> {
        Set(selection.filter { id in library.folders.contains { $0.id == id } })
    }

    private func bulkDelete(keepFolderContents: Bool) {
        library.deleteDecks(ids: selectedDecks)
        for f in selectedFolders { library.deleteFolder(id: f, keepDecks: keepFolderContents) }
        selection.removeAll()
        editMode = .inactive
    }

    private func startReview() {
        let due = library.dueReviewCards()
        guard !due.isEmpty else { return }
        var deck = Deck(name: lang.reviewDeckName, cards: due.map { $0.card })
        deck.id = UUID()
        var origins: [UUID: UUID] = [:]
        var stats:   [UUID: CardStats] = [:]
        for entry in due {
            origins[entry.card.id] = entry.deckID
            if let cs = library.deckStats[entry.deckID]?.cardStats[entry.card.id] {
                stats[entry.card.id] = cs
            }
        }
        let config = StudyConfig(mode: .typing, direction: .frontToBack, order: .random,
                                 sectionSize: deck.cards.count, requiredCorrect: 1,
                                 accentTolerant: settings.settings.accentTolerant)
        reviewSession = ReviewSession(deck: deck, config: config, origins: origins, stats: stats)
    }
}

// Wrapper for a transient cross-deck review session
struct ReviewSession: Identifiable {
    let id = UUID()
    let deck: Deck
    let config: StudyConfig
    let origins: [UUID: UUID]
    let stats: [UUID: CardStats]
}

// MARK: - Folder screen

struct FolderDetailView: View {
    let folderID: UUID

    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var router = LibraryRouter()

    @State private var editMode: EditMode = .inactive
    @State private var selection = Set<UUID>()
    @State private var confirmBulkDelete = false

    var lang: AppLanguage { settings.language }
    private var actions: LibraryActions { LibraryActions(library: library, settings: settings, router: router) }
    private var folder: DeckFolder? { library.folders.first { $0.id == folderID } }
    private var decks: [Deck] { library.decks(inFolder: folderID) }
    private var isEditing: Bool { editMode.isEditing }

    var body: some View {
        ZStack {
            AppBg()
            if let folder {
                List(selection: $selection) {
                    Section { header(folder).mnemoRow(top: 4, bottom: 12).selectionDisabledCompat() }

                    if decks.isEmpty {
                        EmptyStateView(icon: "tray", title: lang.folderEmptyTitle,
                                       subtitle: lang.folderEmptyHint) {
                            PrimaryButton(title: lang.folderAddDeck, icon: "plus") { actions.newDeck(in: folderID) }
                            SecondaryButton(title: lang.folderImportHere, icon: "square.and.arrow.down") {
                                actions.importFile(into: folderID)
                            }
                        }
                        .mnemoRow()
                        .selectionDisabledCompat()
                    } else {
                        Section {
                            ForEach(decks) { deck in
                                DeckRow(deck: deck, lang: lang, showFolder: false, isEditing: isEditing,
                                        onOpen: { actions.open(deck) },
                                        onOpenTemp: { actions.open($0) })
                                    .contextMenu {
                                        DeckMenu(deck: deck, actions: actions, lang: lang, onSelect: {
                                            withAnimation { editMode = .active }
                                            selection = [deck.id]
                                        })
                                    }
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) { router.deckToDelete = deck } label: {
                                            Label(lang.libraryDelete, systemImage: "trash")
                                        }
                                        Button { actions.move([deck.id]) } label: {
                                            Label(lang.libraryMoveSelected, systemImage: "folder")
                                        }
                                        .tint(.mnemoGold)
                                    }
                                    .swipeActions(edge: .leading) {
                                        Button { router.editingCardsDeck = deck } label: {
                                            Label(lang.libraryEditCards, systemImage: "square.and.pencil")
                                        }
                                        .tint(.mnemoGreen)
                                    }
                                    .mnemoRow()
                                    .tag(deck.id)
                            }
                            .onMove { library.reorderDecks(inFolder: folderID, from: $0, to: $1) }
                        } header: {
                            SectionHeader(title: lang.libraryDecksSection, trailing: "\(decks.count)")
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.editMode, $editMode)
                .navigationTitle(folder.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        if isEditing {
                            let ids = Set(decks.map { $0.id })
                            let all = !ids.isEmpty && ids.isSubset(of: selection)
                            Button(all ? lang.libraryDeselectAll : lang.librarySelectAll) {
                                selection = all ? [] : ids
                            }
                            .foregroundStyle(Color.mnemoGreenBright)
                        }
                        if !decks.isEmpty {
                            Button(isEditing ? lang.libraryDone : lang.librarySelect) {
                                withAnimation { editMode = isEditing ? .inactive : .active }
                            }
                            .fontWeight(isEditing ? .semibold : .regular)
                            .foregroundStyle(Color.mnemoGreenBright)
                        }
                        Menu {
                            Button { actions.newDeck(in: folderID) } label: { Label(lang.folderAddDeck, systemImage: "plus") }
                            Button { actions.importFile(into: folderID) } label: { Label(lang.folderImportHere, systemImage: "square.and.arrow.down") }
                            Button { actions.fromPhoto(into: folderID) } label: { Label(lang.photoMenu, systemImage: "camera.viewfinder") }
                            Divider()
                            Button { router.folderToRename = folder } label: { Label(lang.libraryRename, systemImage: "pencil") }
                            Button(role: .destructive) { router.folderToDelete = folder } label: {
                                Label(lang.folderDelete, systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.mnemoGreenBright)
                        }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    if isEditing {
                        BulkBar(count: selection.count, lang: lang, canMove: !selection.isEmpty,
                                onMove: { actions.move(selection) },
                                onDelete: { confirmBulkDelete = true })
                    }
                }
                .confirmationDialog(lang.bulkDeleteConfirm, isPresented: $confirmBulkDelete,
                                    titleVisibility: .visible) {
                    Button(lang.libraryDelete, role: .destructive) {
                        library.deleteDecks(ids: selection)
                        selection.removeAll()
                        editMode = .inactive
                    }
                    Button(lang.editorCancel, role: .cancel) {}
                }
            }
        }
        .modifier(LibrarySheets(router: router))
        .onChange(of: library.folders.map { $0.id }) { ids in
            // The folder was deleted (here or from another device) — leave.
            if !ids.contains(folderID) { dismiss() }
        }
        .onChange(of: editMode) { mode in
            if !mode.isEditing { selection.removeAll() }
        }
        .onChange(of: router.moving == nil) { closed in
            if closed && isEditing { withAnimation { editMode = .inactive } }
        }
    }

    private func header(_ folder: DeckFolder) -> some View {
        let summary = library.folderSummary(folderID)
        let color = FolderPalette.color(folder.colorIndex)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                IconTile(systemName: "folder.fill", color: color, size: 56)
                    .shadow(color: color.opacity(0.4), radius: 14, x: 0, y: 6)
                VStack(alignment: .leading, spacing: 4) {
                    Text(folder.name)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text("\(summary.decks) \(lang.folderDecksCount) · \(summary.cards) \(lang.libraryCards)")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(Color.mnemoTextDim)
                }
                Spacer()
            }
            // Colour swatches
            HStack(spacing: 10) {
                ForEach(0..<FolderPalette.colors.count, id: \.self) { i in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            library.setFolderColor(id: folderID, colorIndex: i)
                        }
                    } label: {
                        Circle()
                            .fill(FolderPalette.color(i))
                            .frame(width: 24, height: 24)
                            .overlay(Circle().strokeBorder(Color.white, lineWidth: folder.colorIndex == i ? 2.5 : 0))
                            .scaleEffect(folder.colorIndex == i ? 1.1 : 1)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(lang.folderColor)
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}

// MARK: - Rows

struct FolderRow: View {
    var folder: DeckFolder
    var lang: AppLanguage
    @EnvironmentObject var library: LibraryViewModel

    var body: some View {
        let summary = library.folderSummary(folder.id)
        let color = FolderPalette.color(folder.colorIndex)
        HStack(spacing: 14) {
            IconTile(systemName: "folder.fill", color: color, size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(folder.name)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(summary.decks) \(lang.folderDecksCount) · \(summary.cards) \(lang.libraryCards)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Color.mnemoTextDim)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.mnemoTextDim)
        }
        .padding(14)
        .glassCard()
    }
}

struct DeckRow: View {
    var deck: Deck
    var lang: AppLanguage
    var showFolder: Bool
    var isEditing: Bool
    var onOpen: () -> Void
    var onOpenTemp: (Deck) -> Void

    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel

    var body: some View {
        let stats = library.stats(for: deck.id)
        let accuracy = stats.overallAccuracy
        let due = settings.srsActive ? library.dueCount(for: deck) : 0
        let folder = library.folders.first { $0.id == deck.folderID }
        let color = folder.map { FolderPalette.color($0.colorIndex) } ?? .mnemoGreen
        let temp = library.tempDeck(for: deck.id)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                IconTile(text: IconTile.monogram(deck.name), color: color, size: 46)
                VStack(alignment: .leading, spacing: 3) {
                    Text(deck.name)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        Text("\(deck.cards.count) \(lang.libraryCards)")
                        if stats.totalAnswers > 0 { Text("· \(Int(accuracy * 100)) %") }
                        if showFolder, let folder { Text("· \(folder.name)").lineLimit(1) }
                    }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Color.mnemoTextDim)
                }
                Spacer(minLength: 8)
                if due > 0 {
                    TagBadge(text: "\(due)", color: .mnemoGold)
                }
                if !isEditing {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 26))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(color)
                }
            }

            if stats.totalAnswers > 0 {
                ProgressBar(progress: accuracy, color: color, height: 3)
            }

            if let temp, !isEditing {
                Button { onOpenTemp(temp) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11))
                        Text(lang.libraryTemporary).fontWeight(.semibold)
                        Text("· \(temp.cards.count) \(lang.libraryCards)").foregroundStyle(Color.mnemoTextDim)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(14)
        .glassCard()
        .contentShape(Rectangle())
        .onTapGesture { if !isEditing { onOpen() } }
        .allowsHitTesting(!isEditing)
    }
}

/// Context menu shared by the root and folder screens.
struct DeckMenu: View {
    var deck: Deck
    var actions: LibraryActions
    var lang: AppLanguage
    var onSelect: (() -> Void)? = nil

    var body: some View {
        Button { actions.open(deck) } label: { Label(lang.libraryStudy, systemImage: "play.fill") }
        if let onSelect {
            Button(action: onSelect) { Label(lang.librarySelect, systemImage: "checkmark.circle") }
        }
        Button { actions.router.editingCardsDeck = deck } label: {
            Label(lang.libraryEditCards, systemImage: "square.and.pencil")
        }
        Button { actions.router.editingDeck = deck } label: {
            Label(lang.libraryEditText, systemImage: "text.alignleft")
        }
        Button { actions.move([deck.id]) } label: {
            Label(lang.libraryMoveToFolderTitle, systemImage: "folder")
        }
        ShareLink(item: FileParser.export(deck: deck), subject: Text(deck.name)) {
            Label(lang.libraryShare, systemImage: "square.and.arrow.up")
        }
        Divider()
        Button(role: .destructive) { actions.router.deckToDelete = deck } label: {
            Label(lang.libraryDelete, systemImage: "trash")
        }
    }
}

// MARK: - Bulk action bar (edit mode)

struct BulkBar: View {
    var count: Int
    var lang: AppLanguage
    var canMove: Bool
    var onMove: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text("\(count) \(lang.librarySelectedCount)")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            Button(action: onMove) {
                Label(lang.libraryMoveSelected, systemImage: "folder")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color.mnemoGold.opacity(0.18), in: Capsule())
                    .foregroundStyle(Color.mnemoGold)
            }
            .disabled(!canMove)
            .opacity(canMove ? 1 : 0.4)
            Button(action: onDelete) {
                Label(lang.libraryDelete, systemImage: "trash")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color.red.opacity(0.18), in: Capsule())
                    .foregroundStyle(.red)
            }
            .disabled(count == 0)
            .opacity(count == 0 ? 0.4 : 1)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .glassCard(cornerRadius: 22)
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

// MARK: - Move sheet

struct MoveToFolderSheet: View {
    let deckIDs: Set<UUID>
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var newFolderName = ""
    @FocusState private var nameFocused: Bool

    var lang: AppLanguage { settings.language }

    /// The folder all moving decks already share, if any — marked as current.
    private var currentFolder: UUID?? {
        let folders = Set(library.decks.filter { deckIDs.contains($0.id) }.map { $0.folderID })
        return folders.count == 1 ? folders.first : nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBg()
                ScrollView {
                    VStack(spacing: 10) {
                        destination(icon: "tray.full.fill", color: .mnemoGreen,
                                    title: lang.moveNoFolder, target: nil)
                        ForEach(library.folders) { f in
                            destination(icon: "folder.fill", color: FolderPalette.color(f.colorIndex),
                                        title: f.name, target: f.id)
                        }

                        // New folder inline
                        HStack(spacing: 12) {
                            IconTile(systemName: "folder.badge.plus", color: .mnemoGold, size: 40)
                            TextField(lang.moveNewFolder, text: $newFolderName)
                                .font(.system(size: 16, design: .rounded))
                                .foregroundStyle(.white)
                                .focused($nameFocused)
                                .submitLabel(.done)
                                .onSubmit(createAndMove)
                            if !newFolderName.trimmingCharacters(in: .whitespaces).isEmpty {
                                Button(lang.commonAdd, action: createAndMove)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.mnemoGreenBright)
                            }
                        }
                        .padding(12)
                        .glassCard(cornerRadius: 18)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(lang.moveSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.editorCancel) { dismiss() }.foregroundStyle(Color.mnemoTextDim)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func destination(icon: String, color: Color, title: String, target: UUID?) -> some View {
        let isCurrent = currentFolder == .some(target)
        return Button {
            library.moveDecks(ids: deckIDs, toFolder: target)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                IconTile(systemName: icon, color: color, size: 40)
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                if isCurrent {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.mnemoGreenBright)
                }
            }
            .padding(12)
            .glassCard(cornerRadius: 18)
        }
        .buttonStyle(PressableStyle())
        .disabled(isCurrent)
    }

    private func createAndMove() {
        guard let id = library.addFolder(name: newFolderName) else { return }
        library.moveDecks(ids: deckIDs, toFolder: id)
        dismiss()
    }
}

// MARK: - Sheets and dialogs shared by both screens

struct LibrarySheets: ViewModifier {
    @ObservedObject var router: LibraryRouter
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel

    @State private var folderName = ""

    private var lang: AppLanguage { settings.language }

    func body(content: Content) -> some View {
        content
            .sheet(item: $router.studyDeck) { deck in
                StudySettingsView(deck: deck).environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.editingDeck) { deck in
                DeckEditorView(deck: deck).environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.editingCardsDeck) { deck in
                CardListEditorView(deck: deck).environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.newDeckIn) { target in
                DeckEditorView(deck: nil, folderID: target.folderID)
                    .environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.importIn) { target in
                ImportView(folderID: target.folderID).environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.photoIn) { target in
                PhotoCardsView(folderID: target.folderID).environmentObject(library).environmentObject(settings)
            }
            .sheet(item: $router.moving) { req in
                MoveToFolderSheet(deckIDs: req.deckIDs).environmentObject(library).environmentObject(settings)
            }
            .sheet(isPresented: $router.showPaywall) {
                PaywallView().environmentObject(settings)
            }
            .alert(lang.emptyDeckTitle, isPresented: $router.showEmptyDeckAlert) {
                Button(lang.commonOK, role: .cancel) {}
            } message: {
                Text(lang.emptyDeckMsg)
            }
            .confirmationDialog(lang.deleteDeckConfirm, isPresented: Binding(
                get: { router.deckToDelete != nil },
                set: { if !$0 { router.deckToDelete = nil } }), titleVisibility: .visible) {
                Button(lang.libraryDelete, role: .destructive) {
                    if let d = router.deckToDelete { library.deleteDeck(id: d.id) }
                    router.deckToDelete = nil
                }
                Button(lang.editorCancel, role: .cancel) { router.deckToDelete = nil }
            }
            .confirmationDialog(lang.deleteFolderConfirm, isPresented: Binding(
                get: { router.folderToDelete != nil },
                set: { if !$0 { router.folderToDelete = nil } }), titleVisibility: .visible) {
                Button(lang.folderDeleteKeep, role: .destructive) {
                    if let f = router.folderToDelete { library.deleteFolder(id: f.id, keepDecks: true) }
                    router.folderToDelete = nil
                }
                Button(lang.folderDeleteAll, role: .destructive) {
                    if let f = router.folderToDelete { library.deleteFolder(id: f.id, keepDecks: false) }
                    router.folderToDelete = nil
                }
                Button(lang.editorCancel, role: .cancel) { router.folderToDelete = nil }
            }
            .alert(lang.folderCreate, isPresented: $router.showNewFolder) {
                TextField(lang.folderName, text: $folderName)
                Button(lang.commonAdd) {
                    library.addFolder(name: folderName)
                    folderName = ""
                }
                Button(lang.editorCancel, role: .cancel) { folderName = "" }
            }
            .alert(lang.libraryRename, isPresented: Binding(
                get: { router.folderToRename != nil },
                set: { if !$0 { router.folderToRename = nil } })) {
                TextField(lang.folderName, text: $folderName)
                Button(lang.editorSave) {
                    if let f = router.folderToRename { library.renameFolder(id: f.id, name: folderName) }
                    folderName = ""
                    router.folderToRename = nil
                }
                Button(lang.editorCancel, role: .cancel) {
                    folderName = ""
                    router.folderToRename = nil
                }
            }
            .onChange(of: router.folderToRename?.id) { _ in
                if let f = router.folderToRename { folderName = f.name }
            }
            .alert(lang.importError, isPresented: $library.showError) {
                Button(lang.commonOK, role: .cancel) {}
            } message: {
                Text(library.errorMessage ?? "")
            }
    }
}

// MARK: - iOS 16 compatibility

extension View {
    /// `selectionDisabled()` is iOS 17+. On 16 a header row may become
    /// selectable in edit mode; bulk actions ignore ids that are not decks or
    /// folders, so selecting it is harmless.
    @ViewBuilder
    func selectionDisabledCompat() -> some View {
        if #available(iOS 17.0, *) {
            self.selectionDisabled()
        } else {
            self
        }
    }
}
