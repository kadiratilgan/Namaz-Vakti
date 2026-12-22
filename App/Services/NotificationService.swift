import Foundation
import UserNotifications

/// Schedules local notifications for the coming days (iOS keeps at most 64 pending requests).
enum NotificationService {
    static let center = UNUserNotificationCenter.current()
    static let issueChanged = Notification.Name("nv.notificationIssueChanged")
    private static let issueKey = "notificationScheduleIssue"
    static var lastIssue: String? { SharedStore.defaults.string(forKey: issueKey) }

    private static func report(_ issue: String?) {
        if let issue { SharedStore.defaults.set(issue, forKey: issueKey) }
        else { SharedStore.defaults.removeObject(forKey: issueKey) }
        NotificationCenter.default.post(name: issueChanged, object: nil)
    }

    enum Category {
        static let start = "PRAYER_START"
        static let end = "PRAYER_END"
    }
    enum Action {
        static let snooze = "SNOOZE"
    }

    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func registerCategories() {
        let snooze = UNNotificationAction(identifier: Action.snooze, title: Loc.f("%lld dk ertele", 10), options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Category.start, actions: [], intentIdentifiers: [], options: []),
            UNNotificationCategory(identifier: Category.end, actions: [snooze], intentIdentifiers: [], options: [])
        ])
    }

    // MARK: Scheduling

    struct Pending {
        let id: String
        let date: Date
        let title: String
        let body: String
        let category: String?
        let sound: String
        let info: [String: String]
        let alwaysAllowed: Bool   // ignores quiet hours (fajr)
        var priority = 3          // 0: main prayer alerts; 1: holy nights/Friday; 2: Ramadan; 3: other reminders
    }

    /// iOS keeps at most 64 pending requests. A few are left free for snoozes and the test notification.
    private static let limit = 60

    /// Every reschedule gets a number; an older run that is still going stops as soon as a newer one starts,
    /// so quick changes in Settings can never bring back notifications from an earlier setting.
    private static let genLock = NSLock()
    nonisolated(unsafe) private static var generation = 0
    private static func nextGeneration() -> Int { genLock.lock(); defer { genLock.unlock() }; generation += 1; return generation }
    private static func isCurrent(_ g: Int) -> Bool { genLock.lock(); defer { genLock.unlock() }; return g == generation }

    /// Runs one after another: a new request waits for the previous run to finish, and runs that have been
    /// overtaken by a newer request are skipped. So two runs never add or remove notifications at the same time.
    private static let chainLock = NSLock()
    nonisolated(unsafe) private static var lastRun: Task<Void, Never>?

    static func reschedule() async {
        let run: Task<Void, Never> = chainLock.withLock {
            let previous = lastRun
            let gen = nextGeneration()
            let task = Task.detached(priority: .utility) {
                await previous?.value
                guard isCurrent(gen) else { return }
                await schedule(gen: gen, place: SharedStore.place, settings: NotifSettings.stored, special: SpecialReminders.stored)
            }
            lastRun = task
            return task
        }
        await run.value
    }

    /// Pure planning, separated from the system notification center for deterministic tests.
    static func plan(now: Date, place: Place, settings: NotifSettings, special: SpecialReminders,
                     prayed: [String: [String]], capacity: Int = 60) -> [Pending] {
        guard settings.master, place.isUsable, capacity > 0 else { return [] }
        let cal = place.calendar
        var items: [Pending] = []

        // Include yesterday: its isha end warning can still be in the future before today's fajr.
        // The future filter below discards entries whose actual fire time has already passed.
        for day in PrayerEngine.dayAnchors(from: now, place: place, offsets: -1...6) {
            guard let t = PrayerEngine.times(for: day, place: place) else { continue }
            let key = SharedStore.dayKey(day, calendar: cal)
            let firstItem = items.count

            for kind in PrayerKind.allCases {
                let s = settings.setting(kind)
                guard s.on else { continue }
                let start = t.time(kind)
                let info = ["kind": kind.rawValue, "day": key, "place": placeScope(place)]
                let city = place.city + (t.isEstimated ? " · " + Loc.s("Tahmini") : "")
                let category = kind.isFard ? Category.start : nil

                if s.notifyAtStart {
                    items.append(Pending(id: "nv.\(key).\(kind.rawValue).start", date: start,
                                         title: Loc.f("%@ vakti girdi", kind.name),
                                         body: "\(city) · \(Fmt.time(start, in: place.timeZone))",
                                         category: category, sound: s.sound, info: info, alwaysAllowed: kind == .fajr, priority: 0))
                }
                if s.before > 0 {
                    let at = start.addingTimeInterval(TimeInterval(-s.before * 60))
                    // Without a "time has started" notification this reminder is the main one for the prayer.
                    items.append(Pending(id: "nv.\(key).\(kind.rawValue).before", date: at,
                                         title: Loc.f("%@ vaktine %lld dk kaldı", kind.name, s.before),
                                         body: "\(city) · \(Fmt.time(start, in: place.timeZone))",
                                         category: nil, sound: s.sound, info: info, alwaysAllowed: kind == .fajr,
                                         priority: s.notifyAtStart ? 3 : 0))
                }
                if kind.isFard, s.beforeEnd > 0, !(prayed[key]?.contains(kind.rawValue) ?? false),
                   let end = PrayerEngine.endOfTime(for: kind, on: day, place: place) {
                    // A short time slot must never receive its end warning before it starts.
                    let lead = min(s.beforeEnd, max(0, Int(floor(end.timeIntervalSince(start) / 60)) - 1))
                    guard lead > 0 else { continue }
                    let at = end.addingTimeInterval(TimeInterval(-lead * 60))
                    var endInfo = info
                    endInfo["end"] = String(end.timeIntervalSince1970)
                    items.append(Pending(id: endID(kind: kind, dayKey: key), date: at,
                                         title: Loc.f("%@ vaktinin çıkmasına %lld dk kaldı", kind.name, lead),
                                         body: "\(city) · \(Fmt.time(end, in: place.timeZone))",
                                         category: Category.end, sound: s.sound, info: endInfo, alwaysAllowed: kind == .fajr,
                                         priority: !s.notifyAtStart && s.before == 0 ? 0 : 3))
                }
            }

            // Friday prayer
            if special.friday, place.calendar.component(.weekday, from: day) == 6 {
                let prayer = FridayPrayer.time(on: day, times: t, calendar: place.calendar)
                let at = prayer.addingTimeInterval(-Double(FridayPrayer.reminderBefore) * 60)
                items.append(Pending(id: "nv.\(key).friday", date: at, title: Loc.s("Cuma namazı"),
                                     body: Loc.f("Cuma namazı %@ · %lld dk sonra", Fmt.time(prayer, in: place.timeZone), FridayPrayer.reminderBefore),
                                     category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 1))
            }
            // Ramadan
            if PrayerEngine.isRamadan(day, place: place) {
                if special.suhoor {
                    let at = t.time(.fajr).addingTimeInterval(-45 * 60)
                    items.append(Pending(id: "nv.\(key).suhoor", date: at, title: Loc.s("Sahur (Ramazan)"),
                                         body: Loc.f("İmsak %@", Fmt.time(t.time(.fajr), in: place.timeZone)), category: nil, sound: "bildirim", info: [:], alwaysAllowed: true, priority: 2))
                }
                if special.iftar {
                    items.append(Pending(id: "nv.\(key).iftar", date: t.time(.maghrib), title: Loc.s("İftar (Ramazan)"),
                                         body: Loc.s("Akşam vaktinde iftar bildirimi"), category: nil, sound: "ezan", info: [:], alwaysAllowed: true, priority: 2))
                }
            }
            // Holy nights (from the Umm al-Qura calendar; announced dates can differ by a day)
            if special.holyNights, let name = holyNightKey(on: day, place: place) {
                items.append(Pending(id: "nv.\(key).holy", date: t.time(.maghrib), title: Loc.s(name),
                                     body: Loc.s("Hayırlı geceler"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 1))
            }
            // Makruh times
            if special.makruh {
                items.append(Pending(id: "nv.\(key).makruh1", date: t.time(.sunrise), title: Loc.s("Kerahat vakti"),
                                     body: Loc.s("Güneş doğduktan sonraki yaklaşık 45 dakika"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 3))
                items.append(Pending(id: "nv.\(key).makruh2", date: t.time(.maghrib).addingTimeInterval(-45 * 60), title: Loc.s("Kerahat vakti"),
                                     body: Loc.s("Akşam vaktine kadar namaz kılınması mekruhtur"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 3))
            }
            if t.isEstimated {
                for i in firstItem..<items.count where items[i].info.isEmpty {
                    let p = items[i]
                    items[i] = Pending(id: p.id, date: p.date, title: p.title,
                                       body: Loc.s("Tahmini") + " · " + p.body, category: p.category,
                                       sound: p.sound, info: p.info, alwaysAllowed: p.alwaysAllowed, priority: p.priority)
                }
            }
        }

        // The "time has started" notifications (or the reminder that replaces them) come first, so they keep arriving for a whole week even if the app
        // is not opened; reminders fill the remaining places, nearest first.
        let future = items.filter { $0.date > now }
        var chosen = future.filter { $0.priority == 0 }.sorted { $0.date < $1.date }
        if chosen.count > capacity - 1 { chosen = Array(chosen.prefix(capacity - 1)) }
        for p in future.filter({ $0.priority > 0 }).sorted(by: { ($0.priority, $0.date) < ($1.priority, $1.date) }) {
            if chosen.count >= capacity - 1 { break }
            chosen.append(p)
        }
        // A last note after the final scheduled time: without opening the app no new notifications can be planned.
        if let last = chosen.map(\.date).max() {
            chosen.append(Pending(id: "nv.openapp", date: last.addingTimeInterval(120), title: Loc.s("Namaz Vakti"),
                                  body: Loc.s("Bildirimlerin devam etmesi için uygulamayı aç."), category: nil,
                                  sound: "bildirim", info: [:], alwaysAllowed: false, priority: 2))
        }

        return chosen
    }

    private static func placeScope(_ place: Place) -> String {
        "\(place.lat)|\(place.lon)|\(place.timeZone.identifier)"
    }

    static func validSnooze(info: [AnyHashable: Any], place: Place, settings: NotifSettings,
                            prayed: [String: [String]], now: Date, fireDate: Date) -> Bool {
        guard settings.master, let raw = info["kind"] as? String, let kind = PrayerKind(rawValue: raw),
              kind.isFard, settings.setting(kind).on, settings.setting(kind).beforeEnd > 0,
              let day = info["day"] as? String, !(prayed[day]?.contains(raw) ?? false),
              info["place"] as? String == placeScope(place),
              let rawEnd = info["end"] as? String, let seconds = Double(rawEnd), seconds.isFinite,
              fireDate > now else { return false }
        let end = Date(timeIntervalSince1970: seconds)
        // The prayer's current end may have moved due to a calculation-method change.
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let anchor = place.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
              let actualEnd = PrayerEngine.endOfTime(for: kind, on: anchor, place: place),
              actualEnd == end else { return false }
        return fireDate < end
    }

    private static func schedule(gen: Int, place: Place, settings: NotifSettings, special: SpecialReminders) async {
        registerCategories()
        let now = Date()
        let prayed = SharedStore.get(SharedStore.Key.prayed, as: [String: [String]].self) ?? [:]
        let located = SharedStore.placeIsSet
        let existing = await center.pendingNotificationRequests()
        guard isCurrent(gen) else { return }
        let retained = existing.filter { request in
            if request.identifier.hasPrefix("nv.now.") { return true }
            guard request.identifier.hasPrefix("nv.snooze."), located,
                  let rawFire = request.content.userInfo["fire"] as? String, let fire = Double(rawFire), fire.isFinite else { return false }
            return validSnooze(info: request.content.userInfo, place: place, settings: settings,
                               prayed: prayed, now: now, fireDate: Date(timeIntervalSince1970: fire))
        }
        let allowed = await isAllowed()
        guard isCurrent(gen) else { return }
        let chosen = located && settings.master && allowed
            ? plan(now: now, place: place, settings: settings, special: special, prayed: prayed,
                   capacity: min(limit, max(0, 64 - retained.count))) : []
        let keep = Set(retained.map(\.identifier)).union(chosen.map(\.id))
        let remove = existing.map(\.identifier).filter { !keep.contains($0) }
        if !remove.isEmpty { center.removePendingNotificationRequests(withIdentifiers: remove) }
        guard located, settings.master, allowed else {
            report(located && settings.master && !allowed ? "Bildirim izni yok. Ayarlar’dan izin ver." : nil)
            return
        }
        var failure = false
        let previous = Dictionary(uniqueKeysWithValues: existing.map { ($0.identifier, $0) })

        // Nothing is dropped during quiet hours: in northern Europe Isha can be after 23:00 in summer.
        // Reminders in quiet hours arrive silently instead; the prayer-time notifications themselves keep their sound.
        for p in chosen {
            guard isCurrent(gen) else { return }
            let content = UNMutableNotificationContent()
            content.title = p.title
            content.body = p.body
            content.userInfo = p.info
            if let c = p.category { content.categoryIdentifier = c }
            let quiet = settings.quietHours && !p.alwaysAllowed && !p.id.hasSuffix(".start") && inQuietHours(p.date)
            content.sound = quiet ? nil : sound(p.sound)
            content.interruptionLevel = quiet ? .passive : .timeSensitive
            let comps = PrayerEngine.notificationDateComponents(for: p.date)
            let request = UNNotificationRequest(identifier: p.id, content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            do {
                try await center.add(request) // Same identifier replaces an existing request without clearing the queue.
            } catch {
                failure = true
                // Keep a still-correct request; otherwise remove an outdated city/time/settings request.
                if let old = previous[p.id], !matches(old, request) {
                    center.removePendingNotificationRequests(withIdentifiers: [p.id])
                }
            }
        }
        guard isCurrent(gen) else { return }
        report(failure ? "Bazı bildirimler planlanamadı. Uygulamayı yeniden aç veya tekrar dene." : nil)
    }

    private static func matches(_ a: UNNotificationRequest, _ b: UNNotificationRequest) -> Bool {
        guard let x = a.trigger as? UNCalendarNotificationTrigger,
              let y = b.trigger as? UNCalendarNotificationTrigger else { return false }
        return x.dateComponents == y.dateComponents && a.content.title == b.content.title
            && a.content.body == b.content.body && a.content.categoryIdentifier == b.content.categoryIdentifier
            && a.content.interruptionLevel == b.content.interruptionLevel
            && a.content.sound == b.content.sound
            && NSDictionary(dictionary: a.content.userInfo).isEqual(to: b.content.userInfo)
    }

    static func endID(kind: PrayerKind, dayKey: String) -> String { "nv.\(dayKey).\(kind.rawValue).end" }

    static func removeEndWarning(kind: PrayerKind, day: Date, calendar: Calendar) {
        center.removePendingNotificationRequests(withIdentifiers: [endID(kind: kind, dayKey: SharedStore.dayKey(day, calendar: calendar))])
    }

    /// Whether the user allowed notifications (the test button reports honestly when they did not).
    static func isAllowed() async -> Bool {
        let s = await center.notificationSettings().authorizationStatus
        #if os(iOS)
        if s == .ephemeral { return true }
        #endif
        return s == .authorized || s == .provisional
    }

    static func snooze(_ content: UNNotificationContent, minutes: Int = 10) async {
        let now = Date()
        guard minutes > 0 else { return }
        let fireDate = now.addingTimeInterval(Double(minutes) * 60)
        // Share the scheduling chain so a rebuild cannot delete a newly added snooze.
        let run: Task<Void, Never> = chainLock.withLock {
            let previous = lastRun
            let task = Task.detached(priority: .utility) {
                await previous?.value
                let prayed = SharedStore.get(SharedStore.Key.prayed, as: [String: [String]].self) ?? [:]
                guard SharedStore.placeIsSet,
                      validSnooze(info: content.userInfo, place: SharedStore.place, settings: NotifSettings.stored,
                                  prayed: prayed, now: Date(), fireDate: fireDate),
                      let copy = content.mutableCopy() as? UNMutableNotificationContent,
                      let raw = copy.userInfo["kind"] as? String, let kind = PrayerKind(rawValue: raw),
                      let rawEnd = copy.userInfo["end"] as? String, let end = Double(rawEnd) else { return }
                let pending = await center.pendingNotificationRequests()
                guard pending.count < 64 else { return }
                var info = copy.userInfo
                info["fire"] = String(fireDate.timeIntervalSince1970)
                copy.userInfo = info
                let lead = max(1, Int(ceil((end - fireDate.timeIntervalSince1970) / 60)))
                copy.title = Loc.f("%@ vaktinin çıkmasına %lld dk kaldı", kind.name, lead)
                let comps = PrayerEngine.notificationDateComponents(for: fireDate)
                let request = UNNotificationRequest(identifier: "nv.snooze.\(UUID().uuidString)", content: copy,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
                do { try await center.add(request) }
                catch { report("Bildirim ertelenemedi. Lütfen tekrar dene.") }
            }
            lastRun = task
            return task
        }
        await run.value
    }

    static func sendNow(title: String, body: String) async throws {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        try await center.add(UNNotificationRequest(identifier: "nv.now.test", content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
    }

    // MARK: Helpers

    /// Quiet hours: 23:00 – 04:30 (fajr is always delivered).
    private static func inQuietHours(_ date: Date) -> Bool {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        let m = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        return m >= 23 * 60 || m < 4 * 60 + 30
    }

    /// "sessiz" (and the older "titresim") shows the notification without sound. Custom adhan sounds are used
    /// when the files are in the app bundle; otherwise the default sound.
    private static func sound(_ name: String) -> UNNotificationSound? {
        if name == "sessiz" || name == "titresim" { return nil }
        let file: String? = name == "ezan" ? "ezan.caf" : name == "kisa" ? "ezan_kisa.caf" : nil
        if let file, Bundle.main.url(forResource: file, withExtension: nil) != nil {
            return UNNotificationSound(named: UNNotificationSoundName(file))
        }
        return .default
    }

    /// Evening before the holy night (the night begins at maghrib).
    private static func holyNightKey(on day: Date, place: Place) -> String? {
        let cal = PrayerEngine.hijriCalendar(for: place)
        guard let next = place.calendar.date(byAdding: .day, value: 1, to: day) else { return nil }
        let h = PrayerEngine.hijriDate(next, place: place)
        let m = cal.component(.month, from: h), d = cal.component(.day, from: h)
        switch (m, d) {
        case (3, 12): return "Mevlid Kandili"
        case (7, 27): return "Miraç Kandili"
        case (8, 15): return "Berat Kandili"
        case (9, 27): return "Kadir Gecesi"
        case (10, 1): return "Ramazan Bayramı"
        case (12, 10): return "Kurban Bayramı"
        default: break
        }
        // Regaib: the night before the first Friday of Rajab (same rule as the calendar).
        if m == 7, d <= 7, place.calendar.component(.weekday, from: next) == 6 { return "Regaib Kandili" }
        return nil
    }
}
