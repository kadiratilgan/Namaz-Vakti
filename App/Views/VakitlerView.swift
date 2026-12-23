import SwiftUI

/// Home: the current prayer time with the time left until it ends, then today's times.
struct VakitlerView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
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
            if !SharedStore.placeIsSet { noLocationNotice }
            if let status = state.locationIssue {
                Card { Text(Loc.s(status)).font(.footnote).foregroundStyle(Theme.muted) }
                    .transition(.opacity)
            }
            if let issue = state.notificationIssue, state.notif.master {
                Card {
                    Text(Loc.s(issue)).font(.footnote).foregroundStyle(Theme.muted)
                    Button(Loc.s("Tekrar dene")) { state.reschedule() }
                }
            }
            if let m = state.moment(at: now), let t = state.times(for: now) {
                if t.isEstimated || m.isEstimated {
                    Card {
                        VStack(alignment: .leading, spacing: 5) {
                            Label(Loc.s("Tahmini Vakitler"), systemImage: "exclamationmark.triangle.fill").font(.subheadline.bold())
                            Text(Loc.s("Güneş koşulları nedeniyle en yakın geçerli enlem kullanılıyor. Yerel cami takvimini kontrol et."))
                                .font(.footnote).foregroundStyle(Theme.muted)
                        }
                    }
                }
                if t.offsetsLimited {
                    Text(Loc.s("Vakit sırasını korumak için dakika düzeltmeleri sınırlandı.")).font(.footnote).foregroundStyle(Theme.muted)
                }
                Hero(now: now, moment: m)
                TimesList(now: now, times: t, moment: m)
                    .disabled(!SharedStore.placeIsSet)
                if SharedStore.placeIsSet { PrayerTracker(now: now) }
            } else {
                Card { Text(Loc.s("Vakitler hesaplanamadı. Konum ve hesaplama ayarlarını kontrol et.")) }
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

    /// No location yet (permission not given and no city chosen): the times below are only an example
    /// for İstanbul, so say so clearly and offer to choose a city.
    private var noLocationNotice: some View {
        NavigationLink(destination: KonumView()) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill").font(.title3).foregroundStyle(Theme.goldInk)
                VStack(alignment: .leading, spacing: 4) {
                    Text(Loc.s("Konumun Bilinmiyor")).font(.subheadline.weight(.bold)).foregroundStyle(Theme.text)
                    Text(Loc.s("Aşağıdaki vakitler İstanbul içindir. Doğru vakitler için şehrini seç veya konum izni ver."))
                        .font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
                    Text(Loc.s("Şehir Seç")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent).padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.softGold, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct Hero: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @Environment(\.colorScheme) private var scheme
    let now: Date
    let moment: PrayerMoment

    private var light: Bool { scheme == .light }
    private var ink: Color { light ? Theme.deep : Theme.cream }
    private var label: Color { light ? Theme.bordo.opacity(0.75) : Theme.goldText }
    private var countdownStyle: AnyShapeStyle {
        light ? AnyShapeStyle(LinearGradient(colors: [Theme.bordo, Theme.lift], startPoint: .leading, endPoint: .trailing))
              : AnyShapeStyle(Theme.gold)
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Fmt.longDate(now)).font(.subheadline.weight(.semibold))
                    Text(PrayerEngine.hijriString(now, place: state.place)).font(.caption).foregroundStyle(light ? Theme.goldInk : Theme.goldText)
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
        .accessibilityElement(children: .contain)
    }

    /// Smooth ring that fills from the start of the current time to the next one.
    /// A glowing dot marks "now"; the times at both ends are written under the ring.
    private var ring: some View {
        let progress = max(0.005, moment.progress(at: now))
        let lit = light ? Theme.bordo : Theme.gold
        let track = light ? Theme.bordo.opacity(0.10) : Theme.cream.opacity(0.14)
        let grad = AngularGradient(colors: light ? [Theme.lift, Theme.bordo] : [Theme.gold.opacity(0.55), Theme.gold],
                                   center: .center, startAngle: .degrees(0), endAngle: .degrees(360 * progress))
        return VStack(spacing: 6) {
            GeometryReader { g in
                let r = min(g.size.width, g.size.height) / 2
                ZStack {
                    Circle().stroke(track, lineWidth: 12)
                    Circle().trim(from: 0, to: progress)
                        .stroke(grad, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Circle().fill(light ? Color.white : Theme.cream)
                        .frame(width: 8, height: 8)
                        .shadow(color: lit.opacity(0.8), radius: 4)
                        .offset(y: -r + 6)
                        .rotationEffect(.degrees(360 * progress))
                    VStack(spacing: 0) {
                        Text(Fmt.countdown(moment.nextDate.timeIntervalSince(now)))
                            .font(.system(size: 27, weight: .bold, design: .rounded)).monospacedDigit()
                            .foregroundStyle(countdownStyle)
                            .contentTransition(.numericText())
                            .lineLimit(1).minimumScaleFactor(0.6)
                        Text(Loc.s("kaldı")).font(.system(size: 11, weight: .semibold)).foregroundStyle(label)
                    }
                    .padding(.horizontal, 18)
                }
            }
            .frame(width: 132, height: 132)
            Text(Loc.f("%%%d geçti", Int((moment.progress(at: now) * 100).rounded())))
                .font(.caption2.weight(.semibold)).foregroundStyle(label)
        }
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
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    let now: Date
    let times: DayTimes
    let moment: PrayerMoment

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        VStack(alignment: .leading, spacing: 6) {
            Text(Loc.s("Bugünün vakitleri")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                .textCase(.uppercase).padding(.leading, 6)
            VStack(spacing: 0) {
                if now < times.time(.fajr),
                   let previousDay = state.place.calendar.date(byAdding: .day, value: -1, to: times.day),
                   let previous = state.times(for: previousDay) {
                    if moment.currentDay == previous.day && moment.current == .maghrib {
                        row(.maghrib, dayTimes: previous, previous: true)
                    }
                    row(.isha, dayTimes: previous, previous: true)
                    RowDivider()
                }
                ForEach(Array(PrayerKind.allCases.enumerated()), id: \.offset) { i, kind in
                    row(kind, dayTimes: times)
                    if i < PrayerKind.allCases.count - 1 {
                        Rectangle().fill(Theme.line.opacity(0.6)).frame(height: 0.5).padding(.leading, 44)
                    }
                }
            }
            .padding(.vertical, 4).padding(.horizontal, 4)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func row(_ kind: PrayerKind, dayTimes: DayTimes, previous: Bool = false) -> some View {
        let start = dayTimes.time(kind)
        let isNow = kind == moment.current && dayTimes.day == moment.currentDay
        let isNext = kind == moment.next && dayTimes.day == moment.nextDay
        let name = previous ? Loc.f("Dünkü %@", kind.name) : kind.name
        let passed = start < now && !isNow
        let notifOn = state.notif.setting(kind).on
        return HStack(spacing: 10) {
            Image(systemName: kind.symbol).font(.subheadline).foregroundStyle(isNow ? Theme.accent : Theme.goldInk).frame(width: 24)
            Text(name).font(.callout.weight(isNow || isNext ? .bold : .medium)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Theme.text)
            if isNow {
                Text(Loc.s("ŞİMDİ")).font(.system(size: 10, weight: .bold)).padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.bordo, in: Capsule()).foregroundStyle(.white)
            }
            Spacer(minLength: 4)
            Text(dayTimes.formattedTime(kind)).font(.system(.callout, design: .rounded).weight(.bold)).monospacedDigit().foregroundStyle(Theme.text)
            if kind != .sunrise {
                let markDay = dayTimes.day
                let done = state.isPrayed(kind, on: markDay)
                let open = start <= now
                Button {
                    withAnimation(.snappy) { state.togglePrayed(kind, on: markDay) }
                } label: {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(done ? Theme.accent : Theme.muted.opacity(open ? 0.9 : 0.35))
                        .frame(width: 30, height: 32)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .disabled(!SharedStore.placeIsSet || (!open && !done))
                .accessibilityLabel(Loc.f("%@ kılındı", name))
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
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    let now: Date

    /// The chosen city's calendar, so the tracker uses the same days as the prayer times.
    private var cal: Calendar { state.place.calendar }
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
        let _ = appColorTheme // Redraw with the selected colour theme.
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
                            Text(Fmt.weekdayNarrow(day, in: state.place.timeZone))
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
