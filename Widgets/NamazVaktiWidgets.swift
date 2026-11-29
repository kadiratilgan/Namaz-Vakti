import WidgetKit
import SwiftUI
import ActivityKit

@main
struct NamazVaktiWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        SixTimesWidget()
        PrayerLiveActivity()
    }
}

private extension View {
    func brandBackground() -> some View {
        containerBackground(for: .widget) { WidgetBackground() }
    }
}

/// Follows the system appearance like the app icon: white with bordo in light mode, bordo with cream in dark mode.
struct WidgetPalette {
    let light: Bool
    init(_ scheme: ColorScheme) { light = scheme == .light }
    var ink: Color { light ? Theme.deep : Theme.cream }
    var sub: Color { light ? Theme.bordo.opacity(0.7) : Theme.goldText }
    var gold: Color { light ? Color(hex: 0xC98A2E) : Theme.gold }
    var accent: Color { light ? Theme.bordo : Theme.gold }
}

private struct WidgetBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if scheme == .light {
            LinearGradient(colors: [.white, Color(hex: 0xFBF3F0)], startPoint: .top, endPoint: .bottom)
        } else {
            Theme.heroGradient
        }
    }
}

// MARK: - Next prayer (all sizes + Lock Screen)

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPrayer", provider: PrayerProvider()) { entry in
            NextPrayerView(entry: entry)
        }
        .configurationDisplayName(Loc.s("Sıradaki vakit"))
        .description(Loc.s("Sıradaki vakte kalan süre ve günün vakitleri"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct NextPrayerView: View {
    @Environment(\.colorScheme) private var scheme
    private var p: WidgetPalette { WidgetPalette(scheme) }
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        switch family {
        case .accessoryCircular: AccessoryCircularView(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular: AccessoryRectangularView(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .accessoryInline: AccessoryInlineView(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .systemMedium: medium.brandBackground()
        case .systemLarge: large.brandBackground()
        default: small.brandBackground()
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let m = entry.moment {
                HStack(spacing: 5) {
                    Image(systemName: m.current.symbol).font(.caption2.weight(.bold))
                    Text(verbatim: entry.place.city).font(.caption2.weight(.semibold)).lineLimit(1)
                }
                .foregroundStyle(p.sub)
                Spacer(minLength: 0)
                Text(Loc.s(m.next.untilKey)).font(.caption.weight(.medium)).foregroundStyle(p.ink.opacity(0.75))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Countdown(to: m.nextDate)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(p.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(p.ink.opacity(0.18))
                        Capsule().fill(p.gold).frame(width: max(6, g.size.width * m.progress(at: entry.date)))
                    }
                }
                .frame(height: 5)
                .padding(.bottom, 8)
                HStack(alignment: .firstTextBaseline) {
                    Text(m.next.name).font(.subheadline.weight(.bold))
                    Spacer(minLength: 4)
                    Text(Fmt.time(m.nextDate)).font(.system(.subheadline, design: .rounded).weight(.bold)).monospacedDigit()
                        .foregroundStyle(p.gold)
                }
                .foregroundStyle(p.ink)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .topTrailing) {
            MosqueMark().frame(width: 64, height: 64).colorMultiply(p.light ? Theme.bordo : .white).opacity(p.light ? 0.10 : 0.12).offset(x: 14, y: -10)
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            if let m = entry.moment {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: "\(Loc.s("Şu an")) · \(entry.place.city)").font(.caption).foregroundStyle(p.sub)
                    Text(m.current.name).font(.title3.bold())
                    Spacer(minLength: 0)
                    Text(Loc.s(m.next.untilKey)).font(.caption).foregroundStyle(p.sub)
                    Countdown(to: m.nextDate).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(p.gold)
                }
                .frame(width: 118, alignment: .leading)
            }
            if let t = entry.times {
                Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
                    ForEach(0..<3, id: \.self) { row in
                        GridRow {
                            timeCell(PrayerKind.allCases[row], t)
                            timeCell(PrayerKind.allCases[row + 3], t)
                        }
                    }
                }
            }
        }
        .foregroundStyle(p.ink)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Loc.s("Namaz Vakti")).font(.subheadline.bold())
                Spacer()
                Text(verbatim: entry.place.city).font(.caption).foregroundStyle(p.sub)
            }
            if let m = entry.moment {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading) {
                        Text(Loc.s("Şu anki vakit")).font(.caption).foregroundStyle(p.sub)
                        Text(m.current.name).font(.title2.bold())
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text(Loc.s(m.next.untilKey)).font(.caption).foregroundStyle(p.sub)
                        Countdown(to: m.nextDate).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(p.gold)
                            .multilineTextAlignment(.trailing)
                    }
                }
                ProgressView(value: m.progress(at: entry.date)).tint(p.gold)
            }
            if let t = entry.times {
                VStack(spacing: 2) {
                    ForEach(PrayerKind.allCases) { k in
                        HStack {
                            Text(k.name)
                            Spacer()
                            Text(Fmt.time(t.time(k))).monospacedDigit().fontWeight(.bold)
                        }
                        .font(.subheadline)
                        .foregroundStyle(k == entry.moment?.next ? p.accent : p.ink)
                        .padding(.horizontal, 10).frame(height: 28)
                        .background(k == entry.moment?.current ? p.gold.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
        .foregroundStyle(p.ink)
    }

    private func timeCell(_ k: PrayerKind, _ t: DayTimes) -> some View {
        HStack {
            Text(k.name).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Text(Fmt.time(t.time(k))).monospacedDigit().fontWeight(.bold)
        }
        .font(.caption)
        .foregroundStyle(k == entry.moment?.next ? p.accent : p.ink)
    }
}

// MARK: - Square widget with all six times

struct SixTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SixTimes", provider: PrayerProvider()) { entry in
            SixTimesView(entry: entry).brandBackground()
        }
        .configurationDisplayName(Loc.s("Günün vakitleri"))
        .description(Loc.s("Altı vakit küçük bir karede"))
        .supportedFamilies([.systemSmall])
    }
}

