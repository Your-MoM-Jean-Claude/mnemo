import SwiftUI

/// Study setup. Build 48: the four presets (Student / Casual / Traveller /
/// Intensive) are gone — they hid the two settings that actually decide how a
/// session runs. Those two now come first, with a live sentence that explains
/// what they will do. The choices are remembered between sessions.
struct StudySettingsView: View {
    @EnvironmentObject var library: LibraryViewModel
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) var dismiss

    var deck: Deck

    @AppStorage("study_batch")     private var batch: Int = 7
    @AppStorage("study_required")  private var requiredCorrect: Int = 2
    @AppStorage("study_mode")      private var mode: StudyMode = .typing
    @AppStorage("study_direction") private var direction: StudyDirection = .frontToBack
    @AppStorage("study_order")     private var order: CardOrder = .random
    @State private var studyConfig: StudyConfig? = nil
    @State private var practiceAll = false

    var lang: AppLanguage { settings.language }

    private var cardCount: Int { deck.cards.count }
    private var setup: StudySetup {
        StudySetup(cardCount: cardCount, storedBatch: batch,
                   storedRequired: requiredCorrect, storedMode: mode)
    }
    private var batchFloor: Int { setup.batchFloor }
    private var batchCeiling: Int { setup.batchCeiling }
    private var effectiveBatch: Int { setup.batch }
    private var effectiveRequired: Int { setup.required }
    private var quizDisabled: Bool { !setup.quizAvailable }
    private var effectiveMode: StudyMode { setup.mode }

    /// Shows the mode actually used; a small deck must not overwrite the
    /// remembered "quiz" choice for every other deck.
    /// SRS narrows a deck session to due cards + a daily dose of new ones.
    /// Temporary "mistakes" decks are drills and always run whole.
    private var srsMode: Bool { settings.srsActive && !deck.isTemporary && !deck.isMistakeBox }
    private var srsQueue: SRSQueue {
        SRSQueue.build(cards: deck.cards, stats: library.stats(for: deck.id).cardStats,
                       newLimit: settings.settings.newCardsPerDay)
    }
    private var sessionTotal: Int {
        srsMode && !srsQueue.isEmpty ? srsQueue.cards.count : cardCount
    }
    private var daysToNextDue: Int? {
        guard let next = srsQueue.nextDue else { return nil }
        let cal = Calendar.current
        return max(1, cal.dateComponents([.day], from: cal.startOfDay(for: Date()),
                                         to: cal.startOfDay(for: next)).day ?? 1)
    }

    private func start(all: Bool) {
        practiceAll = all
        studyConfig = setup.config(direction: direction, order: order,
                                   accentTolerant: settings.settings.accentTolerant)
    }

    @ViewBuilder
    private var srsCard: some View {
        let q = srsQueue
        VStack(alignment: .leading, spacing: 10) {
            Label(lang.srsTodayTitle, systemImage: "brain.head.profile")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Text(q.isEmpty ? lang.srsNothingDue(inDays: daysToNextDue)
                           : lang.srsToday(due: q.due.count, new: q.new.count))
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(q.isEmpty ? Color.mnemoGreenBright : .white.opacity(0.9))
            if !q.isEmpty {
                Button { start(all: true) } label: {
                    Text(lang.srsPracticeAll)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.mnemoGold)
                }
                .buttonStyle(PressableStyle())
            }
            Text(lang.srsPracticeAllHint)
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Color.mnemoTextDim)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .padding(.horizontal)
    }

    private var modeBinding: Binding<StudyMode> {
        Binding(get: { effectiveMode }, set: { mode = $0 })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBg()

                ScrollView {
                    VStack(spacing: 16) {
                        deckSummary

                        if srsMode { srsCard }

                        // ── The two settings that matter ─────────────────────
                        VStack(alignment: .leading, spacing: 18) {
                            Text(lang.studyHowTitle)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            // 1) words at a time
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Label(lang.studyBatchTitle, systemImage: "square.stack.3d.up.fill")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    NumberStepper(value: effectiveBatch,
                                                  range: batchFloor...batchCeiling,
                                                  color: .mnemoGreenBright) { batch = $0 }
                                }
                                Text(setup.isSmallDeck
                                     ? lang.studyBatchSmallDeck(cardCount)
                                     : lang.studyBatchHint)
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(Color.mnemoTextDim)
                            }

                            Divider().overlay(Color.white.opacity(0.08))

                            // 2) correct answers before a word moves on
                            VStack(alignment: .leading, spacing: 10) {
                                Label(lang.studyRepeatTitle, systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                HStack(spacing: 8) {
                                    ForEach(1...5, id: \.self) { n in
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                                requiredCorrect = n
                                            }
                                        } label: {
                                            Text("\(n)×")
                                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 12)
                                                .foregroundStyle(effectiveRequired == n ? Color.mnemoBg : .white)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                        .fill(effectiveRequired == n ? Color.mnemoGold : Color.white.opacity(0.06)))
                                        }
                                        .buttonStyle(PressableStyle())
                                    }
                                }
                                Text(lang.studyRepeatHint)
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(Color.mnemoTextDim)
                            }

                            // Live explanation
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundStyle(Color.mnemoGold)
                                Text(lang.studySummary(batch: effectiveBatch, required: effectiveRequired, total: sessionTotal))
                                    .font(.system(size: 14, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.mnemoGold.opacity(0.1),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .padding(18)
                        .glassCard()
                        .padding(.horizontal)

                        // ── Remaining settings, unchanged ────────────────────
                        settingsSection(title: lang.settingsMode) {
                            // `.disabled` on a Picker item does nothing in the
                            // segmented style, so the quiz segment is dropped
                            // for decks with fewer than 4 cards.
                            Picker(lang.settingsMode, selection: modeBinding) {
                                Text(lang.settingsModeTyping).tag(StudyMode.typing)
                                Text(lang.settingsModeShow).tag(StudyMode.show)
                                if !quizDisabled {
                                    Text(lang.settingsModeQuiz).tag(StudyMode.quiz)
                                }
                            }
                            .pickerStyle(.segmented)
                            Text(modeDescription)
                                .font(.caption).foregroundStyle(.secondary)
                            if quizDisabled {
                                Text(lang.settingsQuizNeedsCards)
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }

                        settingsSection(title: lang.settingsDirection) {
                            Picker(lang.settingsDirection, selection: $direction) {
                                Text(lang.settingsFrontToBack).tag(StudyDirection.frontToBack)
                                Text(lang.settingsBackToFront).tag(StudyDirection.backToFront)
                                Text(lang.settingsRandom).tag(StudyDirection.random)
                            }
                            .pickerStyle(.segmented)
                        }

                        settingsSection(title: lang.settingsOrder) {
                            Picker(lang.settingsOrder, selection: $order) {
                                Text(lang.settingsOrderAsc).tag(CardOrder.ascending)
                                Text(lang.settingsOrderDesc).tag(CardOrder.descending)
                                Text(lang.settingsRandom).tag(CardOrder.random)
                            }
                            .pickerStyle(.segmented)
                        }

                        if srsMode && srsQueue.isEmpty {
                            PrimaryButton(title: lang.srsPracticeAll, icon: "play.fill") { start(all: true) }
                                .padding(.horizontal)
                                .padding(.top, 8)
                                .padding(.bottom, 32)
                        } else {
                            PrimaryButton(title: lang.settingsStart, icon: "play.fill") { start(all: false) }
                                .padding(.horizontal)
                                .padding(.top, 8)
                                .padding(.bottom, 32)
                        }
                    }
                    .padding(.top, 16)
                }
            }
            .navigationTitle(lang.settingsStudyTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(lang.editorCancel) { dismiss() }.foregroundStyle(.secondary)
                }
            }
            .fullScreenCover(item: $studyConfig) { config in
                StudyView(deck: deck, config: config,
                          srsEnabled: settings.srsActive,
                          cardStats: library.stats(for: deck.id).cardStats,
                          newCardLimit: srsMode && !practiceAll ? settings.settings.newCardsPerDay : nil)
                    .environmentObject(library)
                    .environmentObject(settings)
            }
        }
    }

    private var modeDescription: String {
        switch effectiveMode {
        case .typing: return lang.onbTypingDesc
        case .show:   return lang.onbShowDesc
        case .quiz:   return lang.onbQuizDesc
        }
    }

    private var deckSummary: some View {
        HStack(spacing: 14) {
            IconTile(text: IconTile.monogram(deck.name), color: deckColor, size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(deck.name)
                    .font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("\(cardCount) \(lang.libraryCards)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            ProgressRing(progress: library.stats(for: deck.id).overallAccuracy, size: 44)
        }
        .padding(16).glassCard().padding(.horizontal)
    }

    private var deckColor: Color {
        library.folders.first { $0.id == deck.folderID }.map { FolderPalette.color($0.colorIndex) } ?? .mnemoGreen
    }

    @ViewBuilder
    private func settingsSection<C: View>(title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.subheadline).fontWeight(.semibold).foregroundStyle(.secondary)
            content()
        }
        .padding(16).glassCard().padding(.horizontal)
    }
}

/// "−  7  +" — clearer than a slider for a small whole number.
struct NumberStepper: View {
    var value: Int
    var range: ClosedRange<Int>
    var color: Color
    var onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: 4) {
            stepButton("minus", enabled: value > range.lowerBound) { onChange(value - 1) }
            Text("\(value)")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(minWidth: 36)
                .monospacedDigit()
            stepButton("plus", enabled: value < range.upperBound) { onChange(value + 1) }
        }
        .padding(4)
        .background(Color.white.opacity(0.06), in: Capsule())
    }

    private func stepButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .frame(width: 34, height: 34)
                .foregroundStyle(enabled ? Color.mnemoBg : Color.white.opacity(0.3))
                .background(Circle().fill(enabled ? color : Color.white.opacity(0.08)))
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
    }
}
