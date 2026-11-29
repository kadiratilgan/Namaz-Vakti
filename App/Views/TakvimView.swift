import SwiftUI

struct TakvimView: View {
    @EnvironmentObject private var state: AppState
    @State private var mode = 0
    @State private var selected = Date()
    @State private var monthAnchor = Date()

    private var cal: Calendar {
        var c = Calendar.current
        c.firstWeekday = 2
        c.locale = Loc.locale
        return c
    }

    var body: some View {
        NavigationStack {
            ScreenScroll {
                HStack(alignment: .bottom) {
                    ScreenTitle(title: Loc.s("Takvim"), subtitle: "\(state.place.city) · \(state.calcMethod.name)")
                    Button(Loc.s("Bugün")) { selected = Date(); monthAnchor = Date() }
                        .font(.subheadline.weight(.semibold))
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
                    NamesOfDayCard(date: selected, calendar: cal)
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
                            Text(k.name.uppercased(with: Loc.locale)).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                        }
                    }
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.muted)
                    .padding(.vertical, 6).padding(.horizontal, 6)
                    ForEach(days, id: \.self) { day in
                        let today = cal.isDateInToday(day)
                        let t = state.times(for: day)
                        HStack(spacing: 2) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(verbatim: "\(cal.component(.day, from: day))").font(.subheadline.bold())
                                Text(Fmt.weekdayShort(day)).font(.caption2.weight(.semibold)).opacity(0.75)
                            }
                            .frame(width: 44, alignment: .leading)
                            ForEach(PrayerKind.allCases) { k in
                                Text(t.map { Fmt.time($0.time(k)) } ?? "–")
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
                    Text(PrayerEngine.hijriString(selected)).font(.footnote).foregroundStyle(Theme.muted)
                    if let t = state.times(for: selected) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                            ForEach(PrayerKind.allCases) { k in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(k.name).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
                                    Text(Fmt.time(t.time(k))).font(.system(.headline, design: .rounded)).monospacedDigit().foregroundStyle(Theme.text)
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
                ForEach(months, id: \.self) { m in
                    let t = state.times(for: m)
                    let rise = t?.time(.sunrise) ?? m, set = t?.time(.maghrib) ?? m
                    let length = set.timeIntervalSince(rise) / (17.5 * 3600)
                    let isCurrent = cal.component(.month, from: m) == currentMonth && cal.component(.year, from: m) == cal.component(.year, from: Date())
                    RowDivider()
                    HStack {
                        Text(m.formatted(.dateTime.month(.wide).locale(Loc.locale))).font(.subheadline.weight(isCurrent ? .bold : .medium))
                            .frame(width: 84, alignment: .leading)
                        GeometryReader { g in
                            Capsule().fill(Theme.line)
                                .overlay(alignment: .leading) {
                                    Capsule().fill(isCurrent ? Theme.accent : Theme.gold).frame(width: g.size.width * min(1, max(0, length)))
                                }
                        }
                        .frame(height: 8)
                        Text(Fmt.time(rise)).frame(width: 56, alignment: .trailing)
                        Text(Fmt.time(set)).frame(width: 56, alignment: .trailing)
                    }
                    .font(.system(.subheadline, design: .rounded)).monospacedDigit()
                    .foregroundStyle(Theme.text)
                    .frame(minHeight: 40)
                }
            }
        }
    }
}

// MARK: - Names of the day

/// A traditional Muslim name with its meaning, shown as "names of the day" for newborns.
struct BabyName {
    let name: String
    let tr: String
    let en: String
    let de: String

    var meaning: String {
        switch Loc.activeLanguage {
        case "en": return en
        case "de": return de
        default: return tr
        }
    }
}

