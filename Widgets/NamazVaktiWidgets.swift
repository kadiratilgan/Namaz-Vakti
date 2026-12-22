import WidgetKit
import SwiftUI
import ActivityKit

@main
struct NamazVaktiWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        SixTimesWidget()
        LockTimesWidget()
        LockRingWidget()
        LockHijriWidget()
        PrayerLiveActivity()
    }
}

private extension View {
    func brandBackground() -> some View {
        containerBackground(for: .widget) { WidgetBackground() }
    }
}

/// Follows the system appearance like the app icon: bordo with cream and gold in light mode,
/// near-black with bordo and gold in dark mode.
struct WidgetPalette {
    let light: Bool
    init(_ scheme: ColorScheme) { light = scheme == .light }
    var ink: Color { Theme.cream }
    var sub: Color { light ? Theme.goldText : Color(hex: AppTheme.current.palette.widgetSubDark) }
    var gold: Color { Theme.gold }
    var accent: Color { light ? Theme.gold : Color(hex: AppTheme.current.palette.widgetAccentDark) }
}

private struct WidgetBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if scheme == .light {
            // Same reason as below: iOS adds a light haze, so use a deeper, more saturated bordo than the
            // icon (Theme.heroGradient 0x7A2438 → 0x3E0F1C looked pinkish/washed out on the Home Screen).
            LinearGradient(colors: [Color(hex: AppTheme.current.palette.widgetA), Color(hex: AppTheme.current.palette.widgetB)], startPoint: .topLeading, endPoint: .bottomTrailing)
        } else {
            // iOS lightens the widget surface on the Home Screen, so start darker than the icon to end up
            // at the icon's near-black (was 0x1C1C1C → 0x070707, which looked dark grey).
            LinearGradient(colors: [Color(hex: 0x0A0A0A), Color(hex: 0x000000)], startPoint: .top, endPoint: .bottom)
        }
    }
}

// MARK: - Next prayer (all sizes + Lock Screen)

