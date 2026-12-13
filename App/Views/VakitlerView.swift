import SwiftUI

/// Home: the current prayer time with the time left until it ends, then today's times.
struct VakitlerView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                content(now: context.date)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        ScreenScroll {
            header
            if let m = state.moment(at: now), let t = state.times(for: now) {
                Hero(now: now, moment: m)
                TimesList(now: now, times: t, moment: m)
                PrayerTracker(now: now)
            }
        }
    }

    private var header: some View {
        NavigationLink(destination: KonumView()) {
            HStack(spacing: 10) {
                Image(systemName: "location.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                Text(verbatim: state.place.city).font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 44)
            .background(Theme.card, in: Capsule())
            .foregroundStyle(Theme.text)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Loc.f("Konum: %@", state.place.city))
    }
}

private struct Hero: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.colorScheme) private var scheme
    let now: Date
    let moment: PrayerMoment

    private var light: Bool { scheme == .light }
    private var ink: Color { light ? Theme.deep : Theme.cream }
    private var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    private var countdownStyle: AnyShapeStyle {
        light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Color(hex: 0xB5475F)], startPoint: .leading, endPoint: .trailing))
              : AnyShapeStyle(Theme.gold)
    }

    var body: some View {
        let left = max(0, moment.nextDate.timeIntervalSince(now))
        VStack(alignment: .leading, spacing: 12) {
            // 1) Current prayer time as a chip, method badge on the right.
            HStack {
                Label {
                    Text(Loc.f("%@ vakti", moment.current.name)).font(.footnote.weight(.bold))
                } icon: {
                    Image(systemName: moment.current.symbol).font(.system(size: 12, weight: .bold))
                        .foregroundStyle(light ? Theme.bordo : Theme.gold)
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(chipFill, in: Capsule())
                Spacer()
                Menu {
                    Picker(Loc.s("Hesaplama yöntemi"), selection: $state.calcMethod) {
                        ForEach(CalcMethod.allCases) { m in Text(m.name).tag(m) }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(verbatim: state.calcMethod.badge).tracking(1)
                        Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
                    }
                    .font(.caption2.weight(.bold)).foregroundStyle(ink)
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(chipFill, in: Capsule())
                }
                .accessibilityLabel(Loc.s("Hesaplama yöntemi"))
            }

            // 2) The time left, big and centered: "1 sa 20 dk" / "43 dk", seconds small.
            let total = Int(left.rounded(.down))
            let h = total / 3600, m = (total % 3600) / 60, sec = total % 60
            VStack(spacing: 0) {
                Text(Loc.s(moment.next.untilKey)).font(.subheadline.weight(.semibold)).foregroundStyle(label)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if h > 0 {
                        Text(verbatim: "\(h)").font(.system(size: 64, weight: .bold, design: .rounded))
                        Text(Loc.s("sa")).font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(label)
                            .padding(.trailing, 6)
                    }
                    Text(verbatim: "\(m)").font(.system(size: 64, weight: .bold, design: .rounded))
                    Text(Loc.s("dk")).font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(label)
                    if h == 0 {
                        Text(verbatim: String(format: "%02d", sec)).font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(label.opacity(0.8)).padding(.leading, 4)
                        Text(Loc.s("sn")).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(label.opacity(0.8))
                    }
                }
                .monospacedDigit()
                .foregroundStyle(countdownStyle)
                .contentTransition(.numericText())
                .lineLimit(1).minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)

            // 3) A bar from this prayer time to the next, both ends labelled.
            VStack(spacing: 5) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(chipFill)
                        Capsule().fill(LinearGradient(colors: light ? [Color(hex: 0xB5475F), Theme.bordo] : [Theme.gold.opacity(0.6), Theme.gold],
                                                      startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(8, g.size.width * moment.progress(at: now)))
                    }
                }
                .frame(height: 8)
                HStack {
                    Text(verbatim: "\(moment.current.name) \(Fmt.time(moment.currentStart))")
                    Spacer()
                    Text(verbatim: "\(moment.next.name) \(Fmt.time(moment.nextDate))").fontWeight(.bold)
                }
                .font(.system(size: 13, weight: .semibold, design: .rounded)).monospacedDigit()
            }

            Text(verbatim: "\(Fmt.longDate(now)) · \(PrayerEngine.hijriString(now))")
                .font(.caption).foregroundStyle(label).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background { HeroBackground() }
        .accessibilityElement(children: .contain)
    }

    private var chipFill: AnyShapeStyle {
        light ? AnyShapeStyle(Theme.bordo.opacity(0.10)) : AnyShapeStyle(Theme.cream.opacity(0.14))
    }

    /// "1 sa 20 dk" or "43 dk 12 sn" instead of "00:43:12".
    static func plain(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.down))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? Loc.f("%lld sa %lld dk", h, m) : Loc.f("%lld dk %lld sn", m, sec)
    }
}

