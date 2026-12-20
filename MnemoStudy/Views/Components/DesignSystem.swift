import SwiftUI
import UIKit

// MARK: - Brand colours
//
// Build 47 concept: deep green-black "ink" base, warm light from the top-left
// corner, solid layered cards instead of frosted glass (material over a dark
// base read as muddy grey), colour-coded folders, rounded type throughout.
extension Color {
    static let mnemoGreen       = Color(red: 0.48, green: 0.62, blue: 0.49)   // #7A9E7E sage (logo)
    static let mnemoGreenBright = Color(red: 0.62, green: 0.80, blue: 0.64)   // accents on dark
    static let mnemoGold        = Color(red: 0.83, green: 0.72, blue: 0.59)   // #D4B896 warm beige (logo)
    static let mnemoBg          = Color(red: 0.06, green: 0.08, blue: 0.07)   // ink
    static let mnemoSurface     = Color(red: 0.12, green: 0.15, blue: 0.13)   // card / field
    static let mnemoSurfaceHi   = Color(red: 0.16, green: 0.19, blue: 0.17)   // card top edge
    static let mnemoTextDim     = Color.white.opacity(0.55)
}

/// Folder colours. Index stored in `DeckFolder.colorIndex`.
enum FolderPalette {
    static let colors: [Color] = [
        .mnemoGreen,
        .mnemoGold,
        Color(red: 0.36, green: 0.62, blue: 0.66),   // teal
        Color(red: 0.42, green: 0.56, blue: 0.82),   // sky
        Color(red: 0.62, green: 0.52, blue: 0.82),   // lavender
        Color(red: 0.82, green: 0.48, blue: 0.58),   // rose
        Color(red: 0.88, green: 0.54, blue: 0.40),   // coral
        Color(red: 0.62, green: 0.66, blue: 0.36),   // olive
    ]
    static func color(_ index: Int) -> Color {
        colors[((index % colors.count) + colors.count) % colors.count]
    }
}

// MARK: - Shared background

struct AppBg: View {
    /// Watermark logo strength. Splash/onboarding pass a stronger value.
    var opacity: Double = 0.05
    var body: some View {
        ZStack {
            Color.mnemoBg
            RadialGradient(colors: [Color.mnemoGreen.opacity(0.24), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 560)
            RadialGradient(colors: [Color.mnemoGold.opacity(0.10), .clear],
                           center: .bottomTrailing, startRadius: 0, endRadius: 520)
            Image("MnemoLogo")
                .resizable()
                .scaledToFit()
                .padding(48)
                .opacity(opacity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Card surface (kept under the old name so every screen picks it up)

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 20
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LinearGradient(colors: [Color.mnemoSurfaceHi, Color.mnemoSurface],
                                         startPoint: .top, endPoint: .bottom)))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LinearGradient(colors: [Color.white.opacity(0.13), Color.white.opacity(0.03)],
                                                 startPoint: .top, endPoint: .bottom),
                                  lineWidth: 1))
            .shadow(color: .black.opacity(0.28), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius))
    }

    /// Strips the List chrome so a row can draw its own card.
    func mnemoRow(top: CGFloat = 5, bottom: CGFloat = 5) -> some View {
        self
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
    }
}

// MARK: - Icon tile (folders, decks, headers)

struct IconTile: View {
    var systemName: String? = nil
    var text: String? = nil
    var color: Color
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(LinearGradient(colors: [color.opacity(0.95), color.opacity(0.55)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
            if let systemName {
                Image(systemName: systemName)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white)
            } else if let text {
                Text(text)
                    .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.horizontal, 4)
            }
        }
        .frame(width: size, height: size)
    }

    /// Two-letter monogram from a deck name ("Irregular verbs" → "IV").
    static func monogram(_ name: String) -> String {
        let words = name.split(whereSeparator: { $0 == " " || $0 == "-" || $0 == "_" })
        let letters = words.prefix(2).compactMap { $0.first.map(String.init) }
        let m = letters.joined()
        return m.isEmpty ? "?" : m.uppercased()
    }
}

// MARK: - Section header

struct SectionHeader: View {
    var title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(Color.mnemoTextDim)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.mnemoTextDim)
            }
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Stat pill (library header)

struct StatPill: View {
    var icon: String
    var value: String
    var label: String
    var color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Color.mnemoTextDim)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassCard(cornerRadius: 18)
    }
}

// MARK: - Progress ring

struct ProgressRing: View {
    var progress: Double         // 0–1
    var size: CGFloat = 40
    var lineWidth: CGFloat = 4
    var color: Color = .mnemoGreen

    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: progress)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Thin progress bar

struct ProgressBar: View {
    var progress: Double
    var color: Color = .mnemoGreen
    var height: CGFloat = 4

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [color, color.opacity(0.7)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(0, min(1, progress)) * geo.size.width)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Tag badge

struct TagBadge: View {
    var text: String
    var color: Color = .mnemoGreen
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
    }
}

