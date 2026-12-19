import SwiftUI
import ArenaCore

/// Úvod: přivítání → potvrzení telefonu → volba režimu.
///
/// Volba telefonu není otravný formulář, ale nutnost: bez fyzických rozměrů
/// displeje a rámečku nedokáže hra spojit obrazovky do jednoho hřiště.
/// Model se proto detekuje sám a hráč ho jen odsouhlasí.
struct RootView: View {

    @State private var phone: PhoneModel = DeviceDetector.currentModel()
    @State private var phoneConfirmed = false
    @State private var showingPicker = false
    @State private var showingTutorial = false

    /// Nápověda naskočí sama jen jednou — podruhé už se otevírá z menu.
    @AppStorage("tutorialSeen") private var tutorialSeen = false

    var body: some View {
        ZStack {
            Backdrop()

            if phoneConfirmed {
                ModeView(phone: phone, showingTutorial: $showingTutorial)
                    .transition(.opacity.combined(with: .move(edge: .trailing)))
                    .onAppear {
                        if !tutorialSeen { showingTutorial = true }
                    }
            } else {
                PhoneConfirmView(phone: $phone,
                                 showingPicker: $showingPicker,
                                 onConfirm: {
                                     withAnimation(.smooth(duration: 0.45)) {
                                         phoneConfirmed = true
                                     }
                                 })
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showingPicker) {
            PhonePicker(selection: $phone)
        }
        .fullScreenCover(isPresented: $showingTutorial) {
            TutorialScreen()
        }
    }
}

// MARK: - Potvrzení telefonu

private struct PhoneConfirmView: View {
    @Binding var phone: PhoneModel
    @Binding var showingPicker: Bool
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("KULIČKA")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .tracking(10)
                .foregroundStyle(.white)

            Text("kulička putuje přes vaše telefony")
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 6)

            Spacer()

            PhoneCard(phone: phone)

            Text(DeviceDetector.isRecognized
                 ? "Poznali jsme tvůj telefon."
                 : "Tenhle model neznáme — hra poběží, ale zkontroluj ho.")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(DeviceDetector.isRecognized
                                 ? .white.opacity(0.55)
                                 : .orange)
                .multilineTextAlignment(.center)
                .padding(.top, 18)
                .padding(.horizontal, 40)

            Text("Rozměry displeje potřebujeme na milimetr přesně — jinak\nkulička na sousedním telefonu vyjede jinde, než má.")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.white.opacity(0.32))
                .multilineTextAlignment(.center)
                .padding(.top, 10)

            Spacer()

            VStack(spacing: 12) {
                Button(action: onConfirm) {
                    Text("Souhlasí")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.black)
                }

                Button("Mám jiný model") { showingPicker = true }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 40)
        }
    }
}

/// Náhled telefonu s jeho skutečnými rozměry — v poměru, v jakém doopravdy je.
private struct PhoneCard: View {
    let phone: PhoneModel

    var body: some View {
        VStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 9)
                .stroke(.white.opacity(0.28), lineWidth: 1.5)
                .frame(width: 78, height: 78 * CGFloat(phone.bodySize.y / phone.bodySize.x))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(.white.opacity(0.07))
                        .padding(CGFloat(phone.bezelHorizontal) * 1.1)
                }

            Text(phone.marketingName)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)

            Text(verbatim: "\(fmt(phone.screenSize.x)) × \(fmt(phone.screenSize.y)) mm  ·  rámeček \(fmt(phone.bezelHorizontal)) mm")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.white.opacity(0.4))
        }
    }

    private func fmt(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}

private struct PhonePicker: View {
    @Binding var selection: PhoneModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(PhoneCatalog.forPicker, id: \.identifier) { phone in
                Button {
                    selection = phone
                    dismiss()
                } label: {
                    HStack {
                        Text(phone.marketingName)
                            .foregroundStyle(.primary)
                        Spacer()
                        if phone.identifier == selection.identifier {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                        }
                    }
                }
            }
            .navigationTitle("Vyber model")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Volba režimu

private struct ModeView: View {
    let phone: PhoneModel
    @Binding var showingTutorial: Bool

