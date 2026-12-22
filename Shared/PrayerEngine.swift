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
    /// A fallback latitude is an estimate, not the selected authority's published timetable.
    var estimatedLatitude: Double? = nil
    var offsetsLimited = false
    var isEstimated: Bool { estimatedLatitude != nil }

    func time(_ kind: PrayerKind) -> Date { times[kind] ?? day }
    func formattedTime(_ kind: PrayerKind, in timeZone: TimeZone = SharedStore.place.timeZone) -> String {
        (isEstimated ? "~" : "") + Fmt.time(time(kind), in: timeZone)
    }
    var ordered: [(PrayerKind, Date)] { PrayerKind.allCases.map { ($0, time($0)) } }
}

/// Where we are in the day: the running time slot and the next one.
struct PrayerMoment: Hashable {
    let current: PrayerKind      // the slot we are in (after isha until fajr → isha of the previous day)
    let currentStart: Date
    let currentDay: Date
    let next: PrayerKind
    let nextDate: Date
    let nextDay: Date
    let isEstimated: Bool

    var estimatePrefix: String { isEstimated ? "~" : "" }

    func progress(at now: Date) -> Double {
        let total = nextDate.timeIntervalSince(currentStart)
        guard total > 0 else { return 0 }
        return min(1, max(0, now.timeIntervalSince(currentStart) / total))
    }
}

enum PrayerEngine {
    /// One immutable snapshot keeps parameters and their cache key consistent during a setting change.
    private struct CalculationSnapshot {
        let method = CalcMethod.stored
        let asr = AsrMethod.stored
        let highLat = HighLatRule.stored
        let offsets = TimeOffsets.stored

        var baseKey: String { [method.rawValue, asr.rawValue, highLat.rawValue].joined(separator: "|") }
        var key: String { baseKey + "|" + PrayerKind.allCases.map { String(offsets[$0]) }.joined(separator: ",") }
        func parameters(latitude: Double) -> CalculationParameters {
            var p = method.params
            p.madhab = asr == .hanafi ? .hanafi : .shafi
            if let rule = highLat.adhan { p.highLatitudeRule = rule }
            else if method != .turkey && abs(latitude) > 48 { p.highLatitudeRule = .seventhOfTheNight }
            // Apply personal offsets after validating the astronomical order, not inside Adhan.
            p.adjustments = PrayerAdjustments()
            return p
        }
    }

    private static let cacheLock = NSLock()
    nonisolated(unsafe) private static var cache: [String: DayTimes] = [:]
    nonisolated(unsafe) private static var baseCache: [String: DayTimes] = [:]

    private static func key(for day: Date, place: Place, calendar: Calendar, settings: String) -> String {
        "\(SharedStore.dayKey(day, calendar: calendar))|\(place.lat)|\(place.lon)|\(calendar.timeZone.identifier)|\(settings)"
    }

