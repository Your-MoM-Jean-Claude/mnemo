import SwiftUI

/// Help tab: step-by-step guides (creating decks, importing, moving over from
/// other apps, study setup, SRS) and the handy features worth knowing about.
/// Each topic is a card that opens on tap so the page stays scannable.
struct InfoView: View {
    @EnvironmentObject var settings: SettingsViewModel
    var lang: AppLanguage { settings.language }

    @State private var open: Set<String> = []

    var body: some View {
        NavigationStack {
            ZStack {
                AppBg()

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader(lang.infoGuidesHeader)
                        ForEach(lang.infoGuides) { topicCard($0, color: .mnemoGreen) }

                        sectionHeader(lang.infoTricksHeader)
                            .padding(.top, 10)
                        ForEach(lang.infoTricks) { topicCard($0, color: .mnemoGold) }

                        Text("Mnemo Study · \(AppInfo.versionString)")
                            .font(.caption2).foregroundStyle(.secondary.opacity(0.5))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8).padding(.bottom, 32)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(lang.infoTitle)
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(Color.mnemoTextDim)
            .padding(.leading, 4)
    }

    @ViewBuilder
    private func topicCard(_ topic: InfoTopic, color: Color) -> some View {
        let isOpen = open.contains(topic.id)
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    if isOpen { open.remove(topic.id) } else { open.insert(topic.id) }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: topic.icon)
                        .font(.title3).foregroundStyle(color)
                        .frame(width: 28)
                    Text(topic.title)
                        .font(.headline).foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.mnemoTextDim)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isOpen {
                Text(topic.body)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard()
    }
}