    /// Na kolik gólů se hraje. Krátký zápas je pro odvetu, dlouhý pro drama.
    @AppStorage("matchGoals") private var goalsToWin = 3

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Text("JAK BUDEME HRÁT")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(3)
                .foregroundStyle(.white.opacity(0.45))
                .padding(.bottom, 18)

            matchLength
                .padding(.horizontal, 22)
                .padding(.bottom, 18)

            VStack(spacing: 12) {
                ModeCard(title: "Duel — vše dohromady",
                         subtitle: "Čáry brání, prak útočí. Nejbohatší způsob hry.",
                         icon: "sparkles",
                         enabled: true) {
                    MatchScreen(phone: phone, controlMode: .combined, livesEach: goalsToWin)
                }

                ModeCard(title: "Duel — kreslení",
                         subtitle: "Rovná čára odrazí, oblouk sveze.",
                         icon: "scribble.variable",
                         enabled: true) {
                    MatchScreen(phone: phone, controlMode: .draw, livesEach: goalsToWin)
                }

                ModeCard(title: "Duel — pálky",
                         subtitle: "Bez kreslení. Prstem kuličku odpaluješ, kam chceš.",
                         icon: "hand.point.up.left.fill",
                         enabled: true) {
                    MatchScreen(phone: phone, controlMode: .paddle, livesEach: goalsToWin)
                }

                ModeCard(title: "Duel — prak",
                         subtitle: "Přidrž, natáhni, zamiř. Jedna rána, dokud ti kulička neodejde.",
                         icon: "target",
                         enabled: true) {
                    MatchScreen(phone: phone, controlMode: .sling, livesEach: goalsToWin)
                }

                ModeCard(title: "Proti sobě (více telefonů)",
                         subtitle: "Až budou dva. Přes Wi-Fi, bez internetu.",
                         icon: "iphone.gen3.radiowaves.left.and.right",
                         enabled: false) { EmptyView() }

                ModeCard(title: "God View",
                         subtitle: "Celý stůl na jedné obrazovce. Pro ladění.",
                         icon: "eye",
                         enabled: true) {
                    GodViewScreen(phone: phone)
                }
            }
            .padding(.horizontal, 22)

            Spacer()

            Button {
                showingTutorial = true
            } label: {
                Label("Jak se to hraje", systemImage: "questionmark.circle")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.bottom, 30)
        }
    }

    /// Volba délky zápasu — dva góly na rychlou odvetu, tři na plnou hru.
    private var matchLength: some View {
        HStack(spacing: 8) {
            ForEach([2, 3, 5], id: \.self) { count in
                Button {
                    goalsToWin = count
                } label: {
                    VStack(spacing: 1) {
                        Text("\(count)")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                        Text("gólů")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(goalsToWin == count ? .white.opacity(0.16) : .white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(goalsToWin == count ? .white.opacity(0.35) : .clear,
                                          lineWidth: 1)
                    }
                }
                .foregroundStyle(.white)
            }
        }
    }
}

private struct ModeCard<Destination: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let enabled: Bool
    @ViewBuilder let destination: () -> Destination

    @State private var pushed = false

    var body: some View {
        Button {
            if enabled { pushed = true }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .frame(width: 30)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                    Text(subtitle)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.45))
                }

                Spacer()

                Image(systemName: enabled ? "chevron.right" : "clock")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .foregroundStyle(.white)
            .padding(18)
            .background(.white.opacity(enabled ? 0.10 : 0.04),
                        in: RoundedRectangle(cornerRadius: 18))
        }
        .opacity(enabled ? 1 : 0.45)
        .disabled(!enabled)
        .fullScreenCover(isPresented: $pushed) {
            ZStack(alignment: .topLeading) {
                destination()

                Button { pushed = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(12)
                        .background(.black.opacity(0.35), in: Circle())
                }
                .padding(.leading, 16)
                .padding(.top, 12)
            }
        }
    }
}

// MARK: - Pozadí

private struct Backdrop: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 0.06, green: 0.07, blue: 0.11),
                                Color(red: 0.02, green: 0.02, blue: 0.04)],
                       startPoint: .top,
                       endPoint: .bottom)
        .ignoresSafeArea()
    }
}
