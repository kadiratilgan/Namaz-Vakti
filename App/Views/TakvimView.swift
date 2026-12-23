import SwiftUI

struct TakvimView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @State private var mode = 0
    @State private var selected = Date()
    @State private var monthAnchor = Date()

    /// The chosen city's calendar: days, "today" and dates all follow that city's time zone.
    private var cal: Calendar {
        var c = state.place.calendar
        c.firstWeekday = 2
        c.locale = Loc.locale
        return c
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        NavigationStack {
            ScreenScroll {
                HStack(alignment: .bottom) {
                    ScreenTitle(title: Loc.s("Takvim"), subtitle: "\(state.place.city) · \(state.calcMethod.name)")
                    Button(Loc.s("Bugün")) { selected = Date(); monthAnchor = Date() }
                        .font(.subheadline.weight(.semibold))
                }
                if !SharedStore.placeIsSet {
                    NavigationLink(destination: KonumView()) {
                        Label(Loc.s("Aşağıdaki vakitler İstanbul içindir. Doğru vakitler için şehrini seç veya konum izni ver."), systemImage: "exclamationmark.triangle")
                            .font(.footnote).foregroundStyle(Theme.goldInk)
                    }
                }
                Picker("", selection: $mode) {
                    Text(Loc.s("Haftalık")).tag(0)
                    Text(Loc.s("Aylık")).tag(1)
                    Text(Loc.s("Yıllık")).tag(2)
                    Text(Loc.s("Ramazan")).tag(3)
                }
                .pickerStyle(.segmented)
                .accessibilityLabel(Loc.s("Takvim görünümü"))

                switch mode {
                case 0:
                    week
                    UpcomingDaysCard(place: state.place)
                case 1: month
                case 2: year
                default: RamazanImsakiye()
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: Week

    private var week: some View {
        let start = cal.dateInterval(of: .weekOfYear, for: selected)?.start ?? selected
        let days = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button { selected = cal.date(byAdding: .day, value: -7, to: selected) ?? selected } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel(Loc.s("Önceki hafta"))
                Spacer()
                Text(verbatim: "\(Fmt.shortDate(days.first ?? start)) – \(Fmt.shortDate(days.last ?? start))").font(.headline)
                Spacer()
                Button { selected = cal.date(byAdding: .day, value: 7, to: selected) ?? selected } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel(Loc.s("Sonraki hafta"))
            }
            .foregroundStyle(Theme.text)
            Card(padding: 8) {
                VStack(spacing: 2) {
                    HStack(spacing: 2) {
                        Text(Loc.s("GÜN")).frame(width: 44, alignment: .leading)
                        ForEach(PrayerKind.allCases) { k in
                            // German "Sonnenaufgang" is too long for the column header.
                            Text((k == .sunrise && Loc.activeLanguage == "de" ? "Sonne" : k.name).uppercased(with: Loc.locale))
                                .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                        }
                    }
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.muted)
                    .padding(.vertical, 6).padding(.horizontal, 6)
                    if days.contains(where: { state.times(onDay: $0)?.isEstimated == true }) {
                        Text(Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.")).font(.caption).foregroundStyle(Theme.muted)
                    }
                    ForEach(days, id: \.self) { day in
                        let today = cal.isDateInToday(day)
                        let t = state.times(onDay: day)
                        HStack(spacing: 2) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(verbatim: "\(cal.component(.day, from: day))").font(.subheadline.bold())
                                Text(Fmt.weekdayShort(day)).font(.caption2.weight(.semibold)).opacity(0.75)
                            }
                            .frame(width: 44, alignment: .leading)
                            ForEach(PrayerKind.allCases) { k in
                                Text(t.map { $0.formattedTime(k) } ?? "–")
                                    .font(.system(.footnote, design: .rounded)).monospacedDigit()
                                    .lineLimit(1).minimumScaleFactor(0.8)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.vertical, 8).padding(.horizontal, 6)
                        .foregroundStyle(today ? Theme.cream : Theme.text)
                        .background(today ? AnyShapeStyle(Theme.heroGradient) : AnyShapeStyle(Color.clear), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    // MARK: Month

    private var month: some View {
        let interval = cal.dateInterval(of: .month, for: monthAnchor)!
        let first = interval.start
        let count = cal.range(of: .day, in: .month, for: first)?.count ?? 30
        let lead = (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        let symbols = cal.veryShortStandaloneWeekdaySymbols
        let ordered = Array(symbols[(cal.firstWeekday - 1)...] + symbols[..<(cal.firstWeekday - 1)])
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
        return VStack(spacing: 12) {
            Card(padding: 10) {
                VStack(spacing: 6) {
                    HStack {
                        Button { monthAnchor = cal.date(byAdding: .month, value: -1, to: monthAnchor) ?? monthAnchor } label: { Image(systemName: "chevron.left") }
                            .accessibilityLabel(Loc.s("Önceki ay"))
                        Spacer()
                        Text(Fmt.monthYear(first)).font(.headline)
                        Spacer()
                        Button { monthAnchor = cal.date(byAdding: .month, value: 1, to: monthAnchor) ?? monthAnchor } label: { Image(systemName: "chevron.right") }
                            .accessibilityLabel(Loc.s("Sonraki ay"))
                    }
                    .foregroundStyle(Theme.text).padding(.horizontal, 6)
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(Array(ordered.enumerated()), id: \.offset) { _, s in
                            Text(s).font(.caption2.bold()).foregroundStyle(Theme.muted)
                        }
                        ForEach(0..<lead, id: \.self) { _ in Color.clear.frame(height: 42) }
                        ForEach(1...count, id: \.self) { n in
                            let day = cal.date(byAdding: .day, value: n - 1, to: first)!
                            let isSel = cal.isDate(day, inSameDayAs: selected)
                            let isToday = cal.isDateInToday(day)
                            Button { selected = day } label: {
                                Text(verbatim: "\(n)").font(.subheadline.weight(isSel || isToday ? .bold : .medium))
                                    .frame(maxWidth: .infinity, minHeight: 42)
                                    .background(isSel ? Theme.bordo : isToday ? Theme.soft : Color.clear, in: RoundedRectangle(cornerRadius: 12))
                                    .foregroundStyle(isSel ? Color.white : Theme.text)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Fmt.longDate(day))
                        }
                    }
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text(Fmt.longDate(selected)).font(.headline).foregroundStyle(Theme.text)
                    Text(PrayerEngine.hijriString(selected, place: state.place)).font(.footnote).foregroundStyle(Theme.muted)
                    if let t = state.times(onDay: selected) {
                        if t.isEstimated { Text(Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.")).font(.caption).foregroundStyle(Theme.muted) }
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                            ForEach(PrayerKind.allCases) { k in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(k.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                                    Text(t.formattedTime(k)).font(.system(.headline, design: .rounded)).monospacedDigit().foregroundStyle(Theme.text)
                                }
                                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.background, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: Year

    private var year: some View {
        let y = cal.component(.year, from: selected)
        let months: [Date] = (1...12).compactMap { cal.date(from: DateComponents(year: y, month: $0, day: 1)) }
        let currentMonth = cal.component(.month, from: Date())
        return Card {
            VStack(spacing: 0) {
                HStack {
                    Text(Loc.s("AY (1.)")).frame(width: 84, alignment: .leading)
                    Text(Loc.s("GÜN UZUNLUĞU"))
                    Spacer()
                    Text(Loc.s("GÜNEŞ")).frame(width: 56, alignment: .trailing)
                    Text(Loc.s("AKŞAM")).frame(width: 56, alignment: .trailing)
                }
                .font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.muted).padding(.bottom, 8)
                if months.contains(where: { state.times(onDay: $0)?.isEstimated == true }) {
                    Text(Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.")).font(.caption).foregroundStyle(Theme.muted)
                }
                ForEach(months, id: \.self) { m in
                    let t = state.times(onDay: m)
                    let rise = t?.time(.sunrise) ?? m, set = t?.time(.maghrib) ?? m
                    let length = set.timeIntervalSince(rise) / (17.5 * 3600)
                    let isCurrent = cal.component(.month, from: m) == currentMonth && cal.component(.year, from: m) == cal.component(.year, from: Date())
                    RowDivider()
                    HStack {
                        Text(Fmt.monthName(m, in: state.place.timeZone)).font(.subheadline.weight(isCurrent ? .bold : .medium))
                            .frame(width: 84, alignment: .leading)
                        GeometryReader { g in
                            Capsule().fill(Theme.line)
                                .overlay(alignment: .leading) {
                                    Capsule().fill(isCurrent ? Theme.accent : Theme.gold).frame(width: g.size.width * min(1, max(0, length)))
                                }
                        }
                        .frame(height: 8)
                        Text(t?.formattedTime(.sunrise) ?? "–").frame(width: 56, alignment: .trailing)
                        Text(t?.formattedTime(.maghrib) ?? "–").frame(width: 56, alignment: .trailing)
                    }
                    .font(.system(.subheadline, design: .rounded)).monospacedDigit()
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: 40)
                }
            }
        }
    }
}

// MARK: - Upcoming important days

/// A religious day or a public holiday, with its name in the three app languages.
struct ImportantDay: Identifiable {
    enum Kind { case kandil, bayram, holiday }
    let date: Date
    let kind: Kind
    let tr: String, en: String, de: String
    var id: String { "\(date.timeIntervalSince1970)-\(tr)" }
    var name: String {
        switch Loc.activeLanguage {
        case "en": return en
        case "de": return de
        default: return tr
        }
    }
    var symbol: String {
        switch kind {
        case .kandil: return "moon.stars.fill"
        case .bayram: return "sparkles"
        case .holiday: return "flag.fill"
        }
    }
}

enum ImportantDays {
    /// Religious days from the hijri calendar (with the user's hijri correction). Holy nights are listed on the
    /// evening they begin, as in the Diyanet calendar.
    private static func religious(on day: Date, place: Place, calendar cal: Calendar) -> [ImportantDay] {
        let h = PrayerEngine.hijriCalendar(for: place)
        let today = h.dateComponents([.month, .day], from: PrayerEngine.hijriDate(day, place: place))
        guard let next = cal.date(byAdding: .day, value: 1, to: day) else { return [] }
        let tomorrow = h.dateComponents([.month, .day], from: PrayerEngine.hijriDate(next, place: place))
        var out: [ImportantDay] = []
        func add(_ k: ImportantDay.Kind, _ tr: String, _ en: String, _ de: String) {
            out.append(ImportantDay(date: day, kind: k, tr: tr, en: en, de: de))
        }
        switch (today.month, today.day) {
        case (1, 1): add(.bayram, "Hicri Yılbaşı", "Islamic New Year", "Islamisches Neujahr")
        case (1, 10): add(.bayram, "Aşure Günü", "Day of Ashura", "Aschura-Tag")
        case (7, 1): add(.bayram, "Üç Aylar Başlıyor", "The Three Holy Months Begin", "Die drei heiligen Monate beginnen")
        case (9, 1): add(.bayram, "Ramazan Başlıyor", "Ramadan Begins", "Ramadan beginnt")
        case (10, 1): add(.bayram, "Ramazan Bayramı", "Eid al-Fitr", "Ramadanfest")
        case (12, 9): add(.bayram, "Arefe", "Day of Arafah", "Arafat-Tag")
        case (12, 10): add(.bayram, "Kurban Bayramı", "Eid al-Adha", "Opferfest")
        default: break
        }
        switch (tomorrow.month, tomorrow.day) {
        case (3, 12): add(.kandil, "Mevlid Kandili", "Mawlid Night", "Mawlid-Nacht")
        case (7, 27): add(.kandil, "Miraç Kandili", "Night of Ascension", "Nacht der Himmelfahrt")
        case (8, 15): add(.kandil, "Berat Kandili", "Night of Barat", "Nacht der Vergebung")
        case (9, 27): add(.kandil, "Kadir Gecesi", "Night of Power", "Nacht der Bestimmung")
        default: break
        }
        // Regaib: the night before the first Friday of Rajab.
        if tomorrow.month == 7, (tomorrow.day ?? 99) <= 7, cal.component(.weekday, from: next) == 6 {
            add(.kandil, "Regaib Kandili", "Night of Raghaib", "Raghaib-Nacht")
        }
        return out
    }

    /// Easter Sunday (Gregorian), needed for most public holidays in Europe.
    private static func easter(_ y: Int, _ cal: Calendar) -> Date? {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4
        let f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31, day = (h + l - 7 * m + 114) % 31 + 1
        return cal.date(from: DateComponents(year: y, month: month, day: day))
    }

    /// Nationwide public holidays for the country of the chosen place (guessed from its time zone).
    private static func holidays(year y: Int, timeZone: String, calendar cal: Calendar) -> [ImportantDay] {
        func d(_ m: Int, _ day: Int) -> Date? { cal.date(from: DateComponents(year: y, month: m, day: day)) }
        func e(_ offset: Int) -> Date? { easter(y, cal).flatMap { cal.date(byAdding: .day, value: offset, to: $0) } }
        typealias H = (Date?, String, String, String)
        let newYear: H = (d(1, 1), "Yılbaşı", "New Year's Day", "Neujahr")
        let labour: H = (d(5, 1), "Emek ve Dayanışma Günü", "Labour Day", "Tag der Arbeit")
        let easterMonday: H = (e(1), "Paskalya Pazartesi", "Easter Monday", "Ostermontag")
        let ascension: H = (e(39), "Göğe Yükseliş Günü", "Ascension Day", "Christi Himmelfahrt")
        let whitMonday: H = (e(50), "Pentekost Pazartesi", "Whit Monday", "Pfingstmontag")
        let xmas: H = (d(12, 25), "Noel", "Christmas Day", "1. Weihnachtstag")
        let boxing: H = (d(12, 26), "Noel'in 2. Günü", "Boxing Day", "2. Weihnachtstag")
        let assumption: H = (d(8, 15), "Meryem Ana Günü", "Assumption Day", "Mariä Himmelfahrt")
        let allSaints: H = (d(11, 1), "Azizler Günü", "All Saints' Day", "Allerheiligen")
        let list: [H]
        switch timeZone {
        case "Europe/Istanbul":
            list = [newYear,
                    (d(4, 23), "Ulusal Egemenlik ve Çocuk Bayramı", "National Sovereignty and Children's Day", "Tag der nationalen Souveränität und des Kindes"),
                    labour,
                    (d(5, 19), "Atatürk'ü Anma, Gençlik ve Spor Bayramı", "Youth and Sports Day", "Tag der Jugend und des Sports"),
                    (d(7, 15), "Demokrasi ve Millî Birlik Günü", "Democracy and National Unity Day", "Tag der Demokratie und nationalen Einheit"),
                    (d(8, 30), "Zafer Bayramı", "Victory Day", "Tag des Sieges"),
                    (d(10, 29), "Cumhuriyet Bayramı", "Republic Day", "Tag der Republik")]
        case "Europe/Berlin", "Europe/Busingen":
            list = [newYear, (e(-2), "Kutsal Cuma", "Good Friday", "Karfreitag"), easterMonday, labour, ascension, whitMonday,
                    (d(10, 3), "Alman Birliği Günü", "German Unity Day", "Tag der Deutschen Einheit"), xmas, boxing]
        case "Europe/Vienna":
            list = [newYear, (d(1, 6), "Epifani", "Epiphany", "Heilige Drei Könige"), easterMonday, labour, ascension, whitMonday,
                    (e(60), "Kutsal Beden Bayramı", "Corpus Christi", "Fronleichnam"), assumption,
                    (d(10, 26), "Avusturya Ulusal Günü", "Austrian National Day", "Nationalfeiertag"), allSaints,
                    (d(12, 8), "Lekesiz Gebelik Bayramı", "Immaculate Conception", "Mariä Empfängnis"), xmas, boxing]
        case "Europe/Amsterdam":
            let kingsDay = d(4, 27).map { cal.component(.weekday, from: $0) == 1 ? cal.date(byAdding: .day, value: -1, to: $0) : $0 } ?? nil
            list = [newYear, easterMonday, (kingsDay, "Kral Günü", "King's Day", "Königstag"), ascension, whitMonday, xmas, boxing]
        case "Europe/Brussels":
            list = [newYear, easterMonday, labour, ascension, whitMonday,
                    (d(7, 21), "Belçika Ulusal Günü", "Belgian National Day", "Belgischer Nationalfeiertag"),
                    assumption, allSaints, (d(11, 11), "Ateşkes Günü", "Armistice Day", "Waffenstillstandstag"), xmas]
        case "Europe/Paris":
            list = [newYear, easterMonday, labour, (d(5, 8), "Zafer Günü", "Victory in Europe Day", "Tag des Sieges"), ascension, whitMonday,
                    (d(7, 14), "Fransa Ulusal Günü", "Bastille Day", "Französischer Nationalfeiertag"),
                    assumption, allSaints, (d(11, 11), "Ateşkes Günü", "Armistice Day", "Waffenstillstandstag"), xmas]
        default:
            list = []
        }
        return list.compactMap { h in h.0.map { ImportantDay(date: $0, kind: .holiday, tr: h.1, en: h.2, de: h.3) } }
    }

    /// The next few important days from today on (today included).
    static func upcoming(place: Place, count: Int = 3) -> [ImportantDay] {
        let cal = place.calendar
        let start = cal.startOfDay(for: Date())
        var out: [ImportantDay] = []
        for offset in 0..<400 where out.count < count + 6 {
            guard let day = cal.date(byAdding: .day, value: offset, to: start) else { break }
            out += religious(on: day, place: place, calendar: cal)
        }
        let y = cal.component(.year, from: start)
        let tz = place.tz ?? TimeZone.current.identifier
        out += (holidays(year: y, timeZone: tz, calendar: cal) + holidays(year: y + 1, timeZone: tz, calendar: cal))
            .filter { $0.date >= start }
        return Array(out.sorted { $0.date < $1.date }.prefix(count))
    }
}

/// One row with the next three important days.
struct UpcomingDaysCard: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let place: Place

    var body: some View {
        let _ = appColorTheme
        let cal = place.calendar
        let today = cal.startOfDay(for: Date())
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(key: "YAKLAŞAN ÖNEMLİ GÜNLER")
            HStack(spacing: 8) {
                ForEach(ImportantDays.upcoming(place: place)) { d in
                    let n = cal.dateComponents([.day], from: today, to: d.date).day ?? 0
                    VStack(alignment: .leading, spacing: 3) {
                        Image(systemName: d.symbol).font(.caption).foregroundStyle(d.kind == .holiday ? Theme.muted : Theme.goldInk)
                        Text(verbatim: d.name).font(.caption.weight(.bold)).foregroundStyle(Theme.text)
                            .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Text(n == 0 ? Loc.s("Bugün") : n == 1 ? Loc.s("Yarın") : Loc.f("%lld gün sonra", n))
                            .font(.caption2.weight(.semibold)).foregroundStyle(Theme.accent)
                        Text(Fmt.shortDate(d.date)).font(.caption2).foregroundStyle(Theme.muted)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
