import WidgetKit
import SwiftUI

/// Timeline shared by the iPhone widgets and the Apple Watch complications.
struct PrayerEntry: TimelineEntry {
    let date: Date
    let place: Place
    let times: DayTimes?
    let moment: PrayerMoment?
    /// False while the user's location is unknown (no permission, no city chosen): the widgets then ask
    /// for a city instead of showing times for the example city.
    var located: Bool = true
    var colorTheme: AppTheme = .current

    static func make(at date: Date, colorTheme: AppTheme = .current) -> PrayerEntry {
        let place = SharedStore.place
        let times = PrayerEngine.times(for: date, place: place)
        return PrayerEntry(
            date: date, place: place, times: times,
            moment: PrayerEngine.moment(at: date, place: place),
            located: SharedStore.placeIsSet, colorTheme: colorTheme)
    }
}

struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry { .make(at: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(.make(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        var dates: [Date] = [now]
        let place = SharedStore.place
        for day in PrayerEngine.dayAnchors(from: now, place: place, offsets: -1...1) {
            guard let t = PrayerEngine.times(for: day, place: place) else { continue }
            dates += PrayerKind.allCases.map { t.time($0).addingTimeInterval(1) }.filter { $0 > now }
            if let midnight = place.calendar.date(byAdding: .day, value: 1, to: day) {
                let update = midnight.addingTimeInterval(1)
                if update > now { dates.append(update) }
            }
        }
        let colorTheme = AppTheme.current
        let entries = Array(Set(dates)).sorted().prefix(16).map { PrayerEntry.make(at: $0, colorTheme: colorTheme) }
        let refresh = now.addingTimeInterval(6 * 3600)
        completion(Timeline(entries: Array(entries), policy: .after(min(refresh, entries.last?.date ?? refresh))))
    }
}

// MARK: - Views used on both platforms

/// Countdown that the system keeps ticking without new timeline entries.
struct Countdown: View {
    let to: Date
    var body: some View {
        let now = Date()
        Text(timerInterval: now...max(now, to), countsDown: true)
            .monospacedDigit()
    }
}

struct RingProgress: View {
    let progress: Double
    var lineWidth: CGFloat = 6
    var color: Color = Theme.gold
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.25), lineWidth: lineWidth)
            Circle().trim(from: 0, to: progress).stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct AccessoryCircularView: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            ZStack {
                AccessoryWidgetBackground()
                ProgressView(timerInterval: m.currentStart...max(m.currentStart.addingTimeInterval(1), m.nextDate), countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    VStack(spacing: 0) {
                        Text(verbatim: "\(Fmt.minutes(m.nextDate.timeIntervalSince(entry.date)))").font(.system(.body, design: .rounded).bold())
                        Text(verbatim: m.estimatePrefix + m.next.name.prefix(3).uppercased()).font(.system(size: 8, weight: .bold))
                    }
                }
                .progressViewStyle(.circular)
            }
            .widgetAccentable()
        }
    }
}

struct AccessoryRectangularView: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(m.next.name.uppercased(with: Loc.locale)) \(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone))")
                    .font(.headline).widgetAccentable()
                Countdown(to: m.nextDate).font(.body)
                ProgressView(value: m.progress(at: entry.date)).tint(Color(hex: entry.colorTheme.palette.gold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct AccessoryInlineView: View {
    let entry: PrayerEntry
    var body: some View {
        if let m = entry.moment {
            Text(verbatim: "\(m.next.name) \(m.estimatePrefix + Fmt.time(m.nextDate, in: entry.place.timeZone))")
        }
    }
}
