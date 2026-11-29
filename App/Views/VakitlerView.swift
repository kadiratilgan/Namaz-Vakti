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
    let now: Date
    let moment: PrayerMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Fmt.longDate(now)).font(.subheadline.weight(.semibold))
                    Text(PrayerEngine.hijriString(now)).font(.footnote).foregroundStyle(Theme.goldText)
                }
                Spacer()
                Text(verbatim: state.calcMethod.badge).font(.caption.weight(.semibold)).tracking(1)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Theme.cream.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(Loc.s("Şu anki vakit")).font(.caption.weight(.medium)).foregroundStyle(Theme.goldText)
                Text(moment.current.name).font(.system(size: 44, weight: .bold, design: .rounded))
            }
            Rectangle().fill(Theme.cream.opacity(0.18)).frame(height: 1)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Loc.s("Vaktin çıkmasına kalan")).font(.caption.weight(.medium)).foregroundStyle(Theme.goldText)
                    Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                        .font(.system(size: 36, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(Theme.gold)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(Loc.s("Saat")).font(.caption.weight(.medium)).foregroundStyle(Theme.goldText)
                    Text(Fmt.time(now)).font(.system(size: 22, weight: .semibold, design: .rounded)).monospacedDigit()
                }
            }
            ProgressView(value: moment.progress(at: now)).tint(Theme.gold)
            HStack {
                Text(verbatim: "\(moment.current.name) \(Fmt.time(moment.currentStart))")
                Spacer()
                Text(verbatim: "\(moment.next.name) \(Fmt.time(moment.nextDate))")
            }
            .font(.caption).foregroundStyle(Theme.goldText).monospacedDigit()
        }
        .foregroundStyle(Theme.cream)
        .padding(20)
        .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .combine)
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
