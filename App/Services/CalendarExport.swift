import EventKit
import Foundation

/// Puts prayer times into the iPhone calendar (its own "Namaz Vakti" calendar) or into an .ics file
/// that Outlook, Google Calendar and others can import.
enum CalendarExport {
    static let days = 30
    static let kinds: [PrayerKind] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    private static let calendarIDKey = "calendarID"
    private static let store = EKEventStore()
    enum ExportError: Error { case noAccess, invalidPlace }
    /// Sync and remove never run at the same time, so removing the calendar cannot be undone by a sync
    /// that was still running in the background.
    private static let lock = NSLock()

    static var hasAccess: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    static func requestAccess() async -> Bool {
        if hasAccess { return true }
        let granted = (try? await store.requestFullAccessToEvents()) ?? false
        if granted { lock.withLock { store.reset() } }   // the store only sees the user's calendars after a reset
        return granted
    }

    /// Writes the next 30 days into the app's own calendar, replacing what was there. Returns the number of events.
    @discardableResult
    static func sync(place: Place, onlyIfEnabled: Bool = false) throws -> Int {
        lock.lock(); defer { lock.unlock() }
        if onlyIfEnabled && !isSyncing { return 0 }   // turned off meanwhile
        guard hasAccess else { throw ExportError.noAccess }
        let place = onlyIfEnabled ? SharedStore.place : place
        guard SharedStore.placeIsSet, place.isUsable else { throw ExportError.invalidPlace }
        do {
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
                e.title = "🕌 " + (t.isEstimated ? Loc.s("Tahmini") + " · " : "") + k.name
                e.startDate = t.time(k)
                e.endDate = t.time(k).addingTimeInterval(15 * 60)
                e.timeZone = place.timeZone
                e.notes = place.city + (t.isEstimated ? "\n" + Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.") : "")
                e.availability = .free
                try store.save(e, span: .thisEvent, commit: false)
                count += 1
            }
        }
        try store.commit()
        // Only an explicit "add to calendar" turns syncing on; a background refresh never does.
        if !onlyIfEnabled { SharedStore.defaults.set(true, forKey: SharedStore.Key.calendarSync) }
        return count
        } catch {
            store.reset() // discard any uncommitted changes
            throw error
        }
    }

    /// Deletes the app's calendar and stops keeping it up to date.
    static func remove() throws {
        SharedStore.defaults.set(false, forKey: SharedStore.Key.calendarSync)   // a waiting background sync skips itself
        lock.lock(); defer { lock.unlock() }
        SharedStore.defaults.set(false, forKey: SharedStore.Key.calendarSync)   // and stays off after a running one
        guard let id = SharedStore.defaults.string(forKey: calendarIDKey) else { return }
        guard hasAccess else { throw ExportError.noAccess }
        if let c = store.calendar(withIdentifier: id) {
            do { try store.removeCalendar(c, commit: true) }
            catch { store.reset(); throw error }
        }
        SharedStore.defaults.removeObject(forKey: calendarIDKey)
    }

    static var hasSavedCalendar: Bool { SharedStore.defaults.string(forKey: calendarIDKey) != nil }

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
        guard place.isUsable else { throw ExportError.invalidPlace }
        let cal = place.calendar
        let start = cal.startOfDay(for: Date())
        let utc = DateFormatter()
        utc.locale = Locale(identifier: "en_US_POSIX")
        utc.timeZone = TimeZone(identifier: "UTC")
        utc.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let stamp = utc.string(from: Date())

        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Namaz Vakti//TR", "CALSCALE:GREGORIAN",
                     "X-WR-CALNAME:Namaz Vakti · \(escape(place.city))"]
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: offset, to: start),
                  let t = PrayerEngine.times(for: day, place: place) else { continue }
            for k in kinds {
                let s = t.time(k)
                lines += ["BEGIN:VEVENT",
                          "UID:\(SharedStore.dayKey(day, calendar: cal))-\(k.rawValue)-\(Int((place.lat * 10000).rounded()))-\(Int((place.lon * 10000).rounded()))@namazvakti",
                          "DTSTAMP:\(stamp)",
                          "DTSTART:\(utc.string(from: s))",
                          "DTEND:\(utc.string(from: s.addingTimeInterval(15 * 60)))",
                          "SUMMARY:\(escape((t.isEstimated ? Loc.s("Tahmini") + " · " : "") + k.name))",
                          "LOCATION:\(escape(place.city))",
                          "TRANSP:TRANSPARENT",
                          "END:VEVENT"]
            }
        }
        lines.append("END:VCALENDAR")
        let safeCity = place.city.folding(options: .diacriticInsensitive, locale: nil).filter { $0.isLetter || $0.isNumber }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("NamazVakti-\(safeCity.isEmpty ? "takvim" : safeCity).ics")
        try (lines.map(fold).joined(separator: "\r\n") + "\r\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\r\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\n")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: ";", with: "\\;")
    }

    // RFC 5545: fold each content line to at most 75 UTF-8 bytes without breaking a scalar.
    private static func fold(_ line: String) -> String {
        var result = ""
        var count = 0
        for scalar in line.unicodeScalars {
            let bytes = String(scalar).utf8.count
            if count + bytes > 75 { result += "\r\n "; count = 1 }
            result.unicodeScalars.append(scalar)
            count += bytes
        }
        return result
    }
}
