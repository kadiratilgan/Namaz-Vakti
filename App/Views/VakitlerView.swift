import SwiftUI

/// Home: the current prayer time with the time left until it ends, then today's times.
struct VakitlerView: View {
    @EnvironmentObject private var state: AppState
    @AppStorage("heroDesign") private var heroDesign = 0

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
                Group {
                    switch heroDesign {
                    case 1: HeroSplit(now: now, moment: m, times: t)
                    case 2: HeroSky(now: now, moment: m, times: t)
                    default: HeroRich(now: now, moment: m, times: t)
                    }
                }
                .onTapGesture { withAnimation(.snappy) { heroDesign = (heroDesign + 1) % 3 } }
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

// MARK: - Hero designs (tap the card to switch while we compare)

/// Shared colors and small pieces for the hero designs.
private struct HeroKit {
    let light: Bool
    var ink: Color { light ? Theme.deep : Theme.cream }
    var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    var accent: Color { light ? Theme.bordo : Theme.gold }
    var chip: AnyShapeStyle { light ? AnyShapeStyle(Theme.bordo.opacity(0.10)) : AnyShapeStyle(Theme.cream.opacity(0.13)) }
    var big: AnyShapeStyle {
        light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Color(hex: 0xB5475F)], startPoint: .leading, endPoint: .trailing))
              : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xF3D58A), Theme.gold], startPoint: .top, endPoint: .bottom))
    }

    /// "1:20" + "sa" / "43" + "dk"
    func bigTime(_ left: TimeInterval, size: CGFloat) -> some View {
        let t = max(0, Int(left)), h = t / 3600, m = (t % 3600) / 60, s = t % 60
        return HStack(alignment: .firstTextBaseline, spacing: 3) {
            if h > 0 {
                Text(verbatim: "\(h):" + String(format: "%02d", m)).font(.system(size: size, weight: .bold, design: .rounded))
                Text(Loc.s("sa")).font(.system(size: size * 0.32, weight: .semibold, design: .rounded)).foregroundStyle(label)
            } else {
                Text(verbatim: "\(m)").font(.system(size: size, weight: .bold, design: .rounded))
                Text(Loc.s("dk")).font(.system(size: size * 0.32, weight: .semibold, design: .rounded)).foregroundStyle(label)
                Text(verbatim: String(format: "%02d", s)).font(.system(size: size * 0.32, weight: .semibold, design: .rounded))
                    .foregroundStyle(label.opacity(0.75)).padding(.leading, 2)
            }
        }
        .monospacedDigit().foregroundStyle(big).contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
    }
}

private struct MethodBadge: View {
    @EnvironmentObject private var state: AppState
    let kit: HeroKit
    var body: some View {
        Menu {
            Picker(Loc.s("Hesaplama yöntemi"), selection: $state.calcMethod) {
                ForEach(CalcMethod.allCases) { m in Text(m.name).tag(m) }
            }
        } label: {
            HStack(spacing: 3) {
                Text(verbatim: state.calcMethod.badge).tracking(1)
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
            }
            .font(.caption2.weight(.bold)).foregroundStyle(kit.ink)
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(kit.chip, in: Capsule())
        }
        .accessibilityLabel(Loc.s("Hesaplama yöntemi"))
    }
}

