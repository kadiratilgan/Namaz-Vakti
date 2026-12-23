import SwiftUI

struct Card<Content: View>: View {
    @Environment(\.appColorTheme) private var appColorTheme
    var padding: CGFloat = 14
    @ViewBuilder var content: Content
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct SectionTitle: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let key: String
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        Text(Loc.s(key))
            .font(.caption.weight(.bold)).tracking(0.8)
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

struct ScreenTitle: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let title: String
    var subtitle: String?
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.text)
            if let subtitle { Text(subtitle).font(.footnote).foregroundStyle(Theme.muted) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ToggleRow: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                if let subtitle { Text(subtitle).font(.caption).foregroundStyle(Theme.muted) }
            }
        }
        .tint(Theme.accent)
        .padding(.vertical, 10)
    }
}

struct RowDivider: View {
    @Environment(\.appColorTheme) private var appColorTheme
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        Rectangle().fill(Theme.line).frame(height: 1)
    }
}

struct ChipPicker<T: Hashable>: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let options: [(T, String)]
    @Binding var selection: T
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        FlowLayout(spacing: 6) {
            ForEach(options, id: \.0) { option in
                let selected = option.0 == selection
                Button { selection = option.0 } label: {
                    Text(option.1).font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12).frame(minHeight: 34)
                        .background(selected ? Theme.accent : Color.clear, in: Capsule())
                        .overlay(Capsule().stroke(selected ? Theme.accent : Theme.line, lineWidth: 1))
                        .foregroundStyle(selected ? Theme.onAccent : Theme.text)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += s.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, s.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
    }
}

struct ScreenScroll<Content: View>: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @ViewBuilder var content: Content
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        ScrollView {
            VStack(alignment: .leading, spacing: 16) { content }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
        }
        .background(Theme.background.ignoresSafeArea())
    }
}

struct CheckCircle: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let checked: Bool
    var size: CGFloat = 30
    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        ZStack {
            Circle().fill(checked ? Theme.accent : Color.clear)
            Circle().stroke(checked ? Theme.accent : Theme.muted.opacity(0.5), lineWidth: 2)
            if checked {
                Image(systemName: "checkmark").font(.system(size: size * 0.45, weight: .heavy)).foregroundStyle(Theme.onAccent)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Bordo gradient in dark mode, frosted glass with soft colour glow in light mode.
struct HeroBackground: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @Environment(\.colorScheme) private var scheme
    var cornerRadius: CGFloat = 28
    /// Matches the app icon: bordo in light mode, dark grey in dark mode.
    var brand = false

    var body: some View {
        let _ = appColorTheme // Invalidate this view when the selected palette changes.
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if brand {
            ZStack {
                if scheme == .light {
                    shape.fill(Theme.heroGradient)
                } else {
                    shape.fill(LinearGradient(colors: [Color(hex: 0x1E1E1E), Color(hex: 0x0A0A0A)], startPoint: .top, endPoint: .bottom))
                }
                Circle().fill(Theme.gold.opacity(scheme == .light ? 0.18 : 0.10)).frame(width: 220).blur(radius: 70).offset(x: 130, y: -70)
            }
            .clipShape(shape)
            .overlay(shape.stroke(.white.opacity(scheme == .light ? 0.10 : 0.07), lineWidth: 1))
            .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
        } else if scheme == .light {
            ZStack {
                Circle().fill(Theme.bordo.opacity(0.35)).frame(width: 220).blur(radius: 60).offset(x: -110, y: -60)
                Circle().fill(Theme.gold.opacity(0.45)).frame(width: 200).blur(radius: 60).offset(x: 120, y: 60)
                shape.fill(.ultraThinMaterial)
                shape.fill(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .clipShape(shape)
            .overlay(shape.stroke(LinearGradient(colors: [.white, Theme.bordo.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
            .shadow(color: Theme.bordo.opacity(0.12), radius: 24, y: 12)
        } else {
            shape.fill(Theme.heroGradient)
        }
    }
}

/// Lists and forms in the app's own colors instead of the system grey/black.
extension View {
    func themedList() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.accent)
            .toolbarBackground(Theme.background, for: .navigationBar)
    }
}
