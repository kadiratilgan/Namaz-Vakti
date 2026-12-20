import Foundation
import Adhan

/// The six daily times. Sunrise is shown but is not a prayer (it cannot be tracked or made up).
enum PrayerKind: String, CaseIterable, Codable, Identifiable, Hashable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha

    var id: String { rawValue }

    /// Turkish source string; translated through the string catalog.
    var key: String {
        switch self {
        case .fajr: return "İmsak"
        case .sunrise: return "Güneş"
        case .dhuhr: return "Öğle"
        case .asr: return "İkindi"
        case .maghrib: return "Akşam"
        case .isha: return "Yatsı"
        }
    }

    /// "Time until …" phrase. Turkish suffixes depend on the word, so each prayer has its own key.
    var untilKey: String {
        switch self {
        case .fajr: return "İmsak'a kalan"
        case .sunrise: return "Güneş'e kalan"
        case .dhuhr: return "Öğle'ye kalan"
        case .asr: return "İkindi'ye kalan"
        case .maghrib: return "Akşam'a kalan"
        case .isha: return "Yatsı'ya kalan"
        }
    }

    var name: String { Loc.s(key) }
    var isFard: Bool { self != .sunrise }
    static var fard: [PrayerKind] { allCases.filter { $0.isFard } }

    var symbol: String {
        switch self {
        case .fajr: return "moon.haze"
        case .sunrise: return "sunrise"
        case .dhuhr: return "sun.max"
        case .asr: return "sun.min"
        case .maghrib: return "sunset"
        case .isha: return "moon.stars"
        }
    }
}

/// The most widely used calculation methods (the ones the Adhan library implements and most prayer apps offer).
enum CalcMethod: String, CaseIterable, Identifiable {
    case turkey, muslimWorldLeague, northAmerica, egyptian, ummAlQura, karachi
    case moonsightingCommittee, dubai, kuwait, qatar, singapore, tehran, france

    var id: String { rawValue }

    var adhan: CalculationMethod {
        switch self {
        case .turkey: return .turkey
        case .muslimWorldLeague: return .muslimWorldLeague
        case .northAmerica: return .northAmerica
        case .egyptian: return .egyptian
        case .ummAlQura: return .ummAlQura
        case .karachi: return .karachi
        case .moonsightingCommittee: return .moonsightingCommittee
        case .dubai: return .dubai
        case .kuwait: return .kuwait
        case .qatar: return .qatar
        case .singapore: return .singapore
        case .tehran: return .tehran
        case .france: return .other
        }
    }

    /// Calculation parameters, including methods the Adhan library has no preset for.
    var params: CalculationParameters {
        switch self {
        case .france:
            var p = CalculationMethod.other.params
            p.fajrAngle = 12
            p.ishaAngle = 12
            return p
        default:
            return adhan.params
        }
    }

    /// Turkish source string (translated through the catalog).
    var nameKey: String {
        switch self {
        case .turkey: return "Diyanet (Türkiye)"
        case .muslimWorldLeague: return "Müslüman Dünya Birliği (MWL)"
        case .northAmerica: return "ISNA (Kuzey Amerika)"
        case .egyptian: return "Mısır Genel Araştırma Kurumu"
        case .ummAlQura: return "Ümmü'l-Kurâ (Mekke)"
        case .karachi: return "Karaçi İslami İlimler Üniversitesi"
        case .moonsightingCommittee: return "Moonsighting Committee"
        case .dubai: return "Dubai"
        case .kuwait: return "Kuveyt"
        case .qatar: return "Katar"
        case .singapore: return "Singapur (MUIS)"
        case .tehran: return "Tahran Jeofizik Enstitüsü"
        case .france: return "Fransa (UOIF, 12°)"
        }
    }

