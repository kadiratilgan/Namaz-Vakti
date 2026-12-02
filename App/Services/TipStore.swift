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
        Tip(id: "com.kadiratilgan.namazvakti.tip.coffee", titleKey: "Kahve ısmarla", symbol: "cup.and.saucer.fill", fallbackPrice: "4,99 €"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.meal", titleKey: "Yemek ısmarla", symbol: "fork.knife", fallbackPrice: "9,99 €"),
        Tip(id: "com.kadiratilgan.namazvakti.tip.develop", titleKey: "Gelişime destek", symbol: "sparkles", fallbackPrice: "19,99 €")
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
    static let isEnabled = false

    @StateObject private var store = TipStore()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "heart.fill").foregroundStyle(Theme.accent)
                Text(Loc.s("Geliştiriciye destek olmak ister misiniz?"))
                    .font(.body.weight(.bold)).foregroundStyle(Theme.text)
            }
            Text(Loc.s("Uygulamadaki her şey ücretsizdir. Destek tamamen isteğe bağlıdır ve hiçbir özelliği açmaz."))
                .font(.footnote).foregroundStyle(Theme.muted)
            HStack(spacing: 10) {
                ForEach(TipStore.tips) { tip in
                    Button { Task { await store.buy(tip) } } label: { tile(tip) }
                        .buttonStyle(.plain)
                        .disabled(store.purchasing != nil)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeroBackground(cornerRadius: 22) }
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
        VStack(spacing: 6) {
            ZStack {
                Circle().fill(Theme.accent.opacity(0.12)).frame(width: 44, height: 44)
                if store.purchasing == tip.id {
                    ProgressView()
                } else {
                    Image(systemName: tip.symbol).font(.title3).foregroundStyle(Theme.accent)
                }
            }
            Text(Loc.s(tip.titleKey)).font(.caption.weight(.semibold)).foregroundStyle(Theme.text)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            Text(verbatim: store.price(tip)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.goldInk).monospacedDigit()
        }
        .padding(.vertical, 12).padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(Theme.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