enum BabyNames {
    static let boys: [BabyName] = [
        BabyName(name: "Muhammed", tr: "Övülmüş, övgüye layık", en: "Praised, worthy of praise", de: "Gepriesen, des Lobes würdig"),
        BabyName(name: "Ahmet", tr: "Çok övülen", en: "Much praised", de: "Viel gepriesen"),
        BabyName(name: "Mustafa", tr: "Seçilmiş, seçkin", en: "Chosen, select", de: "Auserwählt"),
        BabyName(name: "Ali", tr: "Yüce, yüksek", en: "Exalted, high", de: "Erhaben, hoch"),
        BabyName(name: "Hasan", tr: "Güzel, iyi", en: "Handsome, good", de: "Schön, gut"),
        BabyName(name: "Hüseyin", tr: "Küçük güzel", en: "Little handsome one", de: "Der kleine Schöne"),
        BabyName(name: "Ömer", tr: "Hayat, uzun ömürlü", en: "Life, long-lived", de: "Leben, langlebig"),
        BabyName(name: "Yusuf", tr: "Hz. Yusuf'un adı; Allah artırır", en: "Name of Prophet Joseph; God increases", de: "Name des Propheten Josef; Gott vermehrt"),
        BabyName(name: "İbrahim", tr: "Hz. İbrahim'in adı; milletlerin babası", en: "Name of Prophet Abraham; father of nations", de: "Name des Propheten Abraham; Vater der Völker"),
        BabyName(name: "İsmail", tr: "Hz. İsmail'in adı; Allah işitir", en: "Name of Prophet Ishmael; God hears", de: "Name des Propheten Ismael; Gott hört"),
        BabyName(name: "Davut", tr: "Hz. Davut'un adı; sevilen", en: "Name of Prophet David; beloved", de: "Name des Propheten David; geliebt"),
        BabyName(name: "Süleyman", tr: "Hz. Süleyman'ın adı; barış dolu", en: "Name of Prophet Solomon; peaceful", de: "Name des Propheten Salomo; friedvoll"),
        BabyName(name: "Yunus", tr: "Hz. Yunus'un adı; güvercin", en: "Name of Prophet Jonah; dove", de: "Name des Propheten Jona; Taube"),
        BabyName(name: "Yahya", tr: "Hz. Yahya'nın adı; yaşayan", en: "Name of Prophet John; he lives", de: "Name des Propheten Johannes; er lebt"),
        BabyName(name: "İdris", tr: "Hz. İdris'in adı; çok okuyan, öğreten", en: "Name of Prophet Idris; one who studies and teaches", de: "Name des Propheten Idris; der viel lernt und lehrt"),
        BabyName(name: "Harun", tr: "Hz. Harun'un adı", en: "Name of Prophet Aaron", de: "Name des Propheten Aaron"),
        BabyName(name: "Bilal", tr: "Serinlik, ferahlık; ilk müezzin Hz. Bilal", en: "Freshness; Bilal, the first muezzin", de: "Frische; Bilal, der erste Muezzin"),
        BabyName(name: "Hamza", tr: "Güçlü, aslan gibi", en: "Strong, lion-like", de: "Stark, wie ein Löwe"),
        BabyName(name: "Abdullah", tr: "Allah'ın kulu", en: "Servant of God", de: "Diener Gottes"),
        BabyName(name: "Abdurrahman", tr: "Rahman olan Allah'ın kulu", en: "Servant of the Most Merciful", de: "Diener des Allerbarmers"),
        BabyName(name: "Emin", tr: "Güvenilir, emin", en: "Trustworthy", de: "Vertrauenswürdig"),
        BabyName(name: "Selim", tr: "Sağlam, kusursuz, esen", en: "Sound, flawless, safe", de: "Heil, makellos"),
        BabyName(name: "Kerem", tr: "Cömertlik, iyilik", en: "Generosity, kindness", de: "Großzügigkeit, Güte"),
        BabyName(name: "Halil", tr: "Dost, candan arkadaş", en: "Close friend", de: "Enger Freund"),
        BabyName(name: "Talha", tr: "Bir ağaç türü; cennetle müjdelenen sahabe", en: "A kind of tree; a Companion promised Paradise", de: "Eine Baumart; ein Gefährte, dem das Paradies verheißen wurde"),
        BabyName(name: "Enes", tr: "Yakınlık, dostluk, sevinç", en: "Closeness, friendship, joy", de: "Nähe, Freundschaft, Freude"),
        BabyName(name: "Salih", tr: "İyi, dürüst, yararlı", en: "Righteous, good", de: "Rechtschaffen, gut"),
        BabyName(name: "Furkan", tr: "Hakkı batıldan ayıran; Kur'an'ın bir adı", en: "That which distinguishes right from wrong; a name of the Quran", de: "Das Recht und Unrecht unterscheidet; ein Name des Korans"),
        BabyName(name: "Taha", tr: "Kur'an'da bir sure", en: "A chapter of the Quran", de: "Eine Sure des Korans"),
        BabyName(name: "Yasin", tr: "Kur'an'da bir sure", en: "A chapter of the Quran", de: "Eine Sure des Korans"),
        BabyName(name: "Ensar", tr: "Yardımcılar; Medineli Müslümanlar", en: "Helpers; the Muslims of Medina", de: "Helfer; die Muslime Medinas"),
        BabyName(name: "Mehmet", tr: "Muhammed adının Türkçe söylenişi", en: "Turkish form of Muhammad", de: "Türkische Form von Muhammad"),
        BabyName(name: "Muhsin", tr: "İyilik eden", en: "One who does good", de: "Der Gutes tut"),
        BabyName(name: "Necip", tr: "Soylu, asil", en: "Noble", de: "Edel"),
        BabyName(name: "Rıdvan", tr: "Hoşnutluk, rıza; cennetin bekçisi", en: "Contentment, approval; the keeper of Paradise", de: "Wohlgefallen; der Hüter des Paradieses"),
        BabyName(name: "Tarık", tr: "Sabah yıldızı; Kur'an'da bir sure", en: "Morning star; a chapter of the Quran", de: "Morgenstern; eine Sure des Korans"),
        BabyName(name: "Yasir", tr: "Kolaylaştıran", en: "One who makes things easy", de: "Der es leicht macht"),
        BabyName(name: "Kadir", tr: "Güçlü, kudretli", en: "Powerful, capable", de: "Mächtig, fähig"),
        BabyName(name: "Fatih", tr: "Fetheden, açan", en: "Conqueror, opener", de: "Eroberer, Öffner"),
        BabyName(name: "Arif", tr: "Bilen, irfan sahibi", en: "Knowing, wise", de: "Wissend, weise"),
        BabyName(name: "Zekeriya", tr: "Hz. Zekeriya'nın adı; Allah'ın andığı", en: "Name of Prophet Zechariah; God remembers", de: "Name des Propheten Zacharias; Gott gedenkt"),
        BabyName(name: "Eyüp", tr: "Hz. Eyüp'ün adı; sabrın simgesi", en: "Name of Prophet Job; a symbol of patience", de: "Name des Propheten Hiob; Sinnbild der Geduld")
    ]

