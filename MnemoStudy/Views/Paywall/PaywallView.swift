import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var settings: SettingsViewModel
    @Environment(\.dismiss) var dismiss
    @State private var product: Product?
    @State private var loadFailed = false
    @State private var isPurchasing = false
    @State private var purchaseError: String?
    @State private var notice: String?

    static let productID = SettingsViewModel.productID
    var lang: AppLanguage { settings.language }

    var body: some View {
        ZStack {
            AppBg()

            // Close button (soft paywall — always dismissable)
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.secondary).padding(16)
                    }
                }
                Spacer()
            }

            VStack(spacing: 0) {
                Spacer()

                // Logo + title
                Image("MnemoLogo")
                    .resizable().scaledToFit().frame(width: 80)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .padding(.bottom, 16)

                Text(lang.paywallTitle)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(colors: [Color.mnemoGreen, Color.mnemoGold],
                                       startPoint: .leading, endPoint: .trailing))
                    .padding(.bottom, 8)

                Text(settings.inTrial ? lang.paywallTrialIntro : lang.paywallSubtitle)
                    .font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 32)

                // Features
                VStack(alignment: .leading, spacing: 12) {
                    featureRow(lang.paywallFeature1, icon: "books.vertical.fill")
                    featureRow(lang.paywallFeature2, icon: "pencil.and.list.clipboard")
                    featureRow(lang.paywallFeature3, icon: "brain.head.profile")
                    featureRow(lang.paywallFeature4, icon: "chart.bar.fill")
                }
                .padding(20).glassCard().padding(.horizontal)
                .padding(.bottom, 28)

                // Price + buy. The button used to be live even when the product
                // had not loaded, and tapping it then did nothing at all — the
                // classic "unresponsive purchase button" App Review rejection.
                if let p = product {
                    Text(p.displayPrice)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mnemoGold)
                    Text(lang.paywallFounder)
                        .font(.caption).fontWeight(.semibold).foregroundStyle(Color.mnemoGreen)
                    Text(lang.paywallCancelAnytime)
                        .font(.caption2).foregroundStyle(.secondary)
                        .padding(.bottom, 16)

                    PrimaryButton(title: isPurchasing ? "…" : lang.paywallPurchase, color: .mnemoGreen) {
                        Task { await purchase() }
                    }
                    .padding(.horizontal)
                    .disabled(isPurchasing)
                } else if loadFailed {
                    Text(lang.paywallUnavailable)
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32).padding(.bottom, 12)
                    SecondaryButton(title: lang.paywallRetry, icon: "arrow.clockwise") {
                        Task { await loadProduct() }
                    }
                    .padding(.horizontal)
                } else {
                    ProgressView().tint(Color.mnemoGreen).padding(.bottom, 6)
                    Text(lang.paywallLoading).font(.caption).foregroundStyle(.secondary)
                }

                if let notice {
                    Text(notice).font(.caption).foregroundStyle(Color.mnemoGold)
                        .multilineTextAlignment(.center).padding(.horizontal, 32).padding(.top, 8)
                }

                Button(lang.paywallRestore) {
                    Task { await restore() }
                }
                .font(.subheadline).foregroundStyle(.secondary)
                .padding(.top, 12)

                if let err = purchaseError {
                    Text(err).font(.caption).foregroundStyle(.red).padding(.top, 8)
                }

                Spacer()
            }
        }
        .task { await loadProduct() }
    }

    private func loadProduct() async {
        loadFailed = false
        do {
            product = try await Product.products(for: [Self.productID]).first
            // An empty answer means the product id is not live for this build
            // (not yet approved, or missing agreements) — say so, don't spin.
            loadFailed = (product == nil)
        } catch {
            loadFailed = true
        }
    }

    // MARK: - StoreKit

    private func purchase() async {
        guard let p = product else { return }
        isPurchasing = true
        purchaseError = nil
        notice = nil
        do {
            let result = try await p.purchase()
            switch result {
            case .success(let v):
                switch v {
                case .verified(let transaction):
                    settings.isProUnlocked = true   // persisted to iCloud, survives reinstall
                    // StoreKit redelivers a transaction that was never finished,
                    // which makes the App Store re-present a purchase already paid for.
                    await transaction.finish()
                    dismiss()
                case .unverified:
                    purchaseError = lang.paywallUnavailable
                }
            case .pending:
                // Ask to Buy / SCA: the listener in SettingsViewModel unlocks
                // Pro when the approval arrives.
                notice = lang.paywallPending
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            purchaseError = error.localizedDescription
        }
        isPurchasing = false
    }

    private func restore() async {
        purchaseError = nil
        do {
            try await AppStore.sync()
        } catch {
            // Offline or App Store unreachable — this used to fall through to
            // "no purchase found", which told a paying user they never paid.
            purchaseError = lang.paywallRestoreFailed
            return
        }
        var found = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result,
               t.productID == Self.productID,
               t.revocationDate == nil {
                found = true
            }
        }
        if found {
            settings.isProUnlocked = true
            dismiss()
        } else {
            // Silence here read as "restore failed for no reason".
            purchaseError = lang.paywallNothingToRestore
        }
    }

    @ViewBuilder
    private func featureRow(_ text: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Color.mnemoGreen)
                .frame(width: 24)
            Text(text).font(.subheadline).foregroundStyle(.white)
        }
    }
}