    /// Where the method is commonly used.
    var regionKey: String {
        switch self {
        case .turkey: return "Türkiye ve Avrupa'daki Türk camileri"
        case .muslimWorldLeague: return "Avrupa, Uzak Doğu, Amerika'nın bir kısmı"
        case .northAmerica: return "ABD ve Kanada"
        case .egyptian: return "Afrika, Suriye, Lübnan, Malezya"
        case .ummAlQura: return "Suudi Arabistan ve Arap Yarımadası"
        case .karachi: return "Pakistan, Hindistan, Bangladeş, Afganistan"
        case .moonsightingCommittee: return "İngiltere ve Kuzey Amerika'daki bazı camiler"
        case .dubai: return "Birleşik Arap Emirlikleri"
        case .kuwait: return "Kuveyt"
        case .qatar: return "Katar"
        case .singapore: return "Singapur, Malezya, Endonezya"
        case .tehran: return "İran ve bazı Şii toplulukları"
        case .france: return "Fransa ve Belçika'daki pek çok cami"
        }
    }

    /// Short label shown on the home screen.
    var badge: String {
        switch self {
        case .turkey: return "DIYANET"
        case .muslimWorldLeague: return "MWL"
        case .northAmerica: return "ISNA"
        case .egyptian: return "EGYPT"
        case .ummAlQura: return "UMM AL-QURA"
        case .karachi: return "KARACHI"
        case .moonsightingCommittee: return "MOONSIGHTING"
        case .dubai: return "DUBAI"
        case .kuwait: return "KUWAIT"
        case .qatar: return "QATAR"
        case .singapore: return "MUIS"
        case .tehran: return "TEHRAN"
        case .france: return "UOIF"
        }
    }

    var name: String { Loc.s(nameKey) }

    static var stored: CalcMethod {
        CalcMethod(rawValue: SharedStore.defaults.string(forKey: SharedStore.Key.calcMethod) ?? "") ?? .turkey
    }

    /// The method most mosques use in the phone's region; chosen once, on the first launch.
    static func regionDefault(_ region: String? = Locale.current.region?.identifier) -> CalcMethod {
        switch region ?? "" {
        case "TR", "DE", "AT", "NL", "BE", "CH", "LU", "AZ", "CY": return .turkey
        case "FR": return .france
        case "GB", "IE": return .moonsightingCommittee
        case "US", "CA": return .northAmerica
        case "SA", "BH", "OM", "YE": return .ummAlQura
        case "AE": return .dubai
        case "KW": return .kuwait
        case "QA": return .qatar
        case "EG", "SD", "LY", "SY", "LB", "IQ", "JO", "PS": return .egyptian
        case "PK", "IN", "BD", "AF": return .karachi
        case "SG", "MY", "ID", "BN": return .singapore
        case "IR": return .tehran
        default: return .muslimWorldLeague
        }
    }
}

/// Asr (ikindi) time: first shadow length (Shafi'i, Maliki, Hanbali — also used by Diyanet) or double (Hanafi).
enum AsrMethod: String, CaseIterable, Identifiable {
    case standard, hanafi
    var id: String { rawValue }
    var nameKey: String { self == .standard ? "Standart (asr-ı evvel)" : "Hanefi (asr-ı sânî)" }
    var detailKey: String { self == .standard ? "Şafii, Maliki, Hanbeli; Diyanet de bunu kullanır" : "Gölge boyunun iki katı; ikindi daha geç başlar" }

    static var stored: AsrMethod {
        AsrMethod(rawValue: SharedStore.defaults.string(forKey: SharedStore.Key.asrMethod) ?? "") ?? .standard
    }
}

struct DayTimes: Hashable {
    let day: Date
    let times: [PrayerKind: Date]

    func time(_ kind: PrayerKind) -> Date { times[kind] ?? day }
    var ordered: [(PrayerKind, Date)] { PrayerKind.allCases.map { ($0, time($0)) } }
}

/// Where we are in the day: the running time slot and the next one.
struct PrayerMoment: Hashable {
    let current: PrayerKind      // the slot we are in (after isha until fajr → isha of the previous day)
    let currentStart: Date
    let next: PrayerKind
    let nextDate: Date

    func progress(at now: Date) -> Double {
        let total = nextDate.timeIntervalSince(currentStart)
        guard total > 0 else { return 0 }
        return min(1, max(0, now.timeIntervalSince(currentStart) / total))
    }
}