    static let girls: [BabyName] = [
        BabyName(name: "Fatma", tr: "Hz. Fâtıma'nın adı; sütten kesilmiş", en: "Name of Fatimah; weaned", de: "Name von Fatima; entwöhnt"),
        BabyName(name: "Ayşe", tr: "Yaşayan, hayat dolu", en: "Living, full of life", de: "Lebendig, voller Leben"),
        BabyName(name: "Hatice", tr: "Hz. Hatice'nin adı; erken doğan", en: "Name of Khadijah; born early", de: "Name von Khadidscha; früh geboren"),
        BabyName(name: "Zeynep", tr: "Güzel kokulu bir ağaç; babasının süsü", en: "A fragrant tree; her father's adornment", de: "Ein duftender Baum; Zierde ihres Vaters"),
        BabyName(name: "Meryem", tr: "Hz. Meryem'in adı; Allah'a adanmış", en: "Name of Mary; devoted to God", de: "Name von Maria; Gott geweiht"),
        BabyName(name: "Rukiye", tr: "Yükselen, ilerleyen", en: "Rising, ascending", de: "Aufsteigend"),
        BabyName(name: "Esma", tr: "Yüce isimler", en: "Exalted names", de: "Erhabene Namen"),
        BabyName(name: "Elif", tr: "Arap alfabesinin ilk harfi; dosdoğru", en: "First letter of the Arabic alphabet; upright", de: "Erster Buchstabe des arabischen Alphabets; aufrecht"),
        BabyName(name: "Emine", tr: "Güvenilir; Peygamberimizin annesinin adı", en: "Trustworthy; name of the Prophet's mother", de: "Vertrauenswürdig; Name der Mutter des Propheten"),
        BabyName(name: "Zehra", tr: "Parlak, aydınlık; Hz. Fâtıma'nın lakabı", en: "Radiant; a title of Fatimah", de: "Strahlend; ein Beiname Fatimas"),
        BabyName(name: "Rabia", tr: "Dördüncü; ilk kadın velilerden Rabia", en: "The fourth; Rabia, the early woman saint", de: "Die Vierte; Rabia, die frühe Heilige"),
        BabyName(name: "Hafsa", tr: "Hz. Hafsa'nın adı; aslan yavrusu", en: "Name of Hafsa; lion cub", de: "Name von Hafsa; Löwenjunges"),
        BabyName(name: "Sümeyye", tr: "İslam'ın ilk şehidi Hz. Sümeyye", en: "Sumayya, the first martyr of Islam", de: "Sumayya, die erste Märtyrerin des Islam"),
        BabyName(name: "Safiye", tr: "Saf, temiz, içten", en: "Pure, sincere", de: "Rein, aufrichtig"),
        BabyName(name: "Ravza", tr: "Bahçe; cennet bahçesi", en: "Garden; a garden of Paradise", de: "Garten; ein Garten des Paradieses"),
        BabyName(name: "Betül", tr: "Kendini Allah'a adamış; Hz. Fâtıma'nın lakabı", en: "Devoted to God; a title of Fatimah", de: "Gott ergeben; ein Beiname Fatimas"),
        BabyName(name: "Büşra", tr: "Müjde, sevinçli haber", en: "Good news", de: "Frohe Botschaft"),
        BabyName(name: "Kevser", tr: "Bolluk; cennette bir havuz; Kur'an'da bir sure", en: "Abundance; a pool in Paradise; a chapter of the Quran", de: "Fülle; ein Becken im Paradies; eine Sure des Korans"),
        BabyName(name: "Selma", tr: "Sağlam, esen, kusursuz", en: "Safe, sound, flawless", de: "Heil, unversehrt"),
        BabyName(name: "Zübeyde", tr: "Öz, seçkin, değerli", en: "Essence, select, precious", de: "Kern, auserlesen, kostbar"),
        BabyName(name: "Nur", tr: "Işık, aydınlık", en: "Light", de: "Licht"),
        BabyName(name: "Feyza", tr: "Bolluk, bereket", en: "Abundance, blessing", de: "Fülle, Segen"),
        BabyName(name: "Hilal", tr: "Yeni ay", en: "Crescent moon", de: "Mondsichel"),
        BabyName(name: "Esra", tr: "Gece yolculuğu; Kur'an'da bir sure", en: "Night journey; a chapter of the Quran", de: "Nachtreise; eine Sure des Korans"),
        BabyName(name: "Merve", tr: "Kâbe yakınındaki Merve tepesi", en: "The hill of Marwa near the Kaaba", de: "Der Hügel Marwa bei der Kaaba"),
        BabyName(name: "Hira", tr: "Peygamberimize ilk vahyin geldiği mağara", en: "The cave where the first revelation came", de: "Die Höhle der ersten Offenbarung"),
        BabyName(name: "Tuba", tr: "Cennette bir ağaç; ne mutlu", en: "A tree in Paradise; blessedness", de: "Ein Baum im Paradies; Glückseligkeit"),
        BabyName(name: "Saliha", tr: "İyi, dürüst, erdemli", en: "Righteous, virtuous", de: "Rechtschaffen, tugendhaft"),
        BabyName(name: "Rumeysa", tr: "Hz. Rumeysa'nın adı; sahabe", en: "Name of Rumaysa, a Companion", de: "Name von Rumaysa, einer Gefährtin"),
        BabyName(name: "Sıddıka", tr: "Çok doğru sözlü; Hz. Ayşe'nin lakabı", en: "Most truthful; a title of Aisha", de: "Die Wahrhaftige; ein Beiname Aischas"),
        BabyName(name: "Hamide", tr: "Övülen, övgüye layık", en: "Praised", de: "Gepriesen"),
        BabyName(name: "Beyza", tr: "Beyaz, ak, temiz", en: "White, pure", de: "Weiß, rein"),
        BabyName(name: "Firdevs", tr: "Cennetin en yüksek katı", en: "The highest level of Paradise", de: "Die höchste Stufe des Paradieses"),
        BabyName(name: "Melek", tr: "Melek", en: "Angel", de: "Engel"),
        BabyName(name: "Sevde", tr: "Hz. Sevde'nin adı; Peygamberimizin eşi", en: "Name of Sawda, wife of the Prophet", de: "Name von Sauda, Frau des Propheten"),
        BabyName(name: "Hacer", tr: "Hz. Hacer'in adı; Hz. İsmail'in annesi", en: "Name of Hagar, mother of Ishmael", de: "Name von Hagar, Mutter Ismaels"),
        BabyName(name: "Nisa", tr: "Kadınlar; Kur'an'da bir sure", en: "Women; a chapter of the Quran", de: "Frauen; eine Sure des Korans"),
        BabyName(name: "Medine", tr: "Peygamberimizin şehri", en: "The Prophet's city", de: "Die Stadt des Propheten"),
        BabyName(name: "Amine", tr: "Güvenilir, emin", en: "Trustworthy", de: "Vertrauenswürdig"),
        BabyName(name: "Şifa", tr: "İyileşme, şifa", en: "Healing", de: "Heilung"),
        BabyName(name: "Huriye", tr: "Cennet kızı, huri gibi", en: "Like a maiden of Paradise", de: "Wie eine Paradiesjungfrau"),
        BabyName(name: "Ümmügülsüm", tr: "Peygamberimizin kızı Hz. Ümmü Gülsüm", en: "Umm Kulthum, the Prophet's daughter", de: "Umm Kulthum, Tochter des Propheten")
    ]

    /// Same pair all day, a different pair every day; boys and girls rotate independently.
    static func ofDay(_ date: Date, calendar: Calendar) -> (boy: BabyName, girl: BabyName) {
        let n = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return (boys[n % boys.count], girls[(n * 7 + 3) % girls.count])
    }
}

struct NamesOfDayCard: View {
    let date: Date
    let calendar: Calendar

    var body: some View {
        let pair = BabyNames.ofDay(date, calendar: calendar)
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(key: "GÜNÜN İSİMLERİ")
            HStack(spacing: 12) {
                tile(pair.boy, label: Loc.s("Erkek"), symbol: "moon.stars.fill")
                tile(pair.girl, label: Loc.s("Kız"), symbol: "sparkle")
            }
            Text(Loc.s("Yeni doğan çocuklar için İslami geleneğimizden güzel anlamlı isimler. Her gün yeni bir çift."))
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func tile(_ n: BabyName, label: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(label, systemImage: symbol).font(.caption.weight(.semibold)).foregroundStyle(Theme.goldInk)
            Text(verbatim: n.name).font(.system(.title2, design: .rounded).bold()).foregroundStyle(Theme.text)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: n.meaning).font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
