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
                    EsmaOfDayCard(date: selected, calendar: cal)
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

// MARK: - Esmaü'l-Hüsnâ of the day

/// One of the 99 beautiful names of Allah (in the order narrated by Tirmidhi).
struct EsmaName {
    let number: Int
    let name: String
    let arabic: String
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

enum EsmaulHusna {
    static let all: [EsmaName] = [
        EsmaName(number: 1, name: "Allah", arabic: "اللّٰهُ", tr: "Eşi benzeri olmayan, bütün güzel isimleri kendinde toplayan yüce Allah", en: "God, the One who unites all the beautiful names", de: "Gott, der alle schönen Namen in sich vereint"),
        EsmaName(number: 2, name: "Er-Rahmân", arabic: "الرَّحْمٰنُ", tr: "Dünyada bütün yaratılmışlara merhamet eden", en: "The Most Compassionate, merciful to all creation", de: "Der Allerbarmer, barmherzig zu aller Schöpfung"),
        EsmaName(number: 3, name: "Er-Rahîm", arabic: "الرَّحِيمُ", tr: "Ahirette müminlere merhamet eden", en: "The Most Merciful to the believers", de: "Der Barmherzige gegenüber den Gläubigen"),
        EsmaName(number: 4, name: "El-Melik", arabic: "الْمَلِكُ", tr: "Mülkün gerçek sahibi ve hükümdarı", en: "The King, the true Sovereign", de: "Der König, der wahre Herrscher"),
        EsmaName(number: 5, name: "El-Kuddûs", arabic: "الْقُدُّوسُ", tr: "Her türlü eksiklikten uzak, tertemiz", en: "The Most Holy, free of all imperfection", de: "Der Heilige, frei von jedem Makel"),
        EsmaName(number: 6, name: "Es-Selâm", arabic: "السَّلَامُ", tr: "Esenlik veren, her tehlikeden selamete çıkaran", en: "The Source of Peace and safety", de: "Der Friede, Quelle der Sicherheit"),
        EsmaName(number: 7, name: "El-Mü'min", arabic: "الْمُؤْمِنُ", tr: "Güven veren, imanı nasip eden", en: "The Giver of Security and faith", de: "Der Sicherheit und Glauben schenkt"),
        EsmaName(number: 8, name: "El-Müheymin", arabic: "الْمُهَيْمِنُ", tr: "Her şeyi gözetip koruyan", en: "The Guardian over all things", de: "Der über alles wacht"),
        EsmaName(number: 9, name: "El-Azîz", arabic: "الْعَزِيزُ", tr: "İzzet sahibi, yenilmesi imkânsız", en: "The Almighty, the Invincible", de: "Der Allmächtige, der Unbesiegbare"),
        EsmaName(number: 10, name: "El-Cebbâr", arabic: "الْجَبَّارُ", tr: "Dilediğini yaptıran, kırıkları onaran", en: "The Compeller, who mends what is broken", de: "Der Bezwingende, der Gebrochenes heilt"),
        EsmaName(number: 11, name: "El-Mütekebbir", arabic: "الْمُتَكَبِّرُ", tr: "Büyüklükte eşi olmayan", en: "The Supreme in Greatness", de: "Der in seiner Größe Erhabene"),
        EsmaName(number: 12, name: "El-Hâlık", arabic: "الْخَالِقُ", tr: "Yoktan var eden", en: "The Creator", de: "Der Schöpfer"),
        EsmaName(number: 13, name: "El-Bâri'", arabic: "الْبَارِئُ", tr: "Her şeyi kusursuz ve uyumlu yaratan", en: "The Maker, who creates in perfect harmony", de: "Der Erschaffer in vollkommener Harmonie"),
        EsmaName(number: 14, name: "El-Musavvir", arabic: "الْمُصَوِّرُ", tr: "Her şeye bir şekil veren", en: "The Fashioner of forms", de: "Der Gestalter der Formen"),
        EsmaName(number: 15, name: "El-Gaffâr", arabic: "الْغَفَّارُ", tr: "Günahları çokça bağışlayan", en: "The Ever-Forgiving", de: "Der immer wieder Vergebende"),
        EsmaName(number: 16, name: "El-Kahhâr", arabic: "الْقَهَّارُ", tr: "Her şeye galip gelen", en: "The Subduer", de: "Der Bezwinger"),
        EsmaName(number: 17, name: "El-Vehhâb", arabic: "الْوَهَّابُ", tr: "Karşılıksız bol bol veren", en: "The Bestower of gifts", de: "Der reichlich Schenkende"),
        EsmaName(number: 18, name: "Er-Rezzâk", arabic: "الرَّزَّاقُ", tr: "Bütün canlıların rızkını veren", en: "The Provider", de: "Der Versorger"),
        EsmaName(number: 19, name: "El-Fettâh", arabic: "الْفَتَّاحُ", tr: "Darlıkları açan, hayır kapılarını açan", en: "The Opener", de: "Der Öffnende"),
        EsmaName(number: 20, name: "El-Alîm", arabic: "الْعَلِيمُ", tr: "Her şeyi bilen", en: "The All-Knowing", de: "Der Allwissende"),
        EsmaName(number: 21, name: "El-Kâbıd", arabic: "الْقَابِضُ", tr: "Dilediğine darlık veren", en: "The Withholder", de: "Der Zurückhaltende"),
        EsmaName(number: 22, name: "El-Bâsıt", arabic: "الْبَاسِطُ", tr: "Dilediğine bolluk veren", en: "The Extender of plenty", de: "Der reichlich Gewährende"),
        EsmaName(number: 23, name: "El-Hâfıd", arabic: "الْخَافِضُ", tr: "Dilediğini alçaltan", en: "The Abaser", de: "Der Erniedrigende"),
        EsmaName(number: 24, name: "Er-Râfi'", arabic: "الرَّافِعُ", tr: "Dilediğini yükselten", en: "The Exalter", de: "Der Erhöhende"),
        EsmaName(number: 25, name: "El-Muizz", arabic: "الْمُعِزُّ", tr: "Dilediğini aziz kılan", en: "The Bestower of honour", de: "Der Ehre Verleihende"),
        EsmaName(number: 26, name: "El-Müzill", arabic: "الْمُذِلُّ", tr: "Dilediğini zelil kılan", en: "The Humbler", de: "Der Demütigende"),
        EsmaName(number: 27, name: "Es-Semî'", arabic: "السَّمِيعُ", tr: "Her şeyi işiten", en: "The All-Hearing", de: "Der Allhörende"),
        EsmaName(number: 28, name: "El-Basîr", arabic: "الْبَصِيرُ", tr: "Her şeyi gören", en: "The All-Seeing", de: "Der Allsehende"),
        EsmaName(number: 29, name: "El-Hakem", arabic: "الْحَكَمُ", tr: "Hakkı yerine getiren hüküm sahibi", en: "The Judge", de: "Der Richter"),
        EsmaName(number: 30, name: "El-Adl", arabic: "الْعَدْلُ", tr: "Mutlak adalet sahibi", en: "The Utterly Just", de: "Der vollkommen Gerechte"),
        EsmaName(number: 31, name: "El-Latîf", arabic: "اللَّطِيفُ", tr: "Lütfu bol, en ince işleri bilen", en: "The Subtle, the Gentle", de: "Der Feinfühlige, der Gütige"),
        EsmaName(number: 32, name: "El-Habîr", arabic: "الْخَبِيرُ", tr: "Her şeyin iç yüzünden haberdar", en: "The All-Aware", de: "Der Kundige"),
        EsmaName(number: 33, name: "El-Halîm", arabic: "الْحَلِيمُ", tr: "Cezada acele etmeyen, yumuşak davranan", en: "The Forbearing", de: "Der Nachsichtige"),
        EsmaName(number: 34, name: "El-Azîm", arabic: "الْعَظِيمُ", tr: "Pek yüce, azamet sahibi", en: "The Magnificent", de: "Der Gewaltige"),
        EsmaName(number: 35, name: "El-Gafûr", arabic: "الْغَفُورُ", tr: "Affı ve bağışlaması bol", en: "The All-Forgiving", de: "Der Verzeihende"),
        EsmaName(number: 36, name: "Eş-Şekûr", arabic: "الشَّكُورُ", tr: "Az amele çok karşılık veren", en: "The Appreciative", de: "Der Anerkennende"),
        EsmaName(number: 37, name: "El-Aliyy", arabic: "الْعَلِيُّ", tr: "Yüceler yücesi", en: "The Most High", de: "Der Höchste"),
        EsmaName(number: 38, name: "El-Kebîr", arabic: "الْكَبِيرُ", tr: "Büyüklükte eşsiz", en: "The Most Great", de: "Der Große"),
        EsmaName(number: 39, name: "El-Hafîz", arabic: "الْحَفِيظُ", tr: "Her şeyi koruyup gözeten", en: "The Preserver", de: "Der Bewahrer"),
        EsmaName(number: 40, name: "El-Mukît", arabic: "الْمُقِيتُ", tr: "Her canlının gıdasını veren", en: "The Nourisher", de: "Der Ernährer"),
        EsmaName(number: 41, name: "El-Hasîb", arabic: "الْحَسِيبُ", tr: "Herkesin hesabını gören, kuluna yeten", en: "The Reckoner, the Sufficient", de: "Der Abrechnende, der Genügende"),
        EsmaName(number: 42, name: "El-Celîl", arabic: "الْجَلِيلُ", tr: "Celal ve azamet sahibi", en: "The Majestic", de: "Der Majestätische"),
        EsmaName(number: 43, name: "El-Kerîm", arabic: "الْكَرِيمُ", tr: "İkramı ve cömertliği bol", en: "The Generous", de: "Der Edelmütige"),
        EsmaName(number: 44, name: "Er-Rakîb", arabic: "الرَّقِيبُ", tr: "Her an gözeten", en: "The Watchful", de: "Der Wachsame"),
        EsmaName(number: 45, name: "El-Mucîb", arabic: "الْمُجِيبُ", tr: "Duaları kabul eden", en: "The Responsive, who answers prayers", de: "Der Erhörende"),
        EsmaName(number: 46, name: "El-Vâsi'", arabic: "الْوَاسِعُ", tr: "Rahmeti ve ilmi her şeyi kuşatan", en: "The All-Encompassing", de: "Der Allumfassende"),
        EsmaName(number: 47, name: "El-Hakîm", arabic: "الْحَكِيمُ", tr: "Her işi hikmetli", en: "The All-Wise", de: "Der Allweise"),
        EsmaName(number: 48, name: "El-Vedûd", arabic: "الْوَدُودُ", tr: "Kullarını seven, sevilmeye layık", en: "The Loving", de: "Der Liebevolle"),
        EsmaName(number: 49, name: "El-Mecîd", arabic: "الْمَجِيدُ", tr: "Şanı yüce, şerefi büyük", en: "The Glorious", de: "Der Ruhmreiche"),
        EsmaName(number: 50, name: "El-Bâis", arabic: "الْبَاعِثُ", tr: "Ölüleri dirilten", en: "The Resurrector", de: "Der Auferweckende"),
        EsmaName(number: 51, name: "Eş-Şehîd", arabic: "الشَّهِيدُ", tr: "Her şeye şahit", en: "The Witness", de: "Der Zeuge"),
        EsmaName(number: 52, name: "El-Hak", arabic: "الْحَقُّ", tr: "Varlığı hiç değişmeyen, gerçeğin ta kendisi", en: "The Truth", de: "Die Wahrheit"),
        EsmaName(number: 53, name: "El-Vekîl", arabic: "الْوَكِيلُ", tr: "Kendisine güvenenlerin işini en iyi gören", en: "The Trustee", de: "Der Sachwalter"),
        EsmaName(number: 54, name: "El-Kaviyy", arabic: "الْقَوِيُّ", tr: "Çok güçlü", en: "The Strong", de: "Der Starke"),
        EsmaName(number: 55, name: "El-Metîn", arabic: "الْمَتِينُ", tr: "Gücünde sarsılmaz", en: "The Firm", de: "Der Feste"),
        EsmaName(number: 56, name: "El-Veliyy", arabic: "الْوَلِيُّ", tr: "Müminlerin dostu ve yardımcısı", en: "The Protecting Friend", de: "Der schützende Freund"),
        EsmaName(number: 57, name: "El-Hamîd", arabic: "الْحَمِيدُ", tr: "Her türlü övgüye layık", en: "The Praiseworthy", de: "Der Preiswürdige"),
        EsmaName(number: 58, name: "El-Muhsî", arabic: "الْمُحْصِي", tr: "Her şeyin sayısını bilen", en: "The Accounter of all things", de: "Der alles Erfassende"),
        EsmaName(number: 59, name: "El-Mübdi'", arabic: "الْمُبْدِئُ", tr: "Örneksiz ilk kez yaratan", en: "The Originator", de: "Der Urheber"),
        EsmaName(number: 60, name: "El-Muîd", arabic: "الْمُعِيدُ", tr: "Yok ettiğini yeniden yaratan", en: "The Restorer", de: "Der Wiederherstellende"),
        EsmaName(number: 61, name: "El-Muhyî", arabic: "الْمُحْيِي", tr: "Hayat veren", en: "The Giver of Life", de: "Der Lebensspender"),
        EsmaName(number: 62, name: "El-Mümît", arabic: "الْمُمِيتُ", tr: "Ölümü yaratan", en: "The Taker of Life", de: "Der sterben lässt"),
        EsmaName(number: 63, name: "El-Hayy", arabic: "الْحَيُّ", tr: "Ezelî ve ebedî hayat sahibi", en: "The Ever-Living", de: "Der Lebendige"),
        EsmaName(number: 64, name: "El-Kayyûm", arabic: "الْقَيُّومُ", tr: "Her şeyi ayakta tutan", en: "The Self-Subsisting Sustainer", de: "Der Beständige, der alles erhält"),
        EsmaName(number: 65, name: "El-Vâcid", arabic: "الْوَاجِدُ", tr: "Dilediğini dilediği an bulan", en: "The Finder", de: "Der Findende"),
        EsmaName(number: 66, name: "El-Mâcid", arabic: "الْمَاجِدُ", tr: "Şanı ve kadri büyük", en: "The Noble", de: "Der Edle"),
        EsmaName(number: 67, name: "El-Vâhid", arabic: "الْوَاحِدُ", tr: "Tek, eşi ve benzeri olmayan", en: "The One", de: "Der Eine"),
        EsmaName(number: 68, name: "Es-Samed", arabic: "الصَّمَدُ", tr: "Hiçbir şeye muhtaç olmayan, her şeyin ona muhtaç olduğu", en: "The Eternal Refuge", de: "Der Unabhängige, an den sich alle wenden"),
        EsmaName(number: 69, name: "El-Kâdir", arabic: "الْقَادِرُ", tr: "Her şeye gücü yeten", en: "The All-Able", de: "Der Fähige"),
        EsmaName(number: 70, name: "El-Muktedir", arabic: "الْمُقْتَدِرُ", tr: "Kudretini dilediği gibi kullanan", en: "The All-Powerful", de: "Der Machtvolle"),
        EsmaName(number: 71, name: "El-Mukaddim", arabic: "الْمُقَدِّمُ", tr: "Dilediğini öne alan", en: "The Expediter", de: "Der Voranstellende"),
        EsmaName(number: 72, name: "El-Muahhir", arabic: "الْمُؤَخِّرُ", tr: "Dilediğini geriye bırakan", en: "The Delayer", de: "Der Zurückstellende"),
        EsmaName(number: 73, name: "El-Evvel", arabic: "الْأَوَّلُ", tr: "Başlangıcı olmayan", en: "The First", de: "Der Erste"),
        EsmaName(number: 74, name: "El-Âhir", arabic: "الْآخِرُ", tr: "Sonu olmayan", en: "The Last", de: "Der Letzte"),
        EsmaName(number: 75, name: "Ez-Zâhir", arabic: "الظَّاهِرُ", tr: "Varlığı apaçık", en: "The Manifest", de: "Der Offenbare"),
        EsmaName(number: 76, name: "El-Bâtın", arabic: "الْبَاطِنُ", tr: "Zatının hakikati gizli", en: "The Hidden", de: "Der Verborgene"),
        EsmaName(number: 77, name: "El-Vâlî", arabic: "الْوَالِي", tr: "Bütün kâinatı yöneten", en: "The Governor of all", de: "Der Lenker"),
        EsmaName(number: 78, name: "El-Müteâlî", arabic: "الْمُتَعَالِي", tr: "Her şeyden yüce", en: "The Most Exalted", de: "Der Erhabene"),
        EsmaName(number: 79, name: "El-Berr", arabic: "الْبَرُّ", tr: "İyiliği ve ihsanı bol", en: "The Source of Goodness", de: "Der Gütige"),
        EsmaName(number: 80, name: "Et-Tevvâb", arabic: "التَّوَّابُ", tr: "Tövbeleri kabul eden", en: "The Accepter of Repentance", de: "Der die Reue Annehmende"),
        EsmaName(number: 81, name: "El-Müntekim", arabic: "الْمُنْتَقِمُ", tr: "Zalimleri cezalandıran", en: "The Avenger of wrongdoing", de: "Der Vergelter"),
        EsmaName(number: 82, name: "El-Afüvv", arabic: "الْعَفُوُّ", tr: "Affı çok olan", en: "The Pardoner", de: "Der Tilgende, der verzeiht"),
        EsmaName(number: 83, name: "Er-Raûf", arabic: "الرَّؤُوفُ", tr: "Çok şefkatli", en: "The Most Kind", de: "Der Gnädige"),
        EsmaName(number: 84, name: "Mâlikü'l-Mülk", arabic: "مَالِكُ الْمُلْكِ", tr: "Mülkün ebedî sahibi", en: "Owner of All Sovereignty", de: "Besitzer aller Herrschaft"),
        EsmaName(number: 85, name: "Zü'l-Celâli ve'l-İkrâm", arabic: "ذُو الْجَلَالِ وَالْإِكْرَامِ", tr: "Celal ve ikram sahibi", en: "Lord of Majesty and Generosity", de: "Herr der Majestät und Ehre"),
        EsmaName(number: 86, name: "El-Muksit", arabic: "الْمُقْسِطُ", tr: "Her işi adaletle yapan", en: "The Equitable", de: "Der gerecht Handelnde"),
        EsmaName(number: 87, name: "El-Câmi'", arabic: "الْجَامِعُ", tr: "Dilediğini bir araya getiren", en: "The Gatherer", de: "Der Versammelnde"),
        EsmaName(number: 88, name: "El-Ganiyy", arabic: "الْغَنِيُّ", tr: "Hiçbir şeye muhtaç olmayan", en: "The Self-Sufficient", de: "Der Unbedürftige"),
        EsmaName(number: 89, name: "El-Muğnî", arabic: "الْمُغْنِي", tr: "Dilediğini zengin eden", en: "The Enricher", de: "Der reich Machende"),
        EsmaName(number: 90, name: "El-Mâni'", arabic: "الْمَانِعُ", tr: "Dilemediği şeye engel olan", en: "The Preventer", de: "Der Verhindernde"),
        EsmaName(number: 91, name: "Ed-Dârr", arabic: "الضَّارُّ", tr: "Zarar verecek şeyleri de yaratan", en: "The Creator of harm", de: "Der auch Schaden erschafft"),
        EsmaName(number: 92, name: "En-Nâfi'", arabic: "النَّافِعُ", tr: "Fayda veren", en: "The Benefactor", de: "Der Nutzen Bringende"),
        EsmaName(number: 93, name: "En-Nûr", arabic: "النُّورُ", tr: "Âlemleri nurlandıran", en: "The Light", de: "Das Licht"),
        EsmaName(number: 94, name: "El-Hâdî", arabic: "الْهَادِي", tr: "Hidayet veren", en: "The Guide", de: "Der Rechtleitende"),
        EsmaName(number: 95, name: "El-Bedî'", arabic: "الْبَدِيعُ", tr: "Eşsiz ve örneksiz yaratan", en: "The Incomparable Originator", de: "Der unvergleichliche Schöpfer"),
        EsmaName(number: 96, name: "El-Bâkî", arabic: "الْبَاقِي", tr: "Varlığının sonu olmayan", en: "The Everlasting", de: "Der Ewige"),
        EsmaName(number: 97, name: "El-Vâris", arabic: "الْوَارِثُ", tr: "Her şeyin asıl sahibi", en: "The Inheritor of all", de: "Der Erbe von allem"),
        EsmaName(number: 98, name: "Er-Reşîd", arabic: "الرَّشِيدُ", tr: "Doğru yolu gösteren", en: "The Guide to the Right Path", de: "Der zum rechten Weg Führende"),
        EsmaName(number: 99, name: "Es-Sabûr", arabic: "الصَّبُورُ", tr: "Çok sabırlı", en: "The Patient", de: "Der Geduldige")
    ]

