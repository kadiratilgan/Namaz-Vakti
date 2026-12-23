import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Colour themes chosen in Settings › Görünüm › Renk Teması. Each one changes the app colours, the widgets
/// and the Home Screen icon together. The mosque shape stays the same. "bordo" is the original look.
enum AppTheme: String, CaseIterable, Identifiable {
    case bordo, zumrut, gece, firuze, kum
    var id: String { rawValue }

    var nameKey: String {
        switch self {
        case .bordo: return "Bordo"
        case .zumrut: return "Zümrüt"
        case .gece: return "Gece Mavisi"
        case .firuze: return "Firuze"
        case .kum: return "Kum"
        }
    }

    /// Alternate icon set in Assets.xcassets (nil = the primary AppIcon).
    var iconName: String? {
        switch self {
        case .bordo: return nil
        case .zumrut: return "AppIcon-Zumrut"
        case .gece: return "AppIcon-Gece"
        case .firuze: return "AppIcon-Firuze"
        case .kum: return "AppIcon-Kum"
        }
    }

    /// Read from the App Group, so the app, the widgets and the watch agree.
    static var current: AppTheme {
        AppTheme(rawValue: SharedStore.defaults.string(forKey: SharedStore.Key.colorTheme) ?? "") ?? .bordo
    }

    var palette: ThemePalette {
        switch self {
        case .bordo:
            return ThemePalette(primary: 0x7A2438, deep: 0x3E0F1C, lift: 0xB5475F, cream: 0xF3E3C3, gold: 0xE0A84B, goldText: 0xE9C78A,
                                darkMosque: 0x8E2C45, iconLightA: 0x7A2438, iconLightB: 0x3E0F1C, iconMosque: 0xF3E3C3, iconGold: 0xE0A84B,
                                lBackground: 0xF7EEEA, lText: 0x3E0F1C, lMuted: 0x745D62, lLine: 0xF1E6E2, lSoft: 0xF7E6E1, lSoftGold: 0xF8E8C8, lGoldInk: 0x8A5A12,
                                dBackground: 0x1A0C10, dCard: 0x2A1519, dMuted: 0xBFA8AC, dLine: 0x3A2228, dSoft: 0x3A1A20, dSoftGold: 0x3A2A12,
                                widgetA: 0x6C1021, widgetB: 0x460F1C, widgetSubDark: 0xD3637A, widgetAccentDark: 0xCB4E67, activity: 0x14090B, widgetGoldLight: 0xF1C675, widgetSubLight: 0xE9C78A)
        case .zumrut:
            return ThemePalette(primary: 0x0E5C49, deep: 0x05271F, lift: 0x2E8A70, cream: 0xF1E7CC, gold: 0xD9A441, goldText: 0xE3C98A,
                                darkMosque: 0x1F7A61, iconLightA: 0x0E5C49, iconLightB: 0x05271F, iconMosque: 0xF1E7CC, iconGold: 0xD9A441,
                                lBackground: 0xEEF4F0, lText: 0x05271F, lMuted: 0x56706A, lLine: 0xE1ECE6, lSoft: 0xE0EEE7, lSoftGold: 0xF5EACB, lGoldInk: 0x7A5510,
                                dBackground: 0x0A1512, dCard: 0x13231E, dMuted: 0xA7BDB5, dLine: 0x22362F, dSoft: 0x17322A, dSoftGold: 0x2E2A14,
                                widgetA: 0x004832, widgetB: 0x0D271F, widgetSubDark: 0x5FB496, widgetAccentDark: 0x72C7A8, activity: 0x06110E, widgetGoldLight: 0xF1CD88, widgetSubLight: 0xECD29C)
        case .gece:
            return ThemePalette(primary: 0x1E3263, deep: 0x0A1431, lift: 0x4A63A8, cream: 0xEEE6D3, gold: 0xE3B45A, goldText: 0xE8CB8C,
                                darkMosque: 0x3A5799, iconLightA: 0x1E3263, iconLightB: 0x0A1431, iconMosque: 0xEEE6D3, iconGold: 0xE3B45A,
                                lBackground: 0xEEF1F7, lText: 0x0A1431, lMuted: 0x5A6380, lLine: 0xE2E6F0, lSoft: 0xE1E7F3, lSoftGold: 0xF7EBCD, lGoldInk: 0x7E5A14,
                                dBackground: 0x0B1020, dCard: 0x151C33, dMuted: 0xAAB3CC, dLine: 0x263052, dSoft: 0x1E2A4C, dSoftGold: 0x2F2A17,
                                widgetA: 0x101E4C, widgetB: 0x121431, widgetSubDark: 0x7F9BE0, widgetAccentDark: 0x9DB4F0, activity: 0x080C18, widgetGoldLight: 0xE3B45A, widgetSubLight: 0xE8CB8C)
        case .firuze:
            // Coral lightened (0xFFB08A) so the countdown stays readable on turquoise.
            return ThemePalette(primary: 0x0F7479, deep: 0x053638, lift: 0x2FA3A8, cream: 0xF4EBDD, gold: 0xFFB08A, goldText: 0xF4C2A6,
                                darkMosque: 0x1C9096, iconLightA: 0x0F7479, iconLightB: 0x053638, iconMosque: 0xF4EBDD, iconGold: 0xFFB08A,
                                lBackground: 0xECF5F4, lText: 0x053638, lMuted: 0x4F6E6F, lLine: 0xDDECEB, lSoft: 0xDDEFEE, lSoftGold: 0xFBE6DA, lGoldInk: 0xA8432A,
                                dBackground: 0x081617, dCard: 0x10262A, dMuted: 0xA3C2C2, dLine: 0x1F3A3D, dSoft: 0x143A3D, dSoftGold: 0x3A2219,
                                widgetA: 0x004D50, widgetB: 0x0D3638, widgetSubDark: 0x58C2C6, widgetAccentDark: 0x7FD6D9, activity: 0x061314, widgetGoldLight: 0xFFD6BD, widgetSubLight: 0xFCE0CD)
        case .kum:
            // Light gold (0xF2CF7E) so the countdown stands out on brown; ivory icon with a brown mosque.
            return ThemePalette(primary: 0x8A5A2B, deep: 0x4A2E14, lift: 0xB07A45, cream: 0xF6EBD3, gold: 0xF2CF7E, goldText: 0xF0D9A8,
                                darkMosque: 0xA8743E, iconLightA: 0xF6EBD3, iconLightB: 0xD9C39C, iconMosque: 0x6B3F22, iconGold: 0xA8741E,
                                lBackground: 0xFAF5EA, lText: 0x3B2414, lMuted: 0x7A6552, lLine: 0xEFE5D2, lSoft: 0xF3E6CC, lSoftGold: 0xF7EBCB, lGoldInk: 0x7A5510,
                                dBackground: 0x17110B, dCard: 0x241A12, dMuted: 0xC4B19B, dLine: 0x3A2C1F, dSoft: 0x3A2A1A, dSoftGold: 0x3A2A12,
                                widgetA: 0x68401C, widgetB: 0x2E1A08, widgetSubDark: 0xD6A257, widgetAccentDark: 0xE8BE78, activity: 0x120D08, widgetGoldLight: 0xFBE0A0, widgetSubLight: 0xF8E3B9)
        }
    }
}

