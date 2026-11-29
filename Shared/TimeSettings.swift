import Foundation
import Adhan

// Settings that fine-tune the calculated times. Stored in the App Group so widgets use the same values.

extension SharedStore.Key {
    static let highLat = "highLatRule"
    static let offsets = "timeOffsets"
    static let hijriOffset = "hijriOffset"
    static let timeFormat = "timeFormat"
    static let fridayTime = "fridayTime"        // minutes after midnight, -1 = 45 min before dhuhr
    static let fridayBefore = "fridayBefore"
    static let savedPlaces = "savedPlaces"
    static let calendarSync = "calendarSync"
}

/// How Isha and Fajr are found when the sun barely goes below the horizon (northern Europe in summer).
enum HighLatRule: String, CaseIterable, Identifiable {
    case auto, middleOfTheNight, seventhOfTheNight, twilightAngle
    var id: String { rawValue }

    var nameKey: String {
        switch self {
        case .auto: return "Otomatik"
        case .middleOfTheNight: return "Gecenin yarısı"
        case .seventhOfTheNight: return "Gecenin yedide biri"
        case .twilightAngle: return "Açıya göre"
        }
    }

    var detailKey: String {
        switch self {
        case .auto: return "48. enlemin kuzeyinde gecenin yedide biri kullanılır"
        case .middleOfTheNight: return "Yatsı en geç gece yarısı, imsak en erken gece yarısı"
        case .seventhOfTheNight: return "Gece yedi parçaya bölünür; Avrupa'da en yaygın"
        case .twilightAngle: return "Gece, yöntemin açısına göre bölünür"
        }
    }

    var adhan: HighLatitudeRule? {
        switch self {
        case .auto: return nil
        case .middleOfTheNight: return .middleOfTheNight
        case .seventhOfTheNight: return .seventhOfTheNight
        case .twilightAngle: return .twilightAngle
        }
    }

    static var stored: HighLatRule {
        HighLatRule(rawValue: SharedStore.defaults.string(forKey: SharedStore.Key.highLat) ?? "") ?? .auto
    }
}

/// Per-prayer minute corrections (temkin) so times match the local mosque's timetable.
struct TimeOffsets: Codable, Equatable {
    var minutes: [String: Int] = [:]

    subscript(kind: PrayerKind) -> Int {
        get { minutes[kind.rawValue] ?? 0 }
        set { minutes[kind.rawValue] = newValue == 0 ? nil : newValue }
    }

    var isEmpty: Bool { minutes.values.allSatisfy { $0 == 0 } }

    var adhan: PrayerAdjustments {
        PrayerAdjustments(fajr: self[.fajr], sunrise: self[.sunrise], dhuhr: self[.dhuhr],
                          asr: self[.asr], maghrib: self[.maghrib], isha: self[.isha])
    }

    static var stored: TimeOffsets {
        get { SharedStore.get(SharedStore.Key.offsets, as: TimeOffsets.self) ?? TimeOffsets() }
        set { SharedStore.set(newValue, for: SharedStore.Key.offsets) }
    }
}

enum TimeFormat: String, CaseIterable, Identifiable {
    case auto, h24, h12
    var id: String { rawValue }
    var nameKey: String {
        switch self {
        case .auto: return "Sistem"
        case .h24: return "24 saat"
        case .h12: return "12 saat"
        }
    }

    static var stored: TimeFormat {
        TimeFormat(rawValue: SharedStore.defaults.string(forKey: SharedStore.Key.timeFormat) ?? "") ?? .auto
    }

    /// Whether times should be shown with AM/PM.
    static var uses12h: Bool {
        switch stored {
        case .h24: return false
        case .h12: return true
        case .auto:
            return (DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent) ?? "").contains("a")
        }
    }
}

/// One-tap settings used by the main mosque organisations in Europe.
enum CalcPreset: String, CaseIterable, Identifiable {
    case diyanet, mwl, france, uk
    var id: String { rawValue }

    var nameKey: String {
        switch self {
        case .diyanet: return "DİTİB / Diyanet"
        case .mwl: return "Avrupa genel (MWL)"
        case .france: return "Fransa (UOIF)"
        case .uk: return "İngiltere (Moonsighting)"
        }
    }

    var detailKey: String {
        switch self {
        case .diyanet: return "Almanya, Avusturya, Hollanda ve Belçika'daki Türk camileri"
        case .mwl: return "Avrupa'daki pek çok cami ve İslam merkezi"
        case .france: return "Fransa ve Belçika'daki pek çok cami (12°)"
        case .uk: return "İngiltere ve İrlanda'daki pek çok cami"
        }
    }

    var method: CalcMethod {
        switch self {
        case .diyanet: return .turkey
        case .mwl: return .muslimWorldLeague
        case .france: return .france
        case .uk: return .moonsightingCommittee
        }
    }

    var highLat: HighLatRule { self == .diyanet ? .auto : .seventhOfTheNight }
}

/// A place the user saved under a label such as "Home" or "Work".
struct SavedPlace: Codable, Equatable, Identifiable {
    var id = UUID()
    var label: String
    var place: Place

    static var stored: [SavedPlace] {
        get { SharedStore.get(SharedStore.Key.savedPlaces, as: [SavedPlace].self) ?? [] }
        set { SharedStore.set(newValue, for: SharedStore.Key.savedPlaces) }
    }
}

/// Friday prayer time at the user's mosque (Europe: usually a fixed time, not the start of dhuhr).
enum FridayPrayer {
    /// Minutes after midnight, or nil to use the start of dhuhr.
    static var fixedMinutes: Int? {
        get {
            let v = SharedStore.defaults.object(forKey: SharedStore.Key.fridayTime) as? Int
            return (v ?? -1) >= 0 ? v : nil
        }
        set { SharedStore.defaults.set(newValue ?? -1, forKey: SharedStore.Key.fridayTime) }
    }

    static var reminderBefore: Int {
        get { (SharedStore.defaults.object(forKey: SharedStore.Key.fridayBefore) as? Int) ?? 45 }
        set { SharedStore.defaults.set(newValue, forKey: SharedStore.Key.fridayBefore) }
    }

    /// The Friday prayer on the given day.
    static func time(on day: Date, times: DayTimes, calendar: Calendar) -> Date {
        guard let m = fixedMinutes else { return times.time(.dhuhr) }
        return calendar.date(byAdding: .minute, value: m, to: calendar.startOfDay(for: day)) ?? times.time(.dhuhr)
    }
}