enum PrayerEngine {
    static func parameters(for place: Place) -> CalculationParameters {
        let method = CalcMethod.stored
        var params = method.params
        params.madhab = AsrMethod.stored == .hanafi ? .hanafi : .shafi
        if let rule = HighLatRule.stored.adhan {
            params.highLatitudeRule = rule
        } else if method != .turkey && abs(place.lat) > 48 {
            // Far north/south the sun barely sets in summer; Diyanet already accounts for this in its own way.
            params.highLatitudeRule = .seventhOfTheNight
        }
        params.adjustments = TimeOffsets.stored.adhan
        return params
    }

    // Day times are cached: the home screen redraws every second and the calendar asks for whole months,
    // so without a cache the same day was recalculated (and the settings decoded) many times a second.
    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var cache: [String: DayTimes] = [:]

    /// Changes whenever a setting that affects the times changes.
    private static func settingsFingerprint() -> String {
        let d = SharedStore.defaults
        let offsets = d.data(forKey: SharedStore.Key.offsets).map { $0.base64EncodedString() } ?? ""
        return [d.string(forKey: SharedStore.Key.calcMethod) ?? "", d.string(forKey: SharedStore.Key.asrMethod) ?? "",
                d.string(forKey: SharedStore.Key.highLat) ?? "", offsets].joined(separator: "|")
    }

    static func times(for day: Date, place: Place, calendar: Calendar? = nil) -> DayTimes? {
        let calendar = calendar ?? place.calendar
        let comps = calendar.dateComponents([.year, .month, .day], from: day)
        let key = "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)|\(place.lat)|\(place.lon)|\(calendar.timeZone.identifier)|\(settingsFingerprint())"
        cacheLock.lock()
        if let hit = cache[key] { cacheLock.unlock(); return hit }
        cacheLock.unlock()

        let coords = Coordinates(latitude: place.lat, longitude: place.lon)
        guard let p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: parameters(for: place)) else { return nil }
        let start = calendar.startOfDay(for: day)
        let result = DayTimes(day: start, times: [
            .fajr: p.fajr, .sunrise: p.sunrise, .dhuhr: p.dhuhr,
            .asr: p.asr, .maghrib: p.maghrib, .isha: p.isha
        ])
        cacheLock.lock()
        if cache.count > 800 { cache.removeAll(keepingCapacity: true) }
        cache[key] = result
        cacheLock.unlock()
        return result
    }

    static func moment(at now: Date, place: Place, calendar: Calendar? = nil) -> PrayerMoment? {
        let calendar = calendar ?? place.calendar
        guard let today = times(for: now, place: place, calendar: calendar),
              let tomorrowDate = calendar.date(byAdding: .day, value: 1, to: now),
              let yesterdayDate = calendar.date(byAdding: .day, value: -1, to: now),
              let tomorrow = times(for: tomorrowDate, place: place, calendar: calendar),
              let yesterday = times(for: yesterdayDate, place: place, calendar: calendar) else { return nil }

        let list = today.ordered
        if now < today.time(.fajr) {
            return PrayerMoment(current: .isha, currentStart: yesterday.time(.isha), next: .fajr, nextDate: today.time(.fajr))
        }
        for (index, item) in list.enumerated() {
            let nextIndex = index + 1
            if nextIndex < list.count {
                let nextItem = list[nextIndex]
                if now >= item.1 && now < nextItem.1 {
                    return PrayerMoment(current: item.0, currentStart: item.1, next: nextItem.0, nextDate: nextItem.1)
                }
            }
        }
        return PrayerMoment(current: .isha, currentStart: today.time(.isha), next: .fajr, nextDate: tomorrow.time(.fajr))
    }

    /// End of a prayer's time: the start of the following time slot.
    static func endOfTime(for kind: PrayerKind, on day: Date, place: Place, calendar: Calendar? = nil) -> Date? {
        let calendar = calendar ?? place.calendar
        guard let t = times(for: day, place: place, calendar: calendar) else { return nil }
        switch kind {
        case .fajr: return t.time(.sunrise)
        case .sunrise: return t.time(.dhuhr)
        case .dhuhr: return t.time(.asr)
        case .asr: return t.time(.maghrib)
        case .maghrib: return t.time(.isha)
        case .isha:
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
            return times(for: next, place: place, calendar: calendar)?.time(.fajr)
        }
    }

    static func qibla(_ place: Place) -> Double {
        Qibla(coordinates: Coordinates(latitude: place.lat, longitude: place.lon)).direction
    }

    /// Great-circle distance to the Kaaba in kilometres.
    static func distanceToKaaba(_ place: Place) -> Double {
        distance(from: place, toLat: 21.4225, lon: 39.8262)
    }

    static func distance(from place: Place, toLat lat2: Double, lon lon2: Double) -> Double {
        let r = 6371.0
        let la1 = place.lat * .pi / 180, la2 = lat2 * .pi / 180
        let dLa = (lat2 - place.lat) * .pi / 180, dLo = (lon2 - place.lon) * .pi / 180
        let a = sin(dLa / 2) * sin(dLa / 2) + cos(la1) * cos(la2) * sin(dLo / 2) * sin(dLo / 2)
        return 2 * r * atan2(sqrt(a), sqrt(1 - a))
    }

    // MARK: Hijri calendar and Ramadan

    static var hijriCalendar: Calendar {
        var c = Calendar(identifier: .islamicUmmAlQura)
        c.locale = Loc.locale
        return c
    }

    /// User correction (±2 days) for countries where the month starts a day earlier or later.
    static var hijriOffset: Int { SharedStore.defaults.integer(forKey: SharedStore.Key.hijriOffset) }

    /// The date to look up in the hijri calendar, after the user's correction.
    static func hijriDate(_ date: Date) -> Date {
        date.addingTimeInterval(TimeInterval(hijriOffset) * 86_400)
    }

    static func hijriString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = hijriCalendar
        f.locale = Loc.locale
        f.dateFormat = "d MMMM y"
        return f.string(from: hijriDate(date))
    }

    static func isRamadan(_ date: Date) -> Bool {
        hijriCalendar.component(.month, from: hijriDate(date)) == 9
    }

    static func ramadanDay(_ date: Date) -> Int? {
        isRamadan(date) ? hijriCalendar.component(.day, from: hijriDate(date)) : nil
    }

    static func hijriYear(_ date: Date) -> Int { hijriCalendar.component(.year, from: hijriDate(date)) }
}