struct NextPrayerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextPrayer", provider: PrayerProvider()) { entry in
            LocatedOr(entry: entry) { NextPrayerView(entry: entry) }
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
        case .accessoryCircular: LockNextCircular(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular: LockNextRectangular(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .accessoryInline: LockNextInline(entry: entry).containerBackground(for: .widget) { Color.clear }
        case .systemMedium: medium.brandBackground()
        case .systemLarge: large.brandBackground()
        default: small.brandBackground()
        }
    }

    /// Small: city · time left · next prayer. Plain layout without background decoration, so it reads at a glance.
    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let m = entry.moment {
                HStack(spacing: 4) {
                    Image(systemName: "location.fill").font(.system(size: 9, weight: .bold))
                    Text(verbatim: entry.place.city + (entry.moment?.isEstimated == true || entry.times?.isEstimated == true ? " · " + Loc.s("Tahmini") : "")).font(.caption2.weight(.semibold)).lineLimit(1)
                }
                .foregroundStyle(p.sub)
                Spacer(minLength: 0)
                Text(Loc.s(m.next.untilKey)).font(.caption.weight(.medium)).foregroundStyle(p.sub)
                    .lineLimit(1).minimumScaleFactor(0.8)
                Countdown(to: m.nextDate)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(p.gold)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(p.ink.opacity(0.15))
                        Capsule().fill(p.gold).frame(width: max(5, g.size.width * m.progress(at: entry.date)))
                    }
                }
                .frame(height: 4)
                .padding(.bottom, 8)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Image(systemName: m.next.symbol).font(.caption.weight(.semibold)).foregroundStyle(p.gold)
                    Text(m.next.name).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    Text(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone)).font(.system(.subheadline, design: .rounded).weight(.bold)).monospacedDigit()
                }
                .foregroundStyle(p.ink)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        HStack(spacing: 12) {
            if let m = entry.moment {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill").font(.system(size: 9, weight: .bold))
                        Text(verbatim: entry.place.city + (entry.moment?.isEstimated == true || entry.times?.isEstimated == true ? " · " + Loc.s("Tahmini") : "")).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                    }
                    .foregroundStyle(p.sub)
                    Spacer(minLength: 4)
                    Label {
                        Text(m.current.name).font(.system(size: 20, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                    } icon: {
                        Image(systemName: m.current.symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(p.gold)
                    }
                    Spacer(minLength: 4)
                    Text(Loc.s(m.next.untilKey)).font(.system(size: 11, weight: .medium)).foregroundStyle(p.sub).lineLimit(1)
                    Countdown(to: m.nextDate).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(p.gold)
                        .lineLimit(1).minimumScaleFactor(0.6)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(p.ink.opacity(0.15))
                            Capsule().fill(p.gold).frame(width: max(5, g.size.width * m.progress(at: entry.date)))
                        }
                    }
                    .frame(height: 4).padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let t = shownTimes {
                VStack(spacing: 2) {
                    ForEach(PrayerKind.allCases) { k in listRow(k, t) }
                }
                .frame(width: 146)
            }
        }
        .foregroundStyle(p.ink)
    }

    /// After Isha the list switches to tomorrow, so the highlighted Imsak matches the countdown.
    private var shownTimes: DayTimes? {
        guard let m = entry.moment, let t = entry.times else { return entry.times }
        if m.nextDay != t.day, let tomorrow = PrayerEngine.times(for: m.nextDay, place: entry.place) { return tomorrow }
        return t
    }

    private func listRow(_ k: PrayerKind, _ t: DayTimes) -> some View {
        let isNext = k == entry.moment?.next && t.day == entry.moment?.nextDay
        let isToday = entry.place.calendar.isDate(t.day, inSameDayAs: entry.date) || t.day <= entry.date
        let passed = isToday && t.time(k) < entry.date && k != entry.moment?.current
        return HStack(spacing: 6) {
            Image(systemName: k.symbol).font(.system(size: 10, weight: .semibold)).frame(width: 14)
                .foregroundStyle(isNext ? p.gold : p.sub)
            Text(k.name).font(.system(size: 12, weight: isNext ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            Text(t.formattedTime(k, in: entry.place.timeZone)).font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit()
                .foregroundStyle(isNext ? p.gold : p.ink)
        }
        .opacity(passed ? 0.45 : 1)
        .frame(height: 20)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Loc.s("Namaz Vakti")).font(.subheadline.bold())
                Spacer()
                Text(verbatim: entry.place.city + (entry.moment?.isEstimated == true || entry.times?.isEstimated == true ? " · " + Loc.s("Tahmini") : "")).font(.caption).foregroundStyle(p.sub)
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
            if let t = shownTimes {
                VStack(spacing: 2) {
                    ForEach(PrayerKind.allCases) { k in
                        HStack {
                            Text(k.name)
                            Spacer()
                            Text(t.formattedTime(k, in: entry.place.timeZone)).monospacedDigit().fontWeight(.bold)
                        }
                        .font(.subheadline)
                        .foregroundStyle(k == entry.moment?.next ? p.accent : p.ink)
                        .padding(.horizontal, 10).frame(height: 28)
                        .background(k == entry.moment?.current && t.day == entry.moment?.currentDay ? p.gold.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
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
            Text(t.formattedTime(k, in: entry.place.timeZone)).monospacedDigit().fontWeight(.bold)
        }
        .font(.caption)
        .foregroundStyle(k == entry.moment?.next ? p.accent : p.ink)
    }
}

// MARK: - Square widget with all six times

struct SixTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SixTimes", provider: PrayerProvider()) { entry in
            LocatedOr(entry: entry) { SixTimesView(entry: entry).brandBackground() }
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
        if m.nextDay != t.day, let tomorrow = PrayerEngine.times(for: m.nextDay, place: entry.place) {
            return tomorrow
        }
        return t
    }

    var body: some View {
        let full = mode == .fullColor
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Text(verbatim: entry.place.city + (entry.moment?.isEstimated == true || entry.times?.isEstimated == true ? " · " + Loc.s("Tahmini") : "")).font(.caption2.weight(.bold)).lineLimit(1)
                    .foregroundStyle(full ? p.sub : .primary)
                Spacer(minLength: 2)
                if let m = entry.moment {
                    // Live countdown, the same ticking clock as the other widgets (was a static "x sa y dk sonra"
                    // computed when the timeline entry was made, so it lagged and was cut off).
                    Countdown(to: m.nextDate)
                        .font(.system(size: 10, weight: .bold, design: .rounded)).lineLimit(1)
                        .multilineTextAlignment(.center).frame(width: 50)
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
        let isNext = k == entry.moment?.next && t.day == entry.moment?.nextDay
        let isToday = entry.place.calendar.isDate(t.day, inSameDayAs: entry.date) || t.day <= entry.date
        let isNow = k == entry.moment?.current && t.day == entry.moment?.currentDay
        let passed = isToday && t.time(k) < entry.date && !isNow
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        return HStack(spacing: 5) {
            Circle().fill(isNow ? (full ? p.gold : Color.primary) : Color.clear).frame(width: 4, height: 4)
            Text(k.name).font(.system(size: 12, weight: isNext ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            Text(t.formattedTime(k, in: entry.place.timeZone)).font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit()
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

// MARK: - Lock Screen

/// Next prayer: symbol on top, time below, a ring that fills up until the prayer.
struct LockNextCircular: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            Gauge(value: m.progress(at: entry.date)) {
                Image(systemName: m.next.symbol)
            } currentValueLabel: {
                VStack(spacing: -1) {
                    Image(systemName: m.next.symbol).font(.system(size: 11, weight: .semibold)).widgetAccentable()
                    Text(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone)).font(.system(size: 13, weight: .bold, design: .rounded)).monospacedDigit()
                        .minimumScaleFactor(0.6)
                }
            }
            .gaugeStyle(.accessoryCircularCapacity)
        }
    }
}

/// Next prayer with its time, a live countdown and a thin progress bar.
struct LockNextRectangular: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Image(systemName: m.next.symbol).font(.system(size: 13, weight: .semibold)).widgetAccentable()
                    Text(m.next.name).font(.system(size: 15, weight: .bold)).lineLimit(1)
                    Spacer(minLength: 2)
                    Text(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone)).font(.system(size: 15, weight: .bold, design: .rounded)).monospacedDigit()
                }
                Countdown(to: m.nextDate).font(.system(size: 22, weight: .semibold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.7)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.primary.opacity(0.25))
                        Capsule().fill(.primary).frame(width: max(4, g.size.width * m.progress(at: entry.date))).widgetAccentable()
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct LockNextInline: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            Label {
                Text(verbatim: "\(m.next.name) \(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone)) · \(Fmt.inRelative(m.nextDate.timeIntervalSince(entry.date)))")
            } icon: {
                Image(systemName: m.next.symbol)
            }
        }
    }
}

