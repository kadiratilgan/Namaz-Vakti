import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct Place: Codable, Equatable, Hashable {
    var lat: Double
    var lon: Double
    var city: String
    var tz: String? = nil

    static let fallback = Place(lat: 41.0082, lon: 28.9784, city: "İstanbul", tz: "Europe/Istanbul")

    /// Prayer times are shown in the place's own time zone (e.g. a manually chosen city abroad).
    var hasValidTimeZone: Bool { tz.flatMap(TimeZone.init(identifier:)) != nil }
    var isUsable: Bool {
        lat.isFinite && lon.isFinite && (-90...90).contains(lat) && (-180...180).contains(lon)
            && hasValidTimeZone
    }
    // A legacy or invalid place is never treated as configured by SharedStore.
    var timeZone: TimeZone { tz.flatMap(TimeZone.init(identifier:)) ?? TimeZone(secondsFromGMT: 0)! }

    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        return c
    }
}

/// Settings and records shared by the app, its widgets and (on the watch) the watch app.
/// The app and the iPhone widgets share one App Group container.
enum SharedStore {
    static let groupID = "group.com.kadiratilgan.namazvakti"
    static let defaults: UserDefaults = UserDefaults(suiteName: groupID) ?? .standard

    // MARK: Keys
    enum Key {
        static let place = "place"
        static let placeIsSet = "placeIsSet"
        static let autoLocation = "autoLocation"
        static let language = "appLanguage"      // "oto", "tr", "en", "de"
        static let theme = "theme"               // "sistem", "acik", "koyu"
        static let colorTheme = "colorTheme"     // AppTheme.rawValue: "bordo", "zumrut", "gece", "firuze", "kum"
        static let prayed = "prayed"             // [dayKey: [PrayerKind.rawValue]]
        static let notif = "notifSettings"
        static let special = "specialReminders"
        static let liveActivity = "liveActivity"
        static let dynamicIsland = "dynamicIsland"
        static let onboarded = "onboarded"
        static let calcMethod = "calcMethod"
        static let asrMethod = "asrMethod"
    }

    // MARK: Generic Codable helpers
    static func get<T: Decodable>(_ key: String, as type: T.Type) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func set<T: Encodable>(_ value: T, for key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }

    static func bool(_ key: String, default value: Bool) -> Bool {
        defaults.object(forKey: key) == nil ? value : defaults.bool(forKey: key)
    }

    // MARK: Place
    static var place: Place {
        get {
            guard placeIsSet, let p = get(Key.place, as: Place.self), p.isUsable else { return .fallback }
            return p
        }
        set {
            guard newValue.isUsable else { return }
            set(newValue, for: Key.place)
            defaults.set(true, forKey: Key.placeIsSet)
        }
    }

    static var placeIsSet: Bool {
        guard let p = get(Key.place, as: Place.self), p.isUsable else { return false }
        // Older versions may have a saved valid city but no explicit flag.
        return bool(Key.placeIsSet, default: true)
    }

    // MARK: Day keys
    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func reloadWidgets() {
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}

// MARK: - Notification settings

struct PrayerNotifSetting: Codable, Equatable {
    var on: Bool
    var before: Int      // minutes before the time starts, 0 = off
    var beforeEnd: Int   // minutes before the time ends, 0 = off
    var atStart: Bool? = nil   // notification when the time starts; nil (settings saved before 1.3) = on
    var sound: String    // "bildirim" or "sessiz" (older "titresim" = sessiz; "ezan"/"kisa" play the default sound)

    /// Shown on screen only: no sound. iPhone vibrates for a notification only when it plays a sound
    /// (or when the phone itself is on silent), so a separate "vibrate" option is not possible.
    var isSilent: Bool { sound == "sessiz" || sound == "titresim" }
    var notifyAtStart: Bool { atStart ?? true }
}

struct NotifSettings: Codable, Equatable {
    var master: Bool = true
    var perPrayer: [String: PrayerNotifSetting] = [
        PrayerKind.fajr.rawValue: .init(on: true, before: 15, beforeEnd: 0, sound: "bildirim"),
        PrayerKind.sunrise.rawValue: .init(on: false, before: 0, beforeEnd: 0, sound: "bildirim"),
        PrayerKind.dhuhr.rawValue: .init(on: true, before: 15, beforeEnd: 0, sound: "bildirim"),
        PrayerKind.asr.rawValue: .init(on: true, before: 15, beforeEnd: 0, sound: "bildirim"),
        PrayerKind.maghrib.rawValue: .init(on: true, before: 15, beforeEnd: 0, sound: "bildirim"),
        PrayerKind.isha.rawValue: .init(on: true, before: 15, beforeEnd: 0, sound: "bildirim")
    ]
    var quietHours: Bool = true

    func setting(_ kind: PrayerKind) -> PrayerNotifSetting {
        perPrayer[kind.rawValue] ?? .init(on: true, before: 0, beforeEnd: 0, sound: "bildirim")
    }

    static var stored: NotifSettings {
        get { SharedStore.get(SharedStore.Key.notif, as: NotifSettings.self) ?? NotifSettings() }
        set { SharedStore.set(newValue, for: SharedStore.Key.notif) }
    }
}

struct SpecialReminders: Codable, Equatable {
    var friday = true
    var suhoor = true
    var iftar = true
    var holyNights = true
    var makruh = false

    static var stored: SpecialReminders {
        get { SharedStore.get(SharedStore.Key.special, as: SpecialReminders.self) ?? SpecialReminders() }
        set { SharedStore.set(newValue, for: SharedStore.Key.special) }
    }
}

// MARK: - Localisation with an in-app language override

enum Loc {
    /// nil = follow the device ("Otomatik").
    static var override: String? {
        let v = SharedStore.defaults.string(forKey: SharedStore.Key.language) ?? "oto"
        return ["tr", "en", "de"].contains(v) ? v : nil
    }

    private static let bundleLock = NSLock()
    nonisolated(unsafe) private static var cachedBundle: (String, Bundle)?

    static var bundle: Bundle {
        guard let lang = override else { return .main }
        return bundleLock.withLock {
            if let c = cachedBundle, c.0 == lang { return c.1 }
            if let path = Bundle.main.path(forResource: lang, ofType: "lproj"), let b = Bundle(path: path) {
                cachedBundle = (lang, b)
                return b
            }
            return .main
        }
    }

    /// The language actually in use (for "Otomatik · currently …").
    static var activeLanguage: String {
        if let o = override { return o }
        let pref = Bundle.main.preferredLocalizations.first ?? "en"
        return ["tr", "en", "de"].contains(pref) ? pref : "en"
    }

    static var locale: Locale { Locale(identifier: activeLanguage) }

    static func s(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: s(key), locale: locale, arguments: args)
    }
}