// MARK: - Formatting helpers

enum Fmt {
    static var timeZone: TimeZone { SharedStore.place.timeZone }

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = timeZone
        f.locale = Loc.locale
        f.dateFormat = TimeFormat.uses12h ? "h:mm a" : "HH:mm"
        return f.string(from: date)
    }

    static func longDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.timeZone = timeZone
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMMy")
        return f.string(from: date)
    }

    static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.timeZone = timeZone
        f.setLocalizedDateFormatFromTemplate("dMMMEEE")
        return f.string(from: date)
    }

    static func weekdayShort(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.timeZone = timeZone
        f.setLocalizedDateFormatFromTemplate("EEE")
        return f.string(from: date)
    }

    static func monthYear(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.timeZone = timeZone
        f.setLocalizedDateFormatFromTemplate("MMMMy")
        return f.string(from: date)
    }

    static func countdown(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return String(format: "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
    }

    static func minutes(_ seconds: TimeInterval) -> Int { max(0, Int((seconds / 60).rounded(.up))) }

    /// "in 25 min" / "in 8 h 5 min"
    static func inRelative(_ seconds: TimeInterval) -> String {
        let m = minutes(seconds)
        return m >= 60 ? Loc.f("%lld sa %lld dk sonra", m / 60, m % 60) : Loc.f("%lld dk sonra", m)
    }

    static func km(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Loc.locale
        f.maximumFractionDigits = value < 10 ? 1 : 0
        return (f.string(from: NSNumber(value: value)) ?? "\(Int(value))") + " km"
    }
}