/// Six times in a compact grid; the next one stands out.
struct LockTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockTimes", provider: PrayerProvider()) { entry in
            LocatedOr(entry: entry) { LockTimesView(entry: entry).containerBackground(for: .widget) { Color.clear } }
        }
        .configurationDisplayName(Loc.s("Günün vakitleri"))
        .description(Loc.s("Altı vakit kilit ekranında"))
        .supportedFamilies([.accessoryRectangular])
    }
}

struct LockTimesView: View {
    let entry: PrayerEntry
    private var shown: DayTimes? {
        guard let m = entry.moment, let t = entry.times else { return entry.times }
        if m.nextDay != t.day, let tomorrow = PrayerEngine.times(for: m.nextDay, place: entry.place) { return tomorrow }
        return t
    }
    var body: some View {
        if let t = shown {
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 1) {
                ForEach(0..<3, id: \.self) { row in
                    GridRow {
                        cell(PrayerKind.allCases[row], t)
                        cell(PrayerKind.allCases[row + 3], t)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private func cell(_ k: PrayerKind, _ t: DayTimes) -> some View {
        let next = k == entry.moment?.next && t.day == entry.moment?.nextDay
        return HStack(spacing: 3) {
            Text(k.name).font(.system(size: 12, weight: next ? .heavy : .medium)).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 2)
            Text(t.formattedTime(k, in: entry.place.timeZone)).font(.system(size: 12, weight: next ? .heavy : .semibold, design: .rounded)).monospacedDigit()
        }
        .padding(.horizontal, next ? 3 : 0)
        .background { if next { RoundedRectangle(cornerRadius: 4).stroke(.primary, lineWidth: 1) } }
        .opacity(next || entry.moment == nil ? 1 : 0.8)
        .widgetAccentable(next)
    }
}

/// Countdown ring: minutes left to the next prayer.
struct LockRingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockRing", provider: PrayerProvider()) { entry in
            LocatedOr(entry: entry) { AccessoryCircularView(entry: entry).containerBackground(for: .widget) { Color.clear } }
        }
        .configurationDisplayName(Loc.s("Geri sayım"))
        .description(Loc.s("Sıradaki vakte kalan dakika"))
        .supportedFamilies([.accessoryCircular])
    }
}

