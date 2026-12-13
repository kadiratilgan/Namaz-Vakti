import StoreKit
import SwiftUI

/// Optional "support the developer" purchases (consumable tips). Nothing in the app is unlocked by them.
@MainActor
final class TipStore: ObservableObject {
    struct Tip: Identifiable {
        let id: String
        let titleKey: String
        let symbol: String
        let fallbackPrice: String
    }

    static let tips: [Tip] = [
        Tip(id: "com.kadiratilgan.namazvakti.tip.coffee", titleKey: "Küçük Destek", symbol: "heart.fill", fallbackPrice: "4,99 €"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.meal", titleKey: "Orta Destek", symbol: "gift.fill", fallbackPrice: "13,99 €"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.develop", titleKey: "Süper Destek", symbol: "crown.fill", fallbackPrice: "29,99 €")
    ]

    @Published private(set) var products: [String: Product] = [:]
    @Published var purchasing: String?
    @Published var thanked = false
    @Published var failed = false

    private var updates: Task<Void, Never>?

    init() {
        // Finish any transaction that completes outside the purchase flow (e.g. after Ask to Buy).
        updates = Task {
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
            }
        }
    }

    deinit { updates?.cancel() }

    func load() async {
        guard products.isEmpty else { return }
        let list = (try? await Product.products(for: Self.tips.map(\.id))) ?? []
        products = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }

    func price(_ tip: Tip) -> String { products[tip.id]?.displayPrice ?? tip.fallbackPrice }

    func buy(_ tip: Tip) async {
        guard let product = products[tip.id] else { failed = true; return }
        purchasing = tip.id
        defer { purchasing = nil }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await t.finish()
                thanked = true
            case .success(.unverified(let t, _)):
                await t.finish()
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
    /// Off until the tip products are live in App Store Connect.
    static let isEnabled = true

    @StateObject private var store = TipStore()

    var body: some View {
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
                        .disabled(store.purchasing != nil)
                }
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
    }

    private func tile(_ tip: TipStore.Tip) -> some View {
        VStack(spacing: 3) {
            // The badge gets richer with the amount: soft → filled → gold gradient with a glow.
            let tier = TipStore.tips.firstIndex { $0.id == tip.id } ?? 0
            ZStack {
                switch tier {
                case 0:
                    Circle().fill(Theme.accent.opacity(0.14))
                case 1:
                    Circle().fill(LinearGradient(colors: [Color(hex: 0xB5475F), Theme.bordo], startPoint: .topLeading, endPoint: .bottomTrailing))
                default:
                    Circle().fill(LinearGradient(colors: [Color(hex: 0xF3D58A), Theme.gold, Color(hex: 0xB07A1E)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .shadow(color: Theme.gold.opacity(0.55), radius: 6)
                }
                if store.purchasing == tip.id {
                    ProgressView().tint(tier == 0 ? Theme.accent : .white)
                } else {
                    Image(systemName: tip.symbol)
                        .font(.system(size: tier == 2 ? 15 : 14, weight: .semibold))
                        .foregroundStyle(tier == 0 ? Theme.accent : (tier == 1 ? Color.white : Color(hex: 0x4A2A05)))
                        .symbolRenderingMode(.hierarchical)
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
