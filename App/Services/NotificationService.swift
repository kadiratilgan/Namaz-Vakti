import Foundation
import UserNotifications

/// Schedules local notifications for the coming days (iOS keeps at most 64 pending requests).
enum NotificationService {
    static let center = UNUserNotificationCenter.current()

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

    private struct Pending {
        let id: String
        let date: Date
        let title: String
        let body: String
        let category: String?
        let sound: String
        let info: [String: String]
        let alwaysAllowed: Bool   // ignores quiet hours (fajr)
        var priority = 1          // 0: "time has started" · 1: reminders, Friday, Ramadan · 2: holy nights, makruh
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

    static func reschedule(place: Place, settings: NotifSettings, special: SpecialReminders) async {
        let run: Task<Void, Never> = chainLock.withLock {
            let previous = lastRun
            let gen = nextGeneration()
            let task = Task.detached(priority: .utility) {
                await previous?.value
                guard isCurrent(gen) else { return }
                await schedule(gen: gen, place: place, settings: settings, special: special)
            }
            lastRun = task
            return task
        }
        await run.value
    }

    private static func schedule(gen: Int, place: Place, settings: NotifSettings, special: SpecialReminders) async {
        center.removeAllPendingNotificationRequests()
        registerCategories()
        guard settings.master else { return }
        // No location yet (permission refused, no city chosen): no notifications for the example city.
        guard SharedStore.placeIsSet else { return }

        let cal = Calendar.current
        let now = Date()
        // Prayers already marked as performed get no "time is ending" warning.
        let prayed = SharedStore.get(SharedStore.Key.prayed, as: [String: [String]].self) ?? [:]
        var items: [Pending] = []

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now),
                  let t = PrayerEngine.times(for: day, place: place) else { continue }
            let key = SharedStore.dayKey(day, calendar: place.calendar)

            for kind in PrayerKind.allCases {
                let s = settings.setting(kind)
                guard s.on else { continue }
                let start = t.time(kind)
                let info = ["kind": kind.rawValue, "day": key]
                let category = kind.isFard ? Category.start : nil

                if s.notifyAtStart {
                    items.append(Pending(id: "nv.\(key).\(kind.rawValue).start", date: start,
                                         title: Loc.f("%@ vakti girdi", kind.name),
                                         body: "\(place.city) · \(Fmt.time(start))",
                                         category: category, sound: s.sound, info: info, alwaysAllowed: kind == .fajr, priority: 0))
                }
                if s.before > 0 {
                    let at = start.addingTimeInterval(TimeInterval(-s.before * 60))
                    // Without a "time has started" notification this reminder is the main one for the prayer.
                    items.append(Pending(id: "nv.\(key).\(kind.rawValue).before", date: at,
                                         title: Loc.f("%@ vaktine %lld dk kaldı", kind.name, s.before),
                                         body: "\(place.city) · \(Fmt.time(start))",
                                         category: nil, sound: s.sound, info: info, alwaysAllowed: kind == .fajr,
                                         priority: s.notifyAtStart ? 1 : 0))
                }
                if kind.isFard, s.beforeEnd > 0, !(prayed[key]?.contains(kind.rawValue) ?? false),
                   let end = PrayerEngine.endOfTime(for: kind, on: day, place: place) {
                    let at = end.addingTimeInterval(TimeInterval(-s.beforeEnd * 60))
                    items.append(Pending(id: endID(kind: kind, dayKey: key), date: at,
                                         title: Loc.f("%@ vaktinin çıkmasına %lld dk kaldı", kind.name, s.beforeEnd),
                                         body: "\(place.city) · \(Fmt.time(end))",
                                         category: Category.end, sound: s.sound, info: info, alwaysAllowed: kind == .fajr))
                }
            }