/// Hijri date; during Ramadan the day of fasting and iftar time.
struct LockHijriWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockHijri", provider: PrayerProvider()) { entry in
            LockHijriView(entry: entry).containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName(Loc.s("Hicri takvim"))
        .description(Loc.s("Hicri tarih, Ramazan'da iftar vakti"))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockHijriView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry
    private var cal: Calendar { PrayerEngine.hijriCalendar(for: entry.place) }
    private var hDate: Date { PrayerEngine.hijriDate(entry.date, place: entry.place) }
    private var day: Int { cal.component(.day, from: hDate) }
    private var month: String {
        let f = DateFormatter(); f.locale = Loc.locale; f.calendar = cal; f.timeZone = entry.place.timeZone; f.dateFormat = "MMM"
        return f.string(from: hDate)
    }
    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: -2) {
                    Image(systemName: "moon.stars.fill").font(.system(size: 10)).widgetAccentable()
                    Text(verbatim: "\(day)").font(.system(size: 22, weight: .bold, design: .rounded))
                    Text(verbatim: month).font(.system(size: 9, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
                }
            }
        case .accessoryInline:
            Label(PrayerEngine.hijriString(entry.date, place: entry.place), systemImage: "moon.stars")
        default:
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.stars.fill").font(.system(size: 12)).widgetAccentable()
                    Text(PrayerEngine.hijriString(entry.date, place: entry.place)).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                if let rd = PrayerEngine.ramadanDay(entry.date, place: entry.place), let t = entry.times {
                    Text(Loc.f("Ramazan'ın %d. günü", rd)).font(.system(size: 12, weight: .medium))
                    Text(verbatim: "\(PrayerKind.fajr.name) \(t.formattedTime(.fajr, in: entry.place.timeZone)) · \(Loc.s("İftar")) \(t.formattedTime(.maghrib, in: entry.place.timeZone))")
                        .font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                } else {
                    Text(Fmt.longDate(entry.date)).font(.system(size: 12, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
                    if let m = entry.moment {
                        Text(verbatim: "\(m.next.name) \(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone))").font(.system(size: 12, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Live Activity (Lock Screen + Dynamic Island)

struct PrayerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivityAttributes.self) { context in
            let s = context.state
            let current = PrayerKind(rawValue: s.currentKey) ?? .dhuhr
            let next = PrayerKind(rawValue: s.nextKey) ?? .asr
            let stale = context.isStale || s.nextDate <= Date()
            let zone = s.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? SharedStore.place.timeZone
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    AppBadge(size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        if stale {
                            Text(verbatim: context.attributes.city).font(.caption).foregroundStyle(Theme.goldText)
                            Text(Loc.s("Güncellemek için uygulamayı aç.")).font(.headline).foregroundStyle(Theme.cream)
                        } else {
                            Text(Loc.f("%@ vakti devam ediyor", current.name)).font(.caption).foregroundStyle(Theme.goldText)
                            Text(Loc.s(next.untilKey)).font(.headline).foregroundStyle(Theme.cream)
                        }
                    }
                    Spacer()
                    if !stale {
                        Countdown(to: s.nextDate).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(Theme.gold)
                            .multilineTextAlignment(.trailing).frame(maxWidth: 110)
                    }
                }
                if !stale {
                ProgressView(timerInterval: s.currentStart...max(s.currentStart.addingTimeInterval(1), s.nextDate), countsDown: false) {
                    EmptyView()
                } currentValueLabel: { EmptyView() }
                .tint(Theme.gold)
                HStack {
                    Text(verbatim: "\(current.name) \(Fmt.time(s.currentStart, in: zone))")
                    Spacer()
                    Text(verbatim: "\(next.name) \((s.isEstimated == true ? "~" : "") + Fmt.time(s.nextDate, in: zone))")
                }
                .font(.caption).foregroundStyle(Theme.goldText)
                if s.isEstimated == true { Text(Loc.s("Tahmini Vakitler")).font(.caption2).foregroundStyle(Theme.goldText) }
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(hex: AppTheme.current.palette.activity))
            .activitySystemActionForegroundColor(Theme.cream)
        } dynamicIsland: { context in
            let s = context.state
            let next = PrayerKind(rawValue: s.nextKey) ?? .asr
            let stale = context.isStale || s.nextDate <= Date()
            let zone = s.timeZoneID.flatMap(TimeZone.init(identifier:)) ?? SharedStore.place.timeZone
            return DynamicIsland {
                // With "Dynamic Island'da göster" off, the expanded view stays empty as well.
                DynamicIslandExpandedRegion(.leading) {
                    if s.showIsland {
                        if stale { Image(systemName: "arrow.clockwise").foregroundStyle(Theme.gold) }
                        else { Label(next.name, systemImage: next.symbol).font(.headline).foregroundStyle(Theme.gold) }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if s.showIsland && !stale {
                        Countdown(to: s.nextDate).font(.headline).foregroundStyle(Theme.gold).frame(maxWidth: 90)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if s.showIsland {
                        if stale { Text(Loc.s("Güncellemek için uygulamayı aç.")).font(.caption).foregroundStyle(Theme.goldText) }
                        else { Text(verbatim: "\(context.attributes.city) · \(next.name) \((s.isEstimated == true ? "~" : "") + Fmt.time(s.nextDate, in: zone))").font(.caption).foregroundStyle(Theme.goldText) }
                    }
                }
            } compactLeading: {
                // "Dynamic Island'da göster" off: the island stays empty; the countdown is only on the lock screen.
                if s.showIsland { Image(systemName: stale ? "arrow.clockwise" : s.isEstimated == true ? "exclamationmark.triangle" : next.symbol).foregroundStyle(Theme.gold) }
            } compactTrailing: {
                if s.showIsland && !stale {
                    Countdown(to: s.nextDate).font(.caption.bold()).foregroundStyle(Theme.gold).frame(maxWidth: 56)
                }
            } minimal: {
                if s.showIsland { Image(systemName: stale ? "arrow.clockwise" : "clock").foregroundStyle(Theme.gold) }
            }
        }
    }
}

/// Shows the widget, or — while the location is unknown — a short "choose your city" note instead of
/// times for the example city. Tapping it opens the app.
struct LocatedOr<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry
    @ViewBuilder let content: () -> Content

    var body: some View {
        if entry.located {
            content()
        } else {
            switch family {
            case .accessoryCircular:
                Image(systemName: "location.slash").font(.title3)
                    .containerBackground(for: .widget) { Color.clear }
            case .accessoryRectangular, .accessoryInline:
                Label(Loc.s("Şehir Seç"), systemImage: "location.slash")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerBackground(for: .widget) { Color.clear }
            default:
                let p = WidgetPalette(scheme)
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "location.slash.fill").font(.title2).foregroundStyle(p.gold)
                    Spacer(minLength: 0)
                    Text(Loc.s("Konumun Bilinmiyor")).font(.subheadline.weight(.bold)).foregroundStyle(p.ink)
                    Text(Loc.s("Vakitler için uygulamada şehrini seç.")).font(.caption).foregroundStyle(p.sub)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .brandBackground()
            }
        }
    }
}