private struct AppColorThemeKey: EnvironmentKey {
    static let defaultValue: AppTheme? = nil
}

extension EnvironmentValues {
    var appColorTheme: AppTheme? {
        get { self[AppColorThemeKey.self] }
        set { self[AppColorThemeKey.self] = newValue }
    }
}

struct ThemePalette {
    let primary, deep, lift, cream, gold, goldText: UInt32
    let darkMosque, iconLightA, iconLightB, iconMosque, iconGold: UInt32
    let lBackground, lText, lMuted, lLine, lSoft, lSoftGold, lGoldInk: UInt32
    let dBackground, dCard, dMuted, dLine, dSoft, dSoftGold: UInt32
    let widgetA, widgetB, widgetSubDark, widgetAccentDark, activity: UInt32
    let widgetGoldLight, widgetSubLight: UInt32
}

/// Brand colours of the selected theme (bordo, cream and gold by default).
enum Theme {
    private static var p: ThemePalette { AppTheme.current.palette }
    static var bordo: Color { Color(hex: p.primary) }
    static var deep: Color { Color(hex: p.deep) }
    /// A lighter shade of the primary colour, for gradients.
    static var lift: Color { Color(hex: p.lift) }
    static var cream: Color { Color(hex: p.cream) }
    static var gold: Color { Color(hex: p.gold) }
    static var goldText: Color { Color(hex: p.goldText) }

    static var heroGradient: LinearGradient { LinearGradient(colors: [bordo, deep], startPoint: .topLeading, endPoint: .bottomTrailing) }

