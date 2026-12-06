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
    @AppStorage("dialStyle") private var dialStyle = 1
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
                Menu {
                    Picker(Loc.s("Hesaplama yöntemi"), selection: $state.calcMethod) {
                        ForEach(CalcMethod.allCases) { m in
                            Text(m.name).tag(m)
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(verbatim: state.calcMethod.badge).tracking(1)
                        Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(light ? AnyShapeStyle(.white.opacity(0.55)) : AnyShapeStyle(Theme.cream.opacity(0.14)), in: Capsule())
                }
                .accessibilityLabel(Loc.s("Hesaplama yöntemi"))
            }

            HStack(spacing: 18) {
                Group {
                    switch dialStyle {
                    case 0: ring
                    case 1: clockFace
                    default: segmentRing
                    }
                }
                .contentShape(Circle())
                .onTapGesture { withAnimation(.snappy) { dialStyle = (dialStyle + 1) % 3 } }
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
        .accessibilityElement(children: .contain)
    }

    /// Clock-face dial: 60 ticks that light up from the start of the current time to the next one,
    /// a knob that moves like a clock hand's tip, and the countdown in the middle.
    private var ring: some View {
        let progress = moment.progress(at: now)
        let lit = light ? Theme.bordo : Theme.gold
        let dim = light ? Theme.bordo.opacity(0.14) : Theme.cream.opacity(0.18)
        return GeometryReader { g in
            let size = min(g.size.width, g.size.height)
            let r = size / 2
            ZStack {
                ForEach(0..<60, id: \.self) { i in
                    let major = i % 5 == 0
                    let on = Double(i) / 60 <= progress
                    Capsule()
                        .fill(on ? lit.opacity(major ? 1 : 0.75) : dim)
                        .frame(width: major ? 3 : 1.6, height: major ? 10 : 6)
                        .offset(y: -(r - (major ? 5 : 3)))
                        .rotationEffect(.degrees(Double(i) * 6))
                }
                Circle().trim(from: 0, to: max(progress, 0.002))
                    .stroke(LinearGradient(colors: light ? [Theme.bordo, Theme.gold] : [Theme.gold.opacity(0.6), Theme.gold], startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(16)
                Circle().stroke(dim, lineWidth: 1).padding(16).opacity(0.6)
                // The moving tip, like the end of a clock hand.
                Circle().fill(Theme.gold)
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(light ? Color.white : Color.black.opacity(0.6), lineWidth: 2))
                    .shadow(color: Theme.gold.opacity(0.6), radius: 4)
                    .offset(y: -(r - 16))
                    .rotationEffect(.degrees(360 * progress))
                VStack(spacing: 1) {
                    Image(systemName: moment.next.symbol).font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(lit)
                    Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                        .font(.system(size: 24, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(countdownStyle)
                        .contentTransition(.numericText())
                        .lineLimit(1).minimumScaleFactor(0.6)
                    Text(Loc.s(moment.next.untilKey)).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(label)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 26)
            }
            .frame(width: size, height: size)
        }
        .frame(width: 146, height: 146)
    }

    /// A real clock face showing the time now; the rim is highlighted from the start of the current time to the next one.
    private var clockFace: some View {
        let cal = Calendar.current
        func angle(_ d: Date) -> Double {
            let c = cal.dateComponents(in: Fmt.timeZone, from: d)
            let h = Double((c.hour ?? 0) % 12) + Double(c.minute ?? 0) / 60 + Double(c.second ?? 0) / 3600
            return h / 12
        }
        let a0 = angle(moment.currentStart), a1 = angle(moment.nextDate), aNow = angle(now)
        let lit = light ? Theme.bordo : Theme.gold
        let dim = light ? Theme.bordo.opacity(0.14) : Theme.cream.opacity(0.18)
        let left = moment.nextDate.timeIntervalSince(now)
        return GeometryReader { g in
            let size = min(g.size.width, g.size.height), r = size / 2
            ZStack {
                Circle().fill(light ? Color.white.opacity(0.35) : Color.black.opacity(0.18))
                // Period of the current time on the rim (wraps past 12 if needed).
                Group {
                    if a1 >= a0 {
                        Circle().trim(from: a0, to: a1).stroke(dim, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        Circle().trim(from: a0, to: min(max(aNow, a0), a1)).stroke(lit, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    } else {
                        Circle().trim(from: a0, to: 1).stroke(dim, style: StrokeStyle(lineWidth: 8, lineCap: .butt))
                        Circle().trim(from: 0, to: a1).stroke(dim, style: StrokeStyle(lineWidth: 8, lineCap: .butt))
                        Circle().trim(from: a0, to: aNow >= a0 ? aNow : 1).stroke(lit, style: StrokeStyle(lineWidth: 8, lineCap: .butt))
                        if aNow < a0 { Circle().trim(from: 0, to: aNow).stroke(lit, style: StrokeStyle(lineWidth: 8, lineCap: .butt)) }
                    }
                }
                .rotationEffect(.degrees(-90))
                .padding(4)
                ForEach(0..<12, id: \.self) { i in
                    Capsule().fill(ink.opacity(i % 3 == 0 ? 0.9 : 0.45))
                        .frame(width: i % 3 == 0 ? 2.5 : 1.5, height: i % 3 == 0 ? 9 : 5)
                        .offset(y: -(r - 16))
                        .rotationEffect(.degrees(Double(i) * 30))
                }
                // Next prayer marker on the rim
                Image(systemName: moment.next.symbol).font(.system(size: 9, weight: .bold))
                    .foregroundStyle(light ? .white : .black)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(Theme.gold))
                    .offset(y: -(r - 4))
                    .rotationEffect(.degrees(a1 * 360))
                // Hands
                let h = aNow * 360
                let nc = cal.dateComponents(in: Fmt.timeZone, from: now)
                let m = (Double(nc.minute ?? 0) + Double(nc.second ?? 0) / 60) * 6
                Capsule().fill(ink).frame(width: 3.5, height: r * 0.42).offset(y: -r * 0.21).rotationEffect(.degrees(h))
                Capsule().fill(ink.opacity(0.85)).frame(width: 2.2, height: r * 0.62).offset(y: -r * 0.31).rotationEffect(.degrees(m))
                Circle().fill(Theme.gold).frame(width: 7, height: 7)
                Text(Fmt.countdown(left)).font(.system(size: 13, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(countdownStyle)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(light ? Color.white.opacity(0.7) : Color.black.opacity(0.35)))
                    .offset(y: r * 0.45)
            }
            .frame(width: size, height: size)
        }
        .frame(width: 146, height: 146)
    }

    /// Activity-ring look: a thick ring made of short dashes, filled dashes up to now.
    private var segmentRing: some View {
        let progress = moment.progress(at: now)
        let n = 36
        let lit = light ? Theme.bordo : Theme.gold
        let dim = light ? Theme.bordo.opacity(0.12) : Theme.cream.opacity(0.14)
        return ZStack {
            ForEach(0..<n, id: \.self) { i in
                let on = Double(i) / Double(n) < progress
                let tone = Double(i) / Double(n)
                Circle().trim(from: Double(i) / Double(n) + 0.004, to: Double(i + 1) / Double(n) - 0.004)
                    .stroke(on ? AnyShapeStyle(lit.opacity(0.55 + 0.45 * tone)) : AnyShapeStyle(dim), style: StrokeStyle(lineWidth: 14, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 1) {
                Image(systemName: moment.next.symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(lit)
                Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                    .font(.system(size: 24, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(countdownStyle)
                    .contentTransition(.numericText())
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(Loc.s(moment.next.untilKey)).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(label)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 24)
        }
        .padding(7)
        .frame(width: 146, height: 146)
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