struct SixTimesView: View {
    @Environment(\.colorScheme) private var scheme
    private var p: WidgetPalette { WidgetPalette(scheme) }
    @Environment(\.widgetRenderingMode) private var mode
    let entry: PrayerEntry

    /// After Isha the list switches to tomorrow, so the highlighted Imsak matches the countdown.
    private var shown: DayTimes? {
        guard let m = entry.moment, let t = entry.times else { return entry.times }
        if m.nextDate > t.time(.isha), let tomorrow = PrayerEngine.times(for: m.nextDate, place: entry.place) {
            return tomorrow
        }
        return t
    }

    var body: some View {
        let full = mode == .fullColor
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Text(verbatim: entry.place.city).font(.caption2.weight(.bold)).lineLimit(1)
                    .foregroundStyle(full ? p.sub : .primary)
                Spacer(minLength: 2)
                if let m = entry.moment {
                    Text(Fmt.inRelative(m.nextDate.timeIntervalSince(entry.date)))
                        .font(.system(size: 9, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background { if full { Capsule().fill(p.ink.opacity(0.14)) } }
                        .foregroundStyle(full ? p.ink : .primary)
                        .widgetAccentable()
                }
            }
            if let t = shown {
                VStack(spacing: 1) {
                    ForEach(PrayerKind.allCases) { k in row(k, t, full: full) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func row(_ k: PrayerKind, _ t: DayTimes, full: Bool) -> some View {
        let isNext = k == entry.moment?.next
        let isToday = Calendar.current.isDate(t.day, inSameDayAs: entry.date) || t.day <= entry.date
        let isNow = isToday && k == entry.moment?.current
        let passed = isToday && t.time(k) < entry.date && !isNow
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return HStack(spacing: 5) {
            Circle().fill(isNow ? (full ? p.gold : Color.primary) : Color.clear).frame(width: 4, height: 4)
            Text(k.name).font(.system(size: 12, weight: isNext ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            Text(Fmt.time(t.time(k))).font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit()
        }
        .foregroundStyle(full ? (isNext ? p.accent : p.ink) : Color.primary)
        .opacity(passed ? 0.45 : 1)
        .padding(.horizontal, 5).frame(height: 18)
        .background {
            // In the clear / tinted styles a filled background turns into a white block, so outline it instead.
            if isNext {
                if full { shape.fill(p.gold.opacity(0.2)) } else { shape.stroke(Color.primary.opacity(0.6), lineWidth: 1) }
            }
        }
        .widgetAccentable(isNext)
    }
}

// MARK: - Live Activity (Lock Screen + Dynamic Island)

struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            let s = context.state
            let current = PrayerKind(rawValue: s.currentKey) ?? .dhuhr
            let next = PrayerKind(rawValue: s.nextKey) ?? .asr
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    AppBadge(size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Loc.f("%@ vakti devam ediyor", current.name)).font(.caption).foregroundStyle(Theme.goldText)
                        Text(Loc.s(next.untilKey)).font(.headline).foregroundStyle(Theme.cream)
                    }
                    Spacer()
                    Countdown(to: s.nextDate).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Theme.gold)
                        .multilineTextAlignment(.trailing).frame(maxWidth: 110)
                }
                ProgressView(timerInterval: s.currentStart...max(s.currentStart.addingTimeInterval(1), s.nextDate), countsDown: false) {
                    EmptyView()
                } currentValueLabel: { EmptyView() }
                .tint(Theme.gold)
                HStack {
                    Text(verbatim: "\(current.name) \(Fmt.time(s.currentStart))")
                    Spacer()
                    Text(verbatim: "\(next.name) \(Fmt.time(s.nextDate))")
                }
                .font(.caption).foregroundStyle(Theme.goldText)
            }
            .padding(16)
            .activityBackgroundTint(Color(hex: 0x14090B))
            .activitySystemActionForegroundColor(Theme.cream)
        } dynamicIsland: { context in
            let s = context.state
            let next = PrayerKind(rawValue: s.nextKey) ?? .asr
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(next.name, systemImage: next.symbol).font(.headline).foregroundStyle(Theme.gold)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(to: s.nextDate).font(.headline).foregroundStyle(Theme.gold).frame(maxWidth: 90)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(verbatim: "\(context.attributes.city) · \(next.name) \(Fmt.time(s.nextDate))").font(.caption).foregroundStyle(Theme.goldText)
                }
            } compactLeading: {
                Image(systemName: next.symbol).foregroundStyle(Theme.gold)
            } compactTrailing: {
                Countdown(to: s.nextDate).font(.caption.bold()).foregroundStyle(Theme.gold).frame(maxWidth: 56)
            } minimal: {
                Image(systemName: "clock").foregroundStyle(Theme.gold)
            }
        }
    }
}