    /// Two names a day, in order; all 99 come round in about seven weeks, then it starts again.
    static func ofDay(_ date: Date, calendar: Calendar) -> (EsmaName, EsmaName) {
        let n = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let i = (n * 2) % all.count
        return (all[i], all[(i + 1) % all.count])
    }
}

struct EsmaOfDayCard: View {
    let date: Date
    let calendar: Calendar

    /// Mushaf-style naskh that ships with iOS; falls back to Geeza Pro if it isn't available.
    static func quranFont(size: CGFloat) -> Font {
        for name in ["Mishafi", "DecoTypeNaskh", "GeezaPro"] where UIFont(name: name, size: size) != nil {
            return .custom(name, size: size)
        }
        return .system(size: size)
    }

    var body: some View {
        let pair = EsmaulHusna.ofDay(date, calendar: calendar)
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(key: "GÜNÜN ESMASI")
            HStack(alignment: .top, spacing: 12) {
                tile(pair.0)
                tile(pair.1)
            }
        }
    }

    private func tile(_ e: EsmaName) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: "\(e.number)").font(.caption2.weight(.bold)).foregroundStyle(Theme.goldInk)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.softGold, in: Capsule())
                Spacer()
            }
            Text(verbatim: e.arabic).font(Self.quranFont(size: 32)).foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .lineLimit(1).minimumScaleFactor(0.5)
                .padding(.vertical, 6)   // room for the vowel marks above and below
            Text(verbatim: e.name).font(.headline).foregroundStyle(Theme.text)
                .lineLimit(2).minimumScaleFactor(0.8)
            Text(verbatim: e.meaning).font(.footnote).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 170, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
