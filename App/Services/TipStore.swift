import StoreKit
import SwiftUI

/// Optional "support the developer" purchases (consumable tips). Nothing in the app is unlocked by them.
@MainActor
final class TipStore: ObservableObject {
    struct Tip: Identifiable {
        let id: String
        let titleKey: String
        let symbol: String
    }

    static let tips: [Tip] = [
        Tip(id: "com.kadiratilgan.namazvakti.tip.coffee", titleKey: "Küçük Destek", symbol: "heart.fill"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.meal", titleKey: "Orta Destek", symbol: "gift.fill"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.develop", titleKey: "Süper Destek", symbol: "crown.fill")
    ]

    @Published private(set) var products: [String: Product] = [:]
    @Published var purchasing: String?
    @Published var thanked = false
    @Published var failed = false
    /// The products could not be loaded (usually no internet connection).
    @Published var unavailable = false

    private static var updates: Task<Void, Never>?

    /// Started at app launch (as Apple recommends): finishes transactions that complete outside the purchase
    /// flow, e.g. after Ask to Buy, even if the Settings screen is never opened.
    static func observeTransactions() {
        guard updates == nil else { return }
        updates = Task.detached {
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
            }
        }
    }

    /// Loads the tips that are still missing (also after a partial load, e.g. a weak connection).
    func load() async {
        let missing = Self.tips.map(\.id).filter { products[$0] == nil }
        guard !missing.isEmpty else { return }
        let list = (try? await Product.products(for: missing)) ?? []
        for p in list { products[p.id] = p }
    }

    func price(_ tip: Tip) -> String { products[tip.id]?.displayPrice ?? Loc.s("Fiyat alınamadı") }

    func buy(_ tip: Tip) async {
        guard purchasing == nil else { return }
        purchasing = tip.id
        defer { purchasing = nil }
        if products[tip.id] == nil { await load() }   // e.g. the screen was opened while offline
        guard let product = products[tip.id] else { unavailable = true; return }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                thanked = true
            case .success(.unverified):
                failed = true
            default:
                break   // cancelled or pending
            }
        } catch {
            failed = true
        }
    }
}

/// Card at the bottom of Settings.
struct SupportCard: View {
    @Environment(\.appColorTheme) private var appColorTheme

    @StateObject private var store = TipStore()
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let _ = appColorTheme
        Card {
          VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill").foregroundStyle(Theme.accent)
                Text(Loc.s("Geliştiriciye destek olmak ister misiniz?"))
                    .font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
            }
            Text(Loc.s("Uygulamadaki her şey ücretsizdir. Destek tamamen isteğe bağlıdır ve hiçbir özelliği açmaz."))
                .font(.caption).foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                ForEach(TipStore.tips) { tip in
                    Button { Task { await store.buy(tip) } } label: { tile(tip) }
                        .buttonStyle(.plain)
                        .disabled(store.purchasing != nil || store.products[tip.id] == nil)
                }
            }
            if store.products.count < TipStore.tips.count {
                Button(Loc.s("Fiyatları tekrar yükle")) { Task { await store.load() } }
                    .font(.footnote.weight(.semibold))
            }
          }
        }
        .task { await store.load() }
        .alert(Loc.s("Çok teşekkürler!"), isPresented: $store.thanked) {
            Button(Loc.s("Tamam"), role: .cancel) {}
        } message: {
            Text(Loc.s("Desteğin Namaz Vakti'nin gelişmesine yardım ediyor. Allah razı olsun."))
        }
        .alert(Loc.s("Satın alma tamamlanamadı"), isPresented: $store.failed) {
            Button(Loc.s("Tamam"), role: .cancel) {}
        } message: {
            Text(Loc.s("Lütfen daha sonra tekrar dene."))
        }
        .alert(Loc.s("App Store'a ulaşılamadı"), isPresented: $store.unavailable) {
            Button(Loc.s("Tamam"), role: .cancel) {}
        } message: {
            Text(Loc.s("İnternet bağlantını kontrol edip tekrar dene."))
        }
    }

    private func tile(_ tip: TipStore.Tip) -> some View {
        VStack(spacing: 3) {
            // The badge gets richer with the amount and follows the theme:
            // light mode in bordo, dark mode in gold.
            let tier = TipStore.tips.firstIndex { $0.id == tip.id } ?? 0
            let dark = scheme == .dark
            let base = dark ? Theme.gold : Theme.bordo
            let lift = dark ? Color(hex: 0xF3D58A) : Theme.lift
            let onSolid = dark ? Color(hex: 0x2A1A05) : Color.white
            ZStack {
                switch tier {
                case 0:
                    Circle().fill(base.opacity(dark ? 0.16 : 0.12))
                case 1:
                    Circle().fill(base.opacity(dark ? 0.30 : 0.22))
                        .overlay(Circle().stroke(base.opacity(0.6), lineWidth: 1))
                default:
                    Circle().fill(LinearGradient(colors: [lift, base], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .shadow(color: base.opacity(0.45), radius: 5)
                }
                if store.purchasing == tip.id {
                    ProgressView().tint(tier == 2 ? onSolid : base)
                } else {
                    Image(systemName: tip.symbol)
                        .font(.system(size: tier == 2 ? 15 : 14, weight: .semibold))
                        .foregroundStyle(tier == 2 ? onSolid : base)
                }
            }
            .frame(width: 34, height: 34)
            Text(Loc.s(tip.titleKey)).font(.caption2.weight(.semibold)).foregroundStyle(Theme.text)
                .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: store.price(tip)).font(.footnote.weight(.bold)).foregroundStyle(Theme.goldInk).monospacedDigit()
        }
        .padding(.vertical, 8).padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