    #if os(iOS)
    static var background: Color { adaptive(light: p.lBackground, dark: p.dBackground) }
    static var card: Color { adaptive(light: 0xFFFFFF, dark: p.dCard) }
    static var text: Color { adaptive(light: p.lText, dark: p.cream) }
    static var muted: Color { adaptive(light: p.lMuted, dark: p.dMuted) }
    static var line: Color { adaptive(light: p.lLine, dark: p.dLine) }
    static var accent: Color { adaptive(light: p.primary, dark: p.gold) }
    static var onAccent: Color { adaptive(light: 0xFFFFFF, dark: p.dBackground) }
    static var soft: Color { adaptive(light: p.lSoft, dark: p.dSoft) }
    static var softGold: Color { adaptive(light: p.lSoftGold, dark: p.dSoftGold) }
    static var goldInk: Color { adaptive(light: p.lGoldInk, dark: p.gold) }

    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
    #else
    static let background = Color.black
    static var card: Color { Color(hex: p.dCard) }
    static let text = Color.white
    static var muted: Color { Color(hex: p.dMuted) }
    static var line: Color { Color(hex: p.dLine) }
    static var accent: Color { gold }
    static var onAccent: Color { Color(hex: p.dBackground) }
    static var soft: Color { Color(hex: p.dSoft) }
    static var softGold: Color { Color(hex: p.dSoftGold) }
    static var goldInk: Color { gold }
    #endif
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

#if os(iOS)
extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
#endif

/// The mosque mark from the app icon, drawn as a SwiftUI shape so it stays crisp at any size.
struct MosqueMark: View {
    var bodyColor: Color = Theme.cream
    var goldColor: Color = Theme.gold
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 100
            func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * s, y: y * s, width: w * s, height: h * s) }
            let cream = GraphicsContext.Shading.color(bodyColor)
            let gold = GraphicsContext.Shading.color(goldColor)
            var body = Path()
            body.addRoundedRect(in: r(15.5, 34, 7, 42), cornerSize: CGSize(width: s, height: s))
            body.addRoundedRect(in: r(77.5, 34, 7, 42), cornerSize: CGSize(width: s, height: s))
            body.move(to: CGPoint(x: 15.5 * s, y: 34 * s)); body.addLine(to: CGPoint(x: 19 * s, y: 21 * s)); body.addLine(to: CGPoint(x: 22.5 * s, y: 34 * s)); body.closeSubpath()
            body.move(to: CGPoint(x: 77.5 * s, y: 34 * s)); body.addLine(to: CGPoint(x: 81 * s, y: 21 * s)); body.addLine(to: CGPoint(x: 84.5 * s, y: 34 * s)); body.closeSubpath()
            var dome = Path()
            dome.move(to: CGPoint(x: 25 * s, y: 76 * s))
            dome.addLine(to: CGPoint(x: 25 * s, y: 60 * s))
            dome.addLine(to: CGPoint(x: 31 * s, y: 60 * s))
            dome.addQuadCurve(to: CGPoint(x: 50 * s, y: 35 * s), control: CGPoint(x: 31 * s, y: 40 * s))
            dome.addQuadCurve(to: CGPoint(x: 69 * s, y: 60 * s), control: CGPoint(x: 69 * s, y: 40 * s))
            dome.addLine(to: CGPoint(x: 75 * s, y: 60 * s))
            dome.addLine(to: CGPoint(x: 75 * s, y: 76 * s))
            dome.closeSubpath()
            var door = Path()
            door.move(to: CGPoint(x: 45.5 * s, y: 76 * s))
            door.addLine(to: CGPoint(x: 45.5 * s, y: 68 * s))
            door.addArc(center: CGPoint(x: 50 * s, y: 68 * s), radius: 4.5 * s, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            door.addLine(to: CGPoint(x: 54.5 * s, y: 76 * s))
            door.closeSubpath()
            dome.addPath(door)
            ctx.fill(body, with: cream)
            ctx.fill(dome, with: cream, style: FillStyle(eoFill: true))
            ctx.fill(Path(roundedRect: r(14, 44, 10, 3.5), cornerRadius: 1.75 * s), with: gold)
            ctx.fill(Path(roundedRect: r(76, 44, 10, 3.5), cornerRadius: 1.75 * s), with: gold)
            ctx.fill(Path(roundedRect: r(48.7, 27.5, 2.6, 8.5), cornerRadius: 0.6 * s), with: gold)
            ctx.fill(Path(ellipseIn: r(47, 22.5, 6, 6)), with: gold)
            ctx.fill(Path(roundedRect: r(12, 79.5, 76, 3), cornerRadius: 1.5 * s), with: gold)
        }
        .accessibilityHidden(true)
    }
}

/// Same look as the app icon: bordo with a cream mosque in light mode, dark grey with a bordo mosque in dark mode.
struct AppBadge: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.appColorTheme) private var appColorTheme
    var size: CGFloat = 36
    var colorTheme: AppTheme? = nil
    var body: some View {
        let p = (colorTheme ?? appColorTheme ?? .current).palette
        let dark = scheme == .dark
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(dark ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x1E1E1E), Color(hex: 0x070707)], startPoint: .top, endPoint: .bottom))
                       : AnyShapeStyle(LinearGradient(colors: [Color(hex: p.iconLightA), Color(hex: p.iconLightB)], startPoint: .topLeading, endPoint: .bottomTrailing)))
            .frame(width: size, height: size)
            .overlay(MosqueMark(bodyColor: dark ? Color(hex: p.darkMosque) : Color(hex: p.iconMosque), goldColor: dark ? Color(hex: p.gold) : Color(hex: p.iconGold)).padding(size * 0.08))
            .overlay {
                if dark { RoundedRectangle(cornerRadius: size * 0.28, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 0.5) }
            }
    }
}
