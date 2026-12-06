import SwiftUI

/// Home: the current prayer time with the time left until it ends, then today's times.
struct VakitlerView: View {
    @EnvironmentObject private var state: AppState
    @AppStorage("heroStyle2") private var heroStyle = 3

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
                    switch heroStyle {
                    case 0: Hero(now: now, moment: m)
                    case 1: HeroTimeline(now: now, moment: m, times: t)
                    case 2: HeroArc(now: now, moment: m)
                    default: HeroSegments(now: now, moment: m, times: t)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { withAnimation(.snappy) { heroStyle = (heroStyle + 1) % 4 } }
                Text(Loc.s("Bugünün vakitleri")).font(.headline).foregroundStyle(Theme.text).padding(.horizontal, 4)
                TimesList(now: now, times: t, moment: m)
            }
        }
    }

    private var header: some View {
        HStack {
            AppBadge(size: 36)
            Text(Loc.s("Namaz Vakti")).font(.title3.bold()).foregroundStyle(Theme.text)
            Spacer()
            NavigationLink(destination: KonumView()) {
                Label(state.place.city, systemImage: "mappin.and.ellipse")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14).frame(minHeight: 36)
                    .background(Theme.card, in: Capsule())
                    .foregroundStyle(Theme.text)
            }
            .accessibilityLabel(Loc.f("Konum: %@", state.place.city))
        }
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
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Fmt.longDate(now)).font(.subheadline.weight(.semibold))
                    Text(PrayerEngine.hijriString(now)).font(.caption).foregroundStyle(light ? Theme.goldInk : Theme.goldText)
                }
                Spacer()
                Text(verbatim: state.calcMethod.badge).font(.caption2.weight(.bold)).tracking(1)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(light ? AnyShapeStyle(.white.opacity(0.55)) : AnyShapeStyle(Theme.cream.opacity(0.14)), in: Capsule())
            }

            HStack(spacing: 18) {
                ring
                VStack(alignment: .leading, spacing: 10) {
                    infoBlock(title: Loc.s("Şu anki vakit"), kind: moment.current, time: moment.currentStart, emphasized: true)
                    Rectangle().fill(light ? Theme.bordo.opacity(0.12) : Theme.cream.opacity(0.18)).frame(height: 1)
                    infoBlock(title: Loc.s("Sıradaki vakit"), kind: moment.next, time: moment.nextDate, emphasized: false)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .foregroundStyle(ink)
        .padding(20)
        .background { HeroBackground() }
        .accessibilityElement(children: .combine)
    }

    /// Ring that fills from the start of the current time to the next one, with the countdown inside.
    private var ring: some View {
        let progress = moment.progress(at: now)
        let track = light ? Theme.bordo.opacity(0.10) : Theme.cream.opacity(0.14)
        let fill = light ? AngularGradient(colors: [Theme.bordo, Color(hex: 0xB5475F), Theme.gold], center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * max(progress, 0.01)))
                         : AngularGradient(colors: [Theme.gold.opacity(0.7), Theme.gold], center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * max(progress, 0.01)))
        return ZStack {
            Circle().stroke(track, lineWidth: 10)
            Circle().trim(from: 0, to: max(progress, 0.01))
                .stroke(fill, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 1) {
                Image(systemName: moment.next.symbol).font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(light ? Theme.bordo : Theme.gold)
                Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                    .font(.system(size: 26, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(countdownStyle)
                    .contentTransition(.numericText())
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(Loc.s(moment.next.untilKey)).font(.system(size: 10, weight: .semibold)).foregroundStyle(label)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 14)
        }
        .frame(width: 138, height: 138)
    }

    private func infoBlock(title: String, kind: PrayerKind, time: Date, emphasized: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption.weight(.medium)).foregroundStyle(label)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: kind.symbol).font(.system(size: emphasized ? 17 : 14, weight: .semibold))
                    .foregroundStyle(light ? Theme.bordo : Theme.gold)
                Text(kind.name).font(.system(size: emphasized ? 28 : 19, weight: .bold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            Text(Fmt.time(time)).font(.system(size: 14, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(label)
        }
    }
}

/// Alternative hero: big centered countdown and a timeline of the day's six times.
private struct HeroTimeline: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.colorScheme) private var scheme
    let now: Date
    let moment: PrayerMoment
    let times: DayTimes

    private var light: Bool { scheme == .light }
    private var ink: Color { light ? Theme.deep : Theme.cream }
    private var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    private var strong: Color { light ? Theme.bordo : Theme.gold }
    private var track: Color { light ? Theme.bordo.opacity(0.12) : Theme.cream.opacity(0.16) }

    var body: some View {
        VStack(spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Fmt.longDate(now)).font(.subheadline.weight(.semibold))
                    Text(PrayerEngine.hijriString(now)).font(.caption).foregroundStyle(light ? Theme.goldInk : Theme.goldText)
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: moment.current.symbol)
                    Text(moment.current.name)
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(light ? AnyShapeStyle(.white.opacity(0.55)) : AnyShapeStyle(Theme.cream.opacity(0.14)), in: Capsule())
            }

            VStack(spacing: 2) {
                Text(Loc.s(moment.next.untilKey)).font(.footnote.weight(.semibold)).foregroundStyle(label)
                Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                    .font(.system(size: 54, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Color(hex: 0xB5475F)], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Theme.gold))
                    .contentTransition(.numericText())
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(verbatim: "\(moment.next.name) · \(Fmt.time(moment.nextDate))")
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            .frame(maxWidth: .infinity)

            timeline
        }
        .foregroundStyle(ink)
        .padding(20)
        .background { HeroBackground() }
        .accessibilityElement(children: .combine)
    }

    /// Six evenly spaced stops; the line fills up to now, the next stop is highlighted.
    private var timeline: some View {
        let kinds = PrayerKind.allCases
        let idx = kinds.firstIndex(of: moment.current) ?? 0
        let isNight = moment.current == .isha && moment.next == .fajr
        // Fraction of the line that is filled: passed stops plus progress inside the current slot.
        let filled: Double = isNight && now < times.time(.fajr) ? 0 : (Double(idx) + moment.progress(at: now)) / Double(kinds.count - 1)
        return VStack(spacing: 6) {
            GeometryReader { g in
                let w = g.size.width
                let step = w / CGFloat(kinds.count)
                let span = w - step
                ZStack(alignment: .topLeading) {
                    Capsule().fill(track).frame(width: span, height: 4).offset(x: step / 2, y: 6)
                    Capsule().fill(LinearGradient(colors: light ? [Theme.bordo, Theme.gold] : [Theme.gold.opacity(0.7), Theme.gold], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(4, span * min(1, filled)), height: 4).offset(x: step / 2, y: 6)
                    ForEach(Array(kinds.enumerated()), id: \.offset) { i, k in
                        let passed = Double(i) <= filled * Double(kinds.count - 1) + 0.0001
                        let next = k == moment.next
                        Circle()
                            .fill(passed ? strong : (light ? Color.white : Color(hex: 0x2A1519)))
                            .overlay(Circle().stroke(next ? Theme.gold : (passed ? strong : track), lineWidth: next ? 3 : 2))
                            .frame(width: next ? 16 : 11, height: next ? 16 : 11)
                            .position(x: step / 2 + CGFloat(i) * step, y: 8)
                    }
                }
            }
            .frame(height: 16)

            HStack(spacing: 0) {
                ForEach(kinds) { k in
                    VStack(spacing: 1) {
                        Text(k.name).font(.system(size: 10, weight: k == moment.next ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(Fmt.time(times.time(k))).font(.system(size: 11, weight: .bold, design: .rounded)).monospacedDigit()
                    }
                    .foregroundStyle(k == moment.next ? strong : ink.opacity(0.8))
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

/// Third style: a half-circle gauge from the current time to the next one, countdown in the middle.
private struct HeroArc: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.colorScheme) private var scheme
    let now: Date
    let moment: PrayerMoment

    private var light: Bool { scheme == .light }
    private var ink: Color { light ? Theme.deep : Theme.cream }
    private var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    private var strong: Color { light ? Theme.bordo : Theme.gold }
    private var track: Color { light ? Theme.bordo.opacity(0.12) : Theme.cream.opacity(0.16) }

    var body: some View {
        let p = moment.progress(at: now)
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(Fmt.longDate(now)).font(.subheadline.weight(.semibold))
                Spacer()
                Text(PrayerEngine.hijriString(now)).font(.caption).foregroundStyle(light ? Theme.goldInk : Theme.goldText)
            }
            ZStack {
                ArcShape().stroke(track, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                ArcShape().trim(from: 0, to: max(0.01, p))
                    .stroke(LinearGradient(colors: light ? [Theme.bordo, Color(hex: 0xB5475F), Theme.gold] : [Theme.gold.opacity(0.6), Theme.gold],
                                           startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 14, lineCap: .round))
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    Text(Loc.s(moment.next.untilKey)).font(.footnote.weight(.semibold)).foregroundStyle(label)
                    Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                        .font(.system(size: 46, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Color(hex: 0xB5475F)], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Theme.gold))
                        .contentTransition(.numericText())
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                .padding(.bottom, 2)
            }
            .frame(height: 150)
            .padding(.horizontal, 10)
            HStack(alignment: .top) {
                end(kind: moment.current, time: moment.currentStart, align: .leading, caption: Loc.s("Şu anki vakit"))
                Spacer()
                end(kind: moment.next, time: moment.nextDate, align: .trailing, caption: Loc.s("Sıradaki vakit"))
            }
        }
        .foregroundStyle(ink)
        .padding(20)
        .background { HeroBackground() }
        .accessibilityElement(children: .combine)
    }

    private func end(kind: PrayerKind, time: Date, align: HorizontalAlignment, caption: String) -> some View {
        VStack(alignment: align, spacing: 1) {
            Text(caption).font(.caption2.weight(.medium)).foregroundStyle(label)
            Label(kind.name, systemImage: kind.symbol).font(.headline.weight(.bold))
                .labelStyle(.titleAndIcon).foregroundStyle(ink)
            Text(Fmt.time(time)).font(.system(size: 13, weight: .semibold, design: .rounded)).monospacedDigit().foregroundStyle(label)
        }
    }
}

/// Upper half of a circle, drawn left to right.
private struct ArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width / 2, rect.height) - 8
        let c = CGPoint(x: rect.midX, y: rect.maxY - 4)
        var p = Path()
        p.addArc(center: c, radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        return p
    }
}

/// Fourth style: big countdown on the left and a day bar whose segments are as long as each time really is.
private struct HeroSegments: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.colorScheme) private var scheme
    let now: Date
    let moment: PrayerMoment
    let times: DayTimes

    private var light: Bool { scheme == .light }
    private var ink: Color { light ? Theme.deep : Theme.cream }
    private var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    private var strong: Color { light ? Theme.bordo : Theme.gold }
    private var track: Color { light ? Theme.bordo.opacity(0.12) : Theme.cream.opacity(0.16) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle().fill(strong).frame(width: 7, height: 7)
                    Text(Loc.f("%@ vakti", moment.current.name)).font(.caption.weight(.bold))
                }
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(light ? AnyShapeStyle(.white.opacity(0.55)) : AnyShapeStyle(Theme.cream.opacity(0.14)), in: Capsule())
                Spacer()
                Text(PrayerEngine.hijriString(now)).font(.caption).foregroundStyle(light ? Theme.goldInk : Theme.goldText)
            }

            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Loc.s(moment.next.untilKey)).font(.footnote.weight(.semibold)).foregroundStyle(label)
                    Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                        .font(.system(size: 50, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Color(hex: 0xB5475F)], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(Theme.gold))
                        .contentTransition(.numericText())
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Image(systemName: moment.next.symbol).font(.title3.weight(.semibold)).foregroundStyle(strong)
                    Text(moment.next.name).font(.headline.weight(.bold))
                    Text(Fmt.time(moment.nextDate)).font(.system(.subheadline, design: .rounded).weight(.semibold)).monospacedDigit()
                        .foregroundStyle(label)
                }
            }

            dayBar
        }
        .foregroundStyle(ink)
        .padding(20)
        .background { HeroBackground() }
        .accessibilityElement(children: .combine)
    }

    /// From today's imsak to tomorrow's imsak; each segment's width is the real length of that time.
    private var dayBar: some View {
        let kinds = PrayerKind.allCases
        let starts = kinds.map { times.time($0) }
        let end = starts[0].addingTimeInterval(86_400)
        let bounds = starts + [end]
        let total = end.timeIntervalSince(starts[0])
        return VStack(spacing: 5) {
            GeometryReader { g in
                HStack(spacing: 3) {
                    ForEach(kinds.indices, id: \.self) { i in
                        let a = bounds[i], b = bounds[i + 1]
                        let frac = now <= a ? 0 : now >= b ? 1 : now.timeIntervalSince(a) / b.timeIntervalSince(a)
                        let w = max(6, (g.size.width - 15) * b.timeIntervalSince(a) / total)
                        ZStack(alignment: .leading) {
                            Capsule().fill(track)
                            Capsule().fill(strong).frame(width: w * frac)
                        }
                        .frame(width: w, height: 8)
                    }
                }
            }
            .frame(height: 8)
            HStack(spacing: 0) {
                ForEach(kinds) { k in
                    VStack(spacing: 1) {
                        Image(systemName: k.symbol).font(.system(size: 10, weight: .semibold))
                        Text(Fmt.time(times.time(k))).font(.system(size: 10, weight: .bold, design: .rounded)).monospacedDigit()
                    }
                    .foregroundStyle(k == moment.next ? strong : ink.opacity(0.7))
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

private struct TimesList: View {
    @EnvironmentObject private var state: AppState
    let now: Date
    let times: DayTimes
    let moment: PrayerMoment

    var body: some View {
        VStack(spacing: 0) {
            ForEach(PrayerKind.allCases) { kind in row(kind) }
        }
        .padding(6)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func row(_ kind: PrayerKind) -> some View {
        let start = times.time(kind)
        let isNow = kind == moment.current && Calendar.current.isDate(moment.currentStart, inSameDayAs: now)
        let isNext = kind == moment.next
        let passed = start < now && !isNow
        let notifOn = state.notif.setting(kind).on
        return HStack(spacing: 12) {
            Image(systemName: kind.symbol).foregroundStyle(isNow ? Theme.accent : Theme.goldInk).frame(width: 26)
            Text(kind.name).font(.body.weight(isNow || isNext ? .bold : .medium)).foregroundStyle(Theme.text)
            if isNow {
                Text(Loc.s("ŞİMDİ")).font(.caption2.weight(.bold)).padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Theme.bordo, in: RoundedRectangle(cornerRadius: 8)).foregroundStyle(.white)
            } else if isNext {
                let left = moment.nextDate.timeIntervalSince(now)
                Text(left > 0 ? Fmt.inRelative(left) : Loc.s("vakit girdi"))
                    .font(.caption2.weight(.semibold)).padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Theme.softGold, in: RoundedRectangle(cornerRadius: 8)).foregroundStyle(Theme.goldInk)
            }
            Spacer()
            Text(Fmt.time(start)).font(.system(.body, design: .rounded).weight(.bold)).monospacedDigit().foregroundStyle(Theme.text)
            Button {
                var n = state.notif
                var s = n.setting(kind)
                s.on.toggle()
                n.perPrayer[kind.rawValue] = s
                state.notif = n
            } label: {
                Image(systemName: notifOn ? "bell.fill" : "bell.slash")
                    .foregroundStyle(notifOn ? Theme.accent : Theme.muted)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Loc.f("%@ bildirimi %@", kind.name, Loc.s(notifOn ? "açık" : "kapalı")))
        }
        .padding(.leading, 8).frame(minHeight: 50)
        .opacity(passed ? 0.55 : 1)
        .background(isNow ? Theme.soft : Color.clear, in: RoundedRectangle(cornerRadius: 16))
    }
}
