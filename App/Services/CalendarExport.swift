import EventKit
import Foundation

/// Puts prayer times into the iPhone calendar (its own "Namaz Vakti" calendar) or into an .ics file
/// that Outlook, Google Calendar and others can import.
enum CalendarExport {
    static let days = 30
    static let kinds: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    private static let calendarIDKey = "calendarID"
    private static let store = EKEventStore()
    /// Sync and remove never run at the same time, so removing the calendar cannot be undone by a sync
    /// that was still running in the background.
    private static let lock = NSLock()

    static var hasAccess: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    static func requestAccess() async -> Bool {
        if hasAccess { return true }
        let granted = (try? await store.requestFullAccessToEvents()) ?? false
        if granted { store.reset() }   // the store only sees the user's calendars after a reset
        return granted
    }

    /// Writes the next 30 days into the app's own calendar, replacing what was there. Returns the number of events.
    @discardableResult
    static func sync(place: Place, onlyIfEnabled: Bool = false) throws -> Int {
        lock.lock(); defer { lock.unlock() }
        if onlyIfEnabled && !isSyncing { return 0 }   // turned off meanwhile
        guard hasAccess else { return 0 }
        let calendar = try ownCalendar()
        let cal = place.calendar
        let start = cal.startOfDay(for: Date())
        let end = cal.date(byAdding: .day, value: days + 1, to: start) ?? start

        let old = store.events(matching: store.predicateForEvents(withStart: start.addingTimeInterval(-86_400), end: end.addingTimeInterval(86_400), calendars: [calendar]))
        for e in old { try store.remove(e, span: .thisEvent, commit: false) }

        var count = 0
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: offset, to: start),
                  let t = PrayerEngine.times(for: day, place: place) else { continue }
            for k in kinds {
                let e = EKEvent(eventStore: store)
                e.calendar = calendar
                e.title = "🕌 " + k.name
                e.startDate = t.time(k)
                e.endDate = t.time(k).addingTimeInterval(15 * 60)
                e.timeZone = place.timeZone
                e.notes = place.city
                e.availability = .free
                try store.save(e, span: .thisEvent, commit: false)
                count += 1
            }
        }
        try store.commit()
        // Only an explicit "add to calendar" turns syncing on; a background refresh never does.
        if !onlyIfEnabled { SharedStore.defaults.set(true, forKey: SharedStore.Key.calendarSync) }
        return count
    }

    /// Deletes the app's calendar and stops keeping it up to date.
    static func remove() throws {
        SharedStore.defaults.set(false, forKey: SharedStore.Key.calendarSync)   // a waiting background sync skips itself
        lock.lock(); defer { lock.unlock() }
        SharedStore.defaults.set(false, forKey: SharedStore.Key.calendarSync)   // and stays off after a running one
        guard hasAccess, let id = SharedStore.defaults.string(forKey: calendarIDKey),
              let c = store.calendar(withIdentifier: id) else { return }
        try store.removeCalendar(c, commit: true)
        SharedStore.defaults.removeObject(forKey: calendarIDKey)
    }

    static var isSyncing: Bool { SharedStore.bool(SharedStore.Key.calendarSync, default: false) }

    private static func ownCalendar() throws -> EKCalendar {
        if let id = SharedStore.defaults.string(forKey: calendarIDKey), let c = store.calendar(withIdentifier: id) {
            return c
        }
        let c = EKCalendar(for: .event, eventStore: store)
        c.title = "Namaz Vakti"
        c.cgColor = CGColor(red: 0.48, green: 0.14, blue: 0.22, alpha: 1)
        // Prefer the account where new events go (iCloud, Exchange…), so the calendar syncs to the user's other devices.
        c.source = store.defaultCalendarForNewEvents?.source
            ?? store.sources.first { $0.sourceType == .calDAV }
            ?? store.sources.first { $0.sourceType == .local }
        try store.saveCalendar(c, commit: true)
        SharedStore.defaults.set(c.calendarIdentifier, forKey: calendarIDKey)
        return c
    }

    // MARK: .ics file

    static func icsFile(place: Place) throws -> URL {
        let cal = place.calendar
        let start = cal.startOfDay(for: Date())
        let utc = DateFormatter()
        utc.locale = Locale(identifier: "en_US_POSIX")
        utc.timeZone = TimeZone(identifier: "UTC")
        utc.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let stamp = utc.string(from: Date())

        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Namaz Vakti//TR", "CALSCALE:GREGORIAN",
                     "X-WR-CALNAME:Namaz Vakti · \(place.city)"]
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: offset, to: start),
                  let t = PrayerEngine.times(for: day, place: place) else { continue }
            for k in kinds {
                let s = t.time(k)
                lines += ["BEGIN:VEVENT",
                          "UID:\(SharedStore.dayKey(day, calendar: cal))-\(k.rawValue)@namazvakti",
                          "DTSTAMP:\(stamp)",
                          "DTSTART:\(utc.string(from: s))",
                          "DTEND:\(utc.string(from: s.addingTimeInterval(15 * 60)))",
                          "SUMMARY:\(escape(k.name))",
                          "LOCATION:\(escape(place.city))",
                          "TRANSP:TRANSPARENT",
                          "END:VEVENT"]
            }
        }
        lines.append("END:VCALENDAR")
        let safeCity = place.city.folding(options: .diacriticInsensitive, locale: nil).filter { $0.isLetter || $0.isNumber }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("NamazVakti-\(safeCity.isEmpty ? "takvim" : safeCity).ics")
        try lines.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: ";", with: "\\;")
    }
}