    /// Adhan may return nil, inverted times or equal times at extreme latitudes. Never publish those.
    private static func astronomicalTimes(on day: Date, latitude: Double, place: Place, calendar: Calendar, settings: CalculationSnapshot) -> DayTimes? {
        let comps = calendar.dateComponents([.year, .month, .day], from: day)
        let coords = Coordinates(latitude: latitude, longitude: place.lon)
        guard let p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: settings.parameters(latitude: latitude)) else { return nil }
        let values = [p.fajr, p.sunrise, p.dhuhr, p.asr, p.maghrib, p.isha]
        guard values.allSatisfy({ $0.timeIntervalSinceReferenceDate.isFinite }),
              zip(values, values.dropFirst()).allSatisfy({ $1.timeIntervalSince($0) >= 60 }) else { return nil }
        return DayTimes(day: calendar.startOfDay(for: day), times: Dictionary(uniqueKeysWithValues: zip(PrayerKind.allCases, values)),
                        estimatedLatitude: latitude == place.lat ? nil : latitude)
    }

    /// Use the selected coordinates wherever the whole three-day sequence is valid. In a polar
    /// interval, move toward the equator in 0.5° steps until a valid sequence is found (nearest latitude).
    private static func baseTimes(on day: Date, place: Place, calendar: Calendar, settings: CalculationSnapshot) -> DayTimes? {
        let k = key(for: day, place: place, calendar: calendar, settings: settings.baseKey)
        if let hit = cacheLock.withLock({ baseCache[k] }) { return hit }
        let start = calendar.startOfDay(for: day)
        guard let prev = calendar.date(byAdding: .day, value: -1, to: start),
              let next = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
        var latitude = place.lat
        guard latitude.isFinite, place.lon.isFinite, abs(latitude) <= 90, abs(place.lon) <= 180 else { return nil }
        // Bound the search even for a coordinate at the pole. At ordinary latitudes the first try succeeds.
        for _ in 0...180 {
            if let t = astronomicalTimes(on: start, latitude: latitude, place: place, calendar: calendar, settings: settings),
               let p = astronomicalTimes(on: prev, latitude: latitude, place: place, calendar: calendar, settings: settings),
               let n = astronomicalTimes(on: next, latitude: latitude, place: place, calendar: calendar, settings: settings),
               t.time(.fajr).timeIntervalSince(p.time(.isha)) >= 120,
               n.time(.fajr).timeIntervalSince(t.time(.isha)) >= 120 {
                cacheLock.withLock { if baseCache.count >= 2000 { baseCache.removeAll(keepingCapacity: true) }; baseCache[k] = t }
                return t
            }
            if abs(latitude) < 0.5 { break }
            latitude -= latitude > 0 ? 0.5 : -0.5
        }
        return nil
    }

    /// Two independently selected fallback latitudes can change abruptly between civil days.
    /// Repair the shared boundary symmetrically so both days use exactly the same Isha/Fajr pair.
    private static func boundary(earlier: DayTimes, later: DayTimes) -> (isha: Date, fajr: Date)? {
        let isha = earlier.time(.isha), fajr = later.time(.fajr)
        guard fajr.timeIntervalSince(isha) < 120 else { return nil }
        let lower = earlier.time(.maghrib).addingTimeInterval(60)
        let upper = later.time(.sunrise).addingTimeInterval(-180)
        guard upper >= lower else { return nil }
        let mid = isha.addingTimeInterval(fajr.timeIntervalSince(isha) / 2 - 60)
        let rounded = Date(timeIntervalSince1970: floor(mid.timeIntervalSince1970 / 60) * 60)
        let repaired = min(upper, max(lower, rounded))
        return (repaired, repaired.addingTimeInterval(120))
    }

    /// Restrict every adjusted time to its own half of the interval between adjacent baseline times.
    /// This preserves the order independently of how the user adjusts either neighbour (also at midnight).
    static func safeAdjustedTime(base: Date, previous: Date?, next: Date?, minutes: Int) -> Date {
        let requested = base.addingTimeInterval(Double(max(-30, min(30, minutes))) * 60)
        var earliest = base.addingTimeInterval(-30 * 60), latest = base.addingTimeInterval(30 * 60)
        if let previous, previous < base {
            let gap = base.timeIntervalSince(previous)
            earliest = max(earliest, base.addingTimeInterval(-max(0, floor((gap - 60) / 120)) * 60))
        }
        if let next, next > base {
            let gap = next.timeIntervalSince(base)
            latest = min(latest, base.addingTimeInterval(max(0, floor((gap - 60) / 120)) * 60))
        }
        return min(latest, max(earliest, requested))
    }

    /// Local civil days, starting at midnight in the selected city. Advancing the phone's clock
    /// can repeat or skip a day in a different time zone when either zone changes its clocks.
    static func dayAnchors(from now: Date, place: Place, offsets: ClosedRange<Int>) -> [Date] {
        let calendar = place.calendar
        let start = calendar.startOfDay(for: now)
        return offsets.compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    /// Pin the absolute instant in UTC, including the calendar and time zone. This avoids ambiguous
    /// local hours at the end of daylight saving time and moving a reminder when the phone travels.
    static func notificationDateComponents(for date: Date) -> DateComponents {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        return utc.dateComponents([.calendar, .timeZone, .year, .month, .day, .hour, .minute, .second], from: date)
    }

    static func times(for day: Date, place: Place, calendar: Calendar? = nil) -> DayTimes? {
        guard place.isUsable else { return nil }
        let calendar = calendar ?? place.calendar
        let settings = CalculationSnapshot()
        let k = key(for: day, place: place, calendar: calendar, settings: settings.key)
        if let hit = cacheLock.withLock({ cache[k] }) { return hit }
        guard let base = baseTimes(on: day, place: place, calendar: calendar, settings: settings) else { return nil }
        // The intermediate values are cached so neighbour lookup never recursively calls times().
        let previous = calendar.date(byAdding: .day, value: -1, to: base.day).flatMap { baseTimes(on: $0, place: place, calendar: calendar, settings: settings) }
        let following = calendar.date(byAdding: .day, value: 1, to: base.day).flatMap { baseTimes(on: $0, place: place, calendar: calendar, settings: settings) }
        let kinds = PrayerKind.allCases
        var values = base.times
        let first = previous.flatMap { boundary(earlier: $0, later: base) }
        let last = following.flatMap { boundary(earlier: base, later: $0) }
        if let first { values[.fajr] = first.fajr }
        if let last { values[.isha] = last.isha }
        let baseline = values
        var limited = false
        for (i, kind) in kinds.enumerated() {
            let time = baseline[kind] ?? base.time(kind)
            let prev = i > 0 ? baseline[kinds[i - 1]] : (first?.isha ?? previous?.time(.isha))
            let next = i + 1 < kinds.count ? baseline[kinds[i + 1]] : (last?.fajr ?? following?.time(.fajr))
            let minutes = settings.offsets[kind]
            let adjusted = safeAdjustedTime(base: time, previous: prev, next: next, minutes: minutes)
            if adjusted != time.addingTimeInterval(Double(minutes) * 60) { limited = true }
            values[kind] = adjusted
        }
        let result = DayTimes(day: base.day, times: values, estimatedLatitude: base.estimatedLatitude ?? (first != nil || last != nil ? (previous?.estimatedLatitude ?? following?.estimatedLatitude ?? place.lat) : nil), offsetsLimited: limited)
        cacheLock.withLock { if cache.count >= 800 { cache.removeAll(keepingCapacity: true) }; cache[k] = result }
        return result
    }

    static func moment(at now: Date, place: Place, calendar: Calendar? = nil) -> PrayerMoment? {
        let calendar = calendar ?? place.calendar
        // The previous civil day's Isha can begin *after* midnight. Determine the slot from actual
        // timestamps, not the assumption that Isha always began before the new calendar day.
        let midnight = calendar.startOfDay(for: now)
        let events = (-1...1).compactMap { calendar.date(byAdding: .day, value: $0, to: midnight) }
            .compactMap { times(for: $0, place: place, calendar: calendar) }
            .flatMap { t in t.ordered.map { (kind: $0.0, date: $0.1, day: t.day, estimated: t.isEstimated) } }
            .sorted { $0.date < $1.date }
        guard let current = events.last(where: { $0.date <= now }),
              let next = events.first(where: { $0.date > now }) else { return nil }
        return PrayerMoment(current: current.kind, currentStart: current.date, currentDay: current.day,
                            next: next.kind, nextDate: next.date, nextDay: next.day,
                            isEstimated: current.estimated || next.estimated)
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
        let clamped = min(1.0, max(0.0, a))
        return 2 * r * atan2(sqrt(clamped), sqrt(1 - clamped))
    }

    // MARK: Hijri calendar and Ramadan

    static var hijriCalendar: Calendar { hijriCalendar(for: SharedStore.place) }

    static func hijriCalendar(for place: Place) -> Calendar {
        var c = Calendar(identifier: .islamicUmmAlQura)
        c.locale = Loc.locale
        c.timeZone = place.timeZone
        return c
    }

    /// User correction (±2 days) for countries where the month starts a day earlier or later.
    static var hijriOffset: Int { SharedStore.defaults.integer(forKey: SharedStore.Key.hijriOffset) }

    /// The date to look up in the hijri calendar, after the user's correction.
    static func hijriDate(_ date: Date, place: Place = SharedStore.place, offset: Int = PrayerEngine.hijriOffset) -> Date {
        // Add calendar days, not 24-hour durations: a civil day may have 23 or 25 hours.
        place.calendar.date(byAdding: .day, value: offset, to: date) ?? date
    }

    static func hijriString(_ date: Date, place: Place = SharedStore.place) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.calendar = hijriCalendar(for: place)
        f.timeZone = place.timeZone
        f.dateFormat = "d MMMM y"
        return f.string(from: hijriDate(date, place: place))
    }

    static func isRamadan(_ date: Date, place: Place = SharedStore.place) -> Bool {
        hijriCalendar(for: place).component(.month, from: hijriDate(date, place: place)) == 9
    }

    static func ramadanDay(_ date: Date, place: Place = SharedStore.place) -> Int? {
        let components = hijriCalendar(for: place).dateComponents([.month, .day], from: hijriDate(date, place: place))
        return components.month == 9 ? components.day : nil
    }

    static func hijriYear(_ date: Date, place: Place = SharedStore.place) -> Int {
        hijriCalendar(for: place).component(.year, from: hijriDate(date, place: place))
    }
}

// MARK: - Formatting helpers

enum Fmt {
    static var timeZone: TimeZone { SharedStore.place.timeZone }

    static func time(_ date: Date) -> String { time(date, in: timeZone) }

    static func time(_ date: Date, in zone: TimeZone) -> String {
        let f = DateFormatter()
        f.timeZone = zone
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

    static func monthName(_ date: Date, in zone: TimeZone, locale: Locale = Loc.locale) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = zone
        f.dateFormat = "LLLL"
        return f.string(from: date)
    }

    static func weekdayNarrow(_ date: Date, in zone: TimeZone) -> String {
        let f = DateFormatter()
        f.locale = Loc.locale
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = zone
        f.dateFormat = "EEEEE"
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