private struct TimesList: View {
    @EnvironmentObject private var state: AppState
    let now: Date
    let times: DayTimes
    let moment: PrayerMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Loc.s("Bugünün vakitleri")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                .textCase(.uppercase).padding(.leading, 6)
            VStack(spacing: 0) {
                ForEach(Array(PrayerKind.allCases.enumerated()), id: \.offset) { i, kind in
                    row(kind)
                    if i < PrayerKind.allCases.count - 1 {
                        Rectangle().fill(Theme.line.opacity(0.6)).frame(height: 0.5).padding(.leading, 44)
                    }
                }
            }
            .padding(.vertical, 4).padding(.horizontal, 4)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func row(_ kind: PrayerKind) -> some View {
        let start = times.time(kind)
        let isNow = kind == moment.current && Calendar.current.isDate(moment.currentStart, inSameDayAs: now)
        let isNext = kind == moment.next
        let passed = start < now && !isNow
        let notifOn = state.notif.setting(kind).on
        return HStack(spacing: 10) {
            Image(systemName: kind.symbol).font(.subheadline).foregroundStyle(isNow ? Theme.accent : Theme.goldInk).frame(width: 24)
            Text(kind.name).font(.callout.weight(isNow || isNext ? .bold : .medium)).foregroundStyle(Theme.text)
            if isNow {
                Text(Loc.s("ŞİMDİ")).font(.system(size: 10, weight: .bold)).padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.bordo, in: Capsule()).foregroundStyle(.white)
            } else if isNext {
                let left = moment.nextDate.timeIntervalSince(now)
                Text(left > 0 ? Fmt.inRelative(left) : Loc.s("vakit girdi"))
                    .font(.system(size: 10, weight: .semibold)).padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.softGold, in: Capsule()).foregroundStyle(Theme.goldInk)
            }
            Spacer(minLength: 4)
            Text(Fmt.time(start)).font(.system(.callout, design: .rounded).weight(.bold)).monospacedDigit().foregroundStyle(Theme.text)
            if kind != .sunrise {
                let done = state.isPrayed(kind, on: now)
                let open = start <= now
                Button {
                    withAnimation(.snappy) { state.togglePrayed(kind, on: now) }
                } label: {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(done ? Theme.accent : Theme.muted.opacity(open ? 0.9 : 0.35))
                        .frame(width: 30, height: 32)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .disabled(!open && !done)
                .accessibilityLabel(Loc.f("%@ kılındı", kind.name))
                .accessibilityValue(Loc.s(done ? "açık" : "kapalı"))
            } else {
                Color.clear.frame(width: 30, height: 32)
            }
            Button {
                var n = state.notif
                var s = n.setting(kind)
                s.on.toggle()
                n.perPrayer[kind.rawValue] = s
                state.notif = n
            } label: {
                Image(systemName: notifOn ? "bell.fill" : "bell.slash").font(.footnote)
                    .foregroundStyle(notifOn ? Theme.accent : Theme.muted)
                    .frame(width: 28, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Loc.f("%@ bildirimi %@", kind.name, Loc.s(notifOn ? "açık" : "kapalı")))
        }
        .padding(.leading, 10).frame(height: 40)
        .opacity(passed ? 0.5 : 1)
        .background(isNow ? Theme.soft : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Prayer tracker: today's progress and the last seven days. Data stays on the device.
private struct PrayerTracker: View {
    @EnvironmentObject private var state: AppState
    let now: Date

    private var cal: Calendar { .current }
    private var week: [Date] {
        let today = cal.startOfDay(for: now)
        return (0..<7).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }
    /// Consecutive full days (5/5) up to yesterday, plus today if it is already full.
    private var streak: Int {
        var n = 0
        var day = cal.startOfDay(for: now)
        if state.prayedCount(on: day) < 5 { day = cal.date(byAdding: .day, value: -1, to: day)! }
        while state.prayedCount(on: day) >= 5 {
            n += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return n
    }

    var body: some View {
        let today = state.prayedCount(on: now)
        VStack(alignment: .leading, spacing: 6) {
            Text(Loc.s("Namaz Takibi")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                .textCase(.uppercase).padding(.leading, 6)
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: "\(today)/5").font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(Theme.text)
                        .contentTransition(.numericText())
                    Text(Loc.s(today == 5 ? "Bugün tamam, Allah kabul etsin" : "Bugün kılınan"))
                        .font(.subheadline.weight(.medium)).foregroundStyle(Theme.muted)
                    Spacer()
                    if streak > 0 {
                        Label(Loc.f("%lld gün", streak), systemImage: "flame.fill")
                            .font(.footnote.weight(.bold)).foregroundStyle(Theme.goldInk)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(Theme.softGold, in: Capsule())
                    }
                }
                HStack(spacing: 6) {
                    ForEach(week, id: \.self) { day in
                        let c = state.prayedCount(on: day)
                        let isToday = cal.isDate(day, inSameDayAs: now)
                        VStack(spacing: 5) {
                            VStack(spacing: 2) {
                                ForEach(0..<5, id: \.self) { i in
                                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                                        .fill(4 - i < c ? Theme.accent : Theme.line)
                                        .frame(height: 5)
                                }
                            }
                            .frame(maxWidth: 26)
                            Text(day.formatted(.dateTime.weekday(.narrow).locale(Loc.locale)))
                                .font(.caption2.weight(isToday ? .bold : .medium))
                                .foregroundStyle(isToday ? Theme.accent : Theme.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                Text(Loc.s("Vakit girince listedeki daireye dokunarak işaretle. Veriler yalnızca telefonunda kalır."))
                    .font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}