            // Friday prayer
            if special.friday, place.calendar.component(.weekday, from: day) == 6 {
                let prayer = FridayPrayer.time(on: day, times: t, calendar: place.calendar)
                let at = prayer.addingTimeInterval(-Double(FridayPrayer.reminderBefore) * 60)
                items.append(Pending(id: "nv.\(key).friday", date: at, title: Loc.s("Cuma namazı"),
                                     body: Loc.f("Cuma namazı %@ · %lld dk sonra", Fmt.time(prayer), FridayPrayer.reminderBefore),
                                     category: nil, sound: "bildirim", info: [:], alwaysAllowed: false))
            }
            // Ramadan
            if PrayerEngine.isRamadan(day) {
                if special.suhoor {
                    let at = t.time(.fajr).addingTimeInterval(-45 * 60)
                    items.append(Pending(id: "nv.\(key).suhoor", date: at, title: Loc.s("Sahur (Ramazan)"),
                                         body: Loc.f("İmsak %@", Fmt.time(t.time(.fajr))), category: nil, sound: "bildirim", info: [:], alwaysAllowed: true))
                }
                if special.iftar {
                    items.append(Pending(id: "nv.\(key).iftar", date: t.time(.maghrib), title: Loc.s("İftar (Ramazan)"),
                                         body: Loc.s("Akşam vaktinde iftar bildirimi"), category: nil, sound: "ezan", info: [:], alwaysAllowed: true))
                }
            }
            // Holy nights (from the Umm al-Qura calendar; announced dates can differ by a day)
            if special.holyNights, let name = holyNightKey(on: day) {
                items.append(Pending(id: "nv.\(key).holy", date: t.time(.maghrib), title: Loc.s(name),
                                     body: Loc.s("Hayırlı geceler"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 2))
            }
            // Makruh times
            if special.makruh {
                items.append(Pending(id: "nv.\(key).makruh1", date: t.time(.sunrise), title: Loc.s("Kerahat vakti"),
                                     body: Loc.s("Güneş doğduktan sonraki yaklaşık 45 dakika"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 2))
                items.append(Pending(id: "nv.\(key).makruh2", date: t.time(.maghrib).addingTimeInterval(-45 * 60), title: Loc.s("Kerahat vakti"),
                                     body: Loc.s("Akşam vaktine kadar namaz kılınması mekruhtur"), category: nil, sound: "bildirim", info: [:], alwaysAllowed: false, priority: 2))
            }
        }

        // The "time has started" notifications (or the reminder that replaces them) come first, so they keep arriving for a whole week even if the app
        // is not opened; reminders fill the remaining places, nearest first.
        let future = items.filter { $0.date > now }
        var chosen = future.filter { $0.priority == 0 }.sorted { $0.date < $1.date }
        if chosen.count > limit - 1 { chosen = Array(chosen.prefix(limit - 1)) }
        for p in future.filter({ $0.priority > 0 }).sorted(by: { ($0.priority, $0.date) < ($1.priority, $1.date) }) {
            if chosen.count >= limit - 1 { break }
            chosen.append(p)
        }
        // A last note after the final scheduled time: without opening the app no new notifications can be planned.
        if let last = chosen.filter({ $0.priority == 0 }).map(\.date).max() {
            chosen.append(Pending(id: "nv.openapp", date: last.addingTimeInterval(120), title: Loc.s("Namaz Vakti"),
                                  body: Loc.s("Bildirimlerin devam etmesi için uygulamayı aç."), category: nil,
                                  sound: "bildirim", info: [:], alwaysAllowed: false, priority: 2))
        }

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
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: p.date)
            let request = UNNotificationRequest(identifier: p.id, content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            try? await center.add(request)
        }
        // If an older run added something in between, remove whatever does not belong to this run.
        guard isCurrent(gen) else { return }
        let keep = Set(chosen.map(\.id))
        let stray = await center.pendingNotificationRequests().map(\.identifier)
            .filter { !keep.contains($0) && !$0.hasPrefix("nv.snooze.") }
        if !stray.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stray) }
    }

    static func endID(kind: PrayerKind, dayKey: String) -> String { "nv.\(dayKey).\(kind.rawValue).end" }

    static func removeEndWarning(kind: PrayerKind, day: Date, calendar: Calendar) {
        center.removePendingNotificationRequests(withIdentifiers: [endID(kind: kind, dayKey: SharedStore.dayKey(day, calendar: calendar))])
    }

    /// Whether the user allowed notifications (the test button reports honestly when they did not).
    static func isAllowed() async -> Bool {
        let s = await center.notificationSettings().authorizationStatus
        return s == .authorized || s == .provisional || s == .ephemeral
    }

    static func snooze(_ content: UNNotificationContent, minutes: Int = 10) {
        guard let copy = content.mutableCopy() as? UNMutableNotificationContent else { return }
        let request = UNNotificationRequest(identifier: "nv.snooze.\(UUID().uuidString)", content: copy,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(minutes * 60), repeats: false))
        center.add(request)
    }

    static func sendNow(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "nv.now.\(UUID().uuidString)", content: content,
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
    private static func holyNightKey(on day: Date) -> String? {
        let cal = PrayerEngine.hijriCalendar
        guard let next = Calendar.current.date(byAdding: .day, value: 1, to: day) else { return nil }
        let h = PrayerEngine.hijriDate(next)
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
        if m == 7, d <= 7, Calendar.current.component(.weekday, from: next) == 6 { return "Regaib Kandili" }
        return nil
    }
}