// MARK: - Buttons

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    var title: String
    var color: Color = .mnemoGreen
    var icon: String? = nil
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 16, weight: .semibold)) }
                Text(title).font(.system(size: 17, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [color, color.opacity(0.72)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing)))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
            .shadow(color: color.opacity(0.35), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}

struct SecondaryButton: View {
    var title: String
    var icon: String? = nil
    var color: Color = .mnemoGreenBright
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(color.opacity(0.3), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Empty state

struct EmptyStateView<Actions: View>: View {
    var icon: String
    var title: String
    var subtitle: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        VStack(spacing: 16) {
            IconTile(systemName: icon, color: .mnemoGreen, size: 72)
                .shadow(color: Color.mnemoGreen.opacity(0.35), radius: 20, x: 0, y: 8)
            Text(title)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.system(size: 15, design: .rounded))
                .foregroundStyle(Color.mnemoTextDim)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 10) { actions() }
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 32)
    }
}

// MARK: - UIKit chrome (navigation + tab bar)

enum MnemoAppearance {
    static func apply() {
        let ink = UIColor(red: 0.06, green: 0.08, blue: 0.07, alpha: 0.92)
        let large: [NSAttributedString.Key: Any] = [
            .font: rounded(.systemFont(ofSize: 34, weight: .bold)),
            .foregroundColor: UIColor.white]
        let inline: [NSAttributedString.Key: Any] = [
            .font: rounded(.systemFont(ofSize: 17, weight: .semibold)),
            .foregroundColor: UIColor.white]

        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        edge.largeTitleTextAttributes = large
        edge.titleTextAttributes = inline

        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundColor = ink
        scrolled.largeTitleTextAttributes = large
        scrolled.titleTextAttributes = inline

        UINavigationBar.appearance().scrollEdgeAppearance = edge
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled

        let tab = UITabBarAppearance()
        tab.configureWithDefaultBackground()
        tab.backgroundColor = ink
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }

    private static func rounded(_ font: UIFont) -> UIFont {
        guard let d = font.fontDescriptor.withDesign(.rounded) else { return font }
        return UIFont(descriptor: d, size: font.pointSize)
    }
}

// MARK: - Correct / wrong flash overlay

/// The card's example sentence, shown under the answer once it is revealed.
struct NoteText: View {
    var note: String
    var color: Color = Color.mnemoTextDim

    var body: some View {
        Label {
            Text(note).italic()
        } icon: {
            Image(systemName: "text.quote")
        }
        .font(.system(size: 15, design: .rounded))
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
        .padding(.top, 4)
    }
}

struct AnswerFeedbackOverlay: View {
    var isCorrect: Bool
    var questionText: String
    var correctText: String
    var userAnswer: String = ""
    var lang: AppLanguage
    var accentSlip: Bool = false
    var typo: Bool = false
    var note: String = ""

    private var feedbackColor: Color {
        typo ? Color(red: 0.62, green: 0.42, blue: 0.12) :
        isCorrect
            ? Color(red: 0.18, green: 0.48, blue: 0.32)
            : Color(red: 0.58, green: 0.16, blue: 0.16)
    }

    private var showUserAnswer: Bool {
        !isCorrect && !typo && !userAnswer.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [feedbackColor, feedbackColor.opacity(0.85)],
                                     startPoint: .top, endPoint: .bottom))
                .padding(16)

            // All content kept in the UPPER part of the screen so it is never
            // hidden behind the keyboard or its predictive bar (typing mode keeps
            // the keyboard up). The colored area below stays empty.
            VStack(spacing: 14) {
                VStack(spacing: 6) {
                    Image(systemName: typo ? "pencil.circle.fill" : (isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill"))
                        .font(.system(size: 40))
                        .foregroundStyle(.white.opacity(0.92))
                    Text(typo ? lang.studyTypo : (isCorrect ? lang.studyCorrect : lang.studyWrong))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.top, 60)

                VStack(spacing: 8) {
                    Text(questionText)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)

                    Image(systemName: "arrow.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))

                    Text(correctText)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    if !note.isEmpty {
                        NoteText(note: note, color: .white.opacity(0.8))
                    }

                    if typo {
                        VStack(spacing: 2) {
                            Text(lang.studyTypoHint)
                                .font(.caption2).foregroundStyle(.white.opacity(0.75))
                            Text(userAnswer)
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 6)
                    }

                    if isCorrect && accentSlip {
                        VStack(spacing: 2) {
                            Label(lang.studyAccentSlip, systemImage: "exclamationmark.triangle.fill")
                                .font(.caption.weight(.semibold)).foregroundStyle(Color.mnemoGold)
                            Text(userAnswer)
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 6)
                    }

                    if showUserAnswer {
                        VStack(spacing: 2) {
                            Text(lang.studyYourAnswer)
                                .font(.caption2).foregroundStyle(.white.opacity(0.6))
                            Text(userAnswer)
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.85))
                                .strikethrough(true, color: .white.opacity(0.7))
                                .multilineTextAlignment(.center)
                        }
                        .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 36)

                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }
}