/// A: rich card — mosque watermark, big time left, next prayer pill and five day dots.
private struct HeroRich: View {
    @Environment(\.colorScheme) private var scheme
    let now: Date, moment: PrayerMoment, times: DayTimes
    var body: some View {
        let k = HeroKit(light: scheme == .light)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(Loc.f("%@ vakti", moment.current.name), systemImage: moment.current.symbol)
                    .font(.footnote.weight(.bold)).padding(.horizontal, 10).padding(.vertical, 5).background(k.chip, in: Capsule())
                Spacer()
                MethodBadge(kit: k)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(Loc.s(moment.next.untilKey)).font(.subheadline.weight(.semibold)).foregroundStyle(k.label)
                k.bigTime(moment.nextDate.timeIntervalSince(now), size: 58)
            }
            HStack(spacing: 10) {
                Image(systemName: moment.next.symbol).font(.system(size: 14, weight: .bold))
                    .foregroundStyle(k.light ? .white : .black).frame(width: 30, height: 30).background(Circle().fill(k.accent))
                VStack(alignment: .leading, spacing: 0) {
                    Text(Loc.s("Sıradaki")).font(.system(size: 10, weight: .semibold)).foregroundStyle(k.label)
                    Text(moment.next.name).font(.system(size: 15, weight: .bold, design: .rounded))
                }
                Spacer()
                Text(Fmt.time(moment.nextDate)).font(.system(size: 18, weight: .bold, design: .rounded)).monospacedDigit()
            }
            .padding(6).padding(.trailing, 6)
            .background {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(k.chip)
                        Capsule().fill(k.accent.opacity(k.light ? 0.18 : 0.25)).frame(width: max(44, g.size.width * moment.progress(at: now)))
                    }
                }
            }
            HStack(spacing: 0) {
                ForEach(PrayerKind.allCases.filter { $0 != .sunrise }) { p in
                    let passed = times.time(p) <= now
                    VStack(spacing: 3) {
                        Circle().fill(passed ? k.accent : k.ink.opacity(0.2)).frame(width: 7, height: 7)
                            .overlay(Circle().stroke(Theme.gold, lineWidth: p == moment.next ? 2 : 0).padding(-3))
                        Text(p.name).font(.system(size: 10, weight: p == moment.next ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(passed || p == moment.next ? 1 : 0.6)
                }
            }
        }
        .foregroundStyle(k.ink)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background {
            ZStack(alignment: .bottomTrailing) {
                HeroBackground()
                MosqueMark().frame(width: 150, height: 150).opacity(k.light ? 0.07 : 0.08).offset(x: 20, y: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
    }
}

/// B: split — big time left on the left, the next three times on the right.
private struct HeroSplit: View {
    @Environment(\.colorScheme) private var scheme
    let now: Date, moment: PrayerMoment, times: DayTimes
    var body: some View {
        let k = HeroKit(light: scheme == .light)
        let order = PrayerKind.allCases
        let start = order.firstIndex(of: moment.next) ?? 0
        let upcoming = (0..<3).map { order[(start + $0) % order.count] }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(Fmt.longDate(now)).font(.footnote.weight(.semibold))
                Spacer()
                MethodBadge(kit: k)
            }
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Label(Loc.f("%@ vakti", moment.current.name), systemImage: moment.current.symbol)
                        .font(.caption.weight(.bold)).foregroundStyle(k.label)
                    k.bigTime(moment.nextDate.timeIntervalSince(now), size: 54)
                    Text(Loc.s(moment.next.untilKey)).font(.caption.weight(.semibold)).foregroundStyle(k.label)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Rectangle().fill(k.ink.opacity(0.15)).frame(width: 1, height: 96)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(upcoming.enumerated()), id: \.offset) { i, p in
                        HStack(spacing: 8) {
                            Image(systemName: p.symbol).font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(i == 0 ? k.accent : k.ink.opacity(0.6)).frame(width: 16)
                            Text(p.name).font(.system(size: 14, weight: i == 0 ? .bold : .medium))
                            Spacer(minLength: 4)
                            Text(Fmt.time(times.time(p) < now ? (PrayerEngine.times(for: now.addingTimeInterval(86_400), place: SharedStore.place)?.time(p) ?? times.time(p)) : times.time(p)))
                                .font(.system(size: 14, weight: i == 0 ? .bold : .semibold, design: .rounded)).monospacedDigit()
                        }
                        .opacity(i == 0 ? 1 : 0.75)
                    }
                }
                .frame(width: 128)
            }
            Text(PrayerEngine.hijriString(now)).font(.caption).foregroundStyle(k.label)
        }
        .foregroundStyle(k.ink)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background { HeroBackground() }
    }
}

/// C: sky — the sun travels along an arc from imsak to yatsı, prayer marks on the arc, time left below.
private struct HeroSky: View {
    @Environment(\.colorScheme) private var scheme
    let now: Date, moment: PrayerMoment, times: DayTimes
    var body: some View {
        let k = HeroKit(light: scheme == .light)
        let first = times.time(.fajr), last = times.time(.isha)
        let span = last.timeIntervalSince(first)
        let pos: (Date) -> Double = { d in span > 0 ? min(1, max(0, d.timeIntervalSince(first) / span)) : 0 }
        let nowPos = pos(now)
        let night = now < first || now > last
        VStack(spacing: 8) {
            HStack {
                Label(Loc.f("%@ vakti", moment.current.name), systemImage: moment.current.symbol)
                    .font(.footnote.weight(.bold)).padding(.horizontal, 10).padding(.vertical, 5).background(k.chip, in: Capsule())
                Spacer()
                MethodBadge(kit: k)
            }
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let pt: (Double) -> CGPoint = { t in
                    let a = Double.pi * (1 - t)
                    return CGPoint(x: w / 2 + cos(a) * (w / 2 - 12), y: h - 6 - sin(a) * (h - 18))
                }
                ZStack {
                    Path { p in
                        for i in 0...60 { let q = pt(Double(i) / 60); i == 0 ? p.move(to: q) : p.addLine(to: q) }
                    }
                    .stroke(k.ink.opacity(0.18), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 5]))
                    Path { p in
                        let n = Int(nowPos * 60)
                        if n > 0 { for i in 0...n { let q = pt(Double(i) / 60); i == 0 ? p.move(to: q) : p.addLine(to: q) } }
                    }
                    .stroke(k.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    ForEach(PrayerKind.allCases) { p in
                        let q = pt(pos(times.time(p)))
                        Circle().fill(p == moment.next ? Theme.gold : k.ink.opacity(0.35)).frame(width: 6, height: 6).position(q)
                        Text(p.name).font(.system(size: 9, weight: p == moment.next ? .bold : .medium))
                            .foregroundStyle(p == moment.next ? k.accent : k.ink.opacity(0.6))
                            .position(x: q.x, y: q.y - 12)
                    }
                    if !night {
                        Image(systemName: "sun.max.fill").font(.system(size: 20)).foregroundStyle(Theme.gold)
                            .shadow(color: Theme.gold.opacity(0.7), radius: 8).position(pt(nowPos))
                    }
                    VStack(spacing: 0) {
                        Text(Loc.s(moment.next.untilKey)).font(.caption.weight(.semibold)).foregroundStyle(k.label)
                        k.bigTime(moment.nextDate.timeIntervalSince(now), size: 46)
                        Text(verbatim: "\(moment.next.name) \(Fmt.time(moment.nextDate))").font(.caption.weight(.bold)).monospacedDigit()
                    }
                    .position(x: w / 2, y: h - 34)
                }
            }
            .frame(height: 150)
        }
        .foregroundStyle(k.ink)
        .padding(.horizontal, 18).padding(.vertical, 16)
        .background { HeroBackground() }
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
