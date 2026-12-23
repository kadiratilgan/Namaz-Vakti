import XCTest
@testable import NamazVakti

final class PrayerEngineTests: XCTestCase {
    func testWidgetPaletteContrast() {
        func luminance(_ rgb: UInt32) -> Double {
            func linear(_ channel: UInt32) -> Double {
                let v = Double(channel & 255) / 255
                return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(rgb >> 16) + 0.7152 * linear(rgb >> 8) + 0.0722 * linear(rgb)
        }
        func ratio(_ a: UInt32, _ b: UInt32) -> Double {
            let x = luminance(a), y = luminance(b)
            return (max(x, y) + 0.05) / (min(x, y) + 0.05)
        }
        // Raw background and a conservative model of the Home Screen sheen.
        for theme in AppTheme.allCases {
            let p = theme.palette
            for base in [p.widgetA, p.widgetB] {
                let red = min((base >> 16) + 27, 255)
                let green = min(((base >> 8) & 255) + 27, 255)
                let blue = min((base & 255) + 27, 255)
                let sheen = (red << 16) | (green << 8) | blue
                for background in [base, sheen] {
                    for color in [p.cream, p.widgetSubLight, p.widgetGoldLight] {
                        XCTAssertGreaterThanOrEqual(ratio(color, background), 4.5, "\(theme.rawValue) light widget")
                    }
                }
            }
            for color in [p.cream, p.widgetSubDark, p.gold] {
                XCTAssertGreaterThanOrEqual(ratio(color, 0x1B1B1B), 4.5, "\(theme.rawValue) dark widget")
            }
        }
    }

    func testLiveActivityThemeStateIsBackwardCompatible() throws {
        let state = PrayerActivityAttributes.ContentState(currentKey: "fajr", nextKey: "sunrise",
            currentStart: Date(), nextDate: Date(), showIsland: true, colorThemeID: "firuze")
        let data = try JSONEncoder().encode(state)
        XCTAssertEqual(try JSONDecoder().decode(PrayerActivityAttributes.ContentState.self, from: data).colorTheme, .firuze)
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        old.removeValue(forKey: "colorThemeID")
        let oldData = try JSONSerialization.data(withJSONObject: old)
        let decoded = try JSONDecoder().decode(PrayerActivityAttributes.ContentState.self, from: oldData)
        XCTAssertNil(decoded.colorThemeID)
        XCTAssertEqual(decoded.colorTheme, AppTheme.current)
    }

    private let cities: [Place] = [
        Place(lat: 41.0082, lon: 28.9784, city: "İstanbul", tz: "Europe/Istanbul"),
        Place(lat: 39.9334, lon: 32.8597, city: "Ankara", tz: "Europe/Istanbul"),
        Place(lat: 52.52, lon: 13.405, city: "Berlin", tz: "Europe/Berlin"),
        Place(lat: 48.1351, lon: 11.582, city: "München", tz: "Europe/Berlin"),
        Place(lat: 21.4225, lon: 39.8262, city: "Mekke", tz: "Asia/Riyadh")
    ]

    private let berlin = Place(lat: 52.52, lon: 13.405, city: "Berlin", tz: "Europe/Berlin")

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    func testTimesAreInOrderAllYear() {
        for place in cities {
            for month in 1...12 {
                let t = PrayerEngine.times(for: date(2026, month, 15), place: place)
                XCTAssertNotNil(t, "\(place.city) \(month)")
                guard let t else { continue }
                let list = PrayerKind.allCases.map { t.time($0) }
                XCTAssertEqual(list, list.sorted(), "\(place.city) month \(month) out of order")
            }
        }
    }

    func testEveryMethodGivesOrderedTimes() {
        defer { SharedStore.defaults.removeObject(forKey: SharedStore.Key.calcMethod) }
        for method in CalcMethod.allCases {
            SharedStore.defaults.set(method.rawValue, forKey: SharedStore.Key.calcMethod)
            for place in cities {
                for month in [1, 6] {
                    guard let t = PrayerEngine.times(for: date(2026, month, 21), place: place) else {
                        XCTFail("\(method) \(place.city) \(month)"); continue
                    }
                    let list = PrayerKind.allCases.map { t.time($0) }
                    XCTAssertEqual(list, list.sorted(), "\(method) \(place.city) month \(month)")
                }
            }
        }
    }

    func testHanafiAsrIsLater() {
        defer { SharedStore.defaults.removeObject(forKey: SharedStore.Key.asrMethod) }
        let d = date(2026, 6, 21)
        SharedStore.defaults.set("standard", forKey: SharedStore.Key.asrMethod)
        let standard = PrayerEngine.times(for: d, place: cities[0])!.time(.asr)
        SharedStore.defaults.set("hanafi", forKey: SharedStore.Key.asrMethod)
        let hanafi = PrayerEngine.times(for: d, place: cities[0])!.time(.asr)
        XCTAssertGreaterThan(hanafi, standard)
    }

    func testMomentAlwaysHasFutureNext() {
        let place = cities[2]
        var now = date(2026, 11, 26)
        for _ in 0..<48 {
            let m = PrayerEngine.moment(at: now, place: place)
            XCTAssertNotNil(m)
            if let m {
                XCTAssertGreaterThan(m.nextDate, now)
                XCTAssertLessThanOrEqual(m.currentStart, now)
                XCTAssert((0...1).contains(m.progress(at: now)))
            }
            now = now.addingTimeInterval(1800)
        }
    }

    func testQiblaAndDistance() {
        XCTAssertEqual(PrayerEngine.qibla(cities[2]), 136.7, accuracy: 1.0)   // Berlin
        XCTAssertEqual(PrayerEngine.qibla(cities[0]), 151.6, accuracy: 1.5)   // İstanbul
        XCTAssertEqual(PrayerEngine.distanceToKaaba(cities[2]), 4130, accuracy: 30)
    }

    func testIstanbulSummerTimesArePlausible() {
        // Diyanet İstanbul, late June: imsak ~03:2x, akşam ~20:3x (local time)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let d = cal.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 12))!
        let t = PrayerEngine.times(for: d, place: cities[0], calendar: cal)!
        let hm = { (x: Date) -> Int in let c = cal.dateComponents([.hour, .minute], from: x); return c.hour! * 60 + c.minute! }
        XCTAssert((3 * 60 + 10...3 * 60 + 40).contains(hm(t.time(.fajr))), "imsak \(hm(t.time(.fajr)))")
        XCTAssert((20 * 60 + 30...20 * 60 + 55).contains(hm(t.time(.maghrib))), "akşam \(hm(t.time(.maghrib)))")
    }

    func testRamadanDetection() {
        // Ramadan 1448 begins around 8 February 2027
        XCTAssertTrue(PrayerEngine.isRamadan(date(2027, 2, 20)))
        XCTAssertFalse(PrayerEngine.isRamadan(date(2026, 11, 26)))
    }

    func testEveryPrayerHasTranslations() {
        for lang in ["en", "de"] {
            guard let path = Bundle.main.path(forResource: lang, ofType: "lproj"), let b = Bundle(path: path) else {
                return XCTFail("missing \(lang).lproj")
            }
            for k in PrayerKind.allCases {
                let v = b.localizedString(forKey: k.key, value: nil, table: nil)
                XCTAssertNotEqual(v, k.key, "\(k.key) not translated to \(lang)")
            }
        }
    }

    func testMinuteOffsetsShiftTimes() {
        defer { SharedStore.defaults.removeObject(forKey: SharedStore.Key.offsets) }
        let day = Date()
        let before = PrayerEngine.times(for: day, place: berlin)!
        var o = TimeOffsets(); o[.maghrib] = 5; o[.fajr] = -3
        TimeOffsets.stored = o
        let after = PrayerEngine.times(for: day, place: berlin)!
        XCTAssertEqual(after.time(.maghrib).timeIntervalSince(before.time(.maghrib)), 300, accuracy: 61)
        XCTAssertEqual(after.time(.fajr).timeIntervalSince(before.time(.fajr)), -180, accuracy: 61)
    }

    func testHighLatitudeRuleGivesTimesInSummerNorth() {
        defer {
            SharedStore.defaults.removeObject(forKey: SharedStore.Key.highLat)
            SharedStore.defaults.removeObject(forKey: SharedStore.Key.calcMethod)
        }
        let oslo = Place(lat: 59.91, lon: 10.75, city: "Oslo", tz: "Europe/Oslo")
        let june = DateComponents(calendar: oslo.calendar, year: 2026, month: 6, day: 21, hour: 12).date!
        for m in [CalcMethod.muslimWorldLeague, .france] {
            SharedStore.defaults.set(m.rawValue, forKey: SharedStore.Key.calcMethod)
            for r in HighLatRule.allCases {
                SharedStore.defaults.set(r.rawValue, forKey: SharedStore.Key.highLat)
                let t = PrayerEngine.times(for: june, place: oslo)
                XCTAssertNotNil(t, "\(m) \(r)")
                if let t { XCTAssertLessThan(t.time(.maghrib), t.time(.isha), "\(m) \(r)") }
            }
        }
    }

    func testHijriOffsetMovesDate() {
        defer { SharedStore.defaults.removeObject(forKey: SharedStore.Key.hijriOffset) }
        let d = Date()
        let base = PrayerEngine.hijriCalendar.component(.day, from: d)
        SharedStore.defaults.set(1, forKey: SharedStore.Key.hijriOffset)
        let shifted = PrayerEngine.hijriCalendar.component(.day, from: PrayerEngine.hijriDate(d))
        XCTAssertNotEqual(base, shifted)
    }

    func testIcsFileIsValid() throws {
        let url = try CalendarExport.icsFile(place: berlin)
        let text = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(text.hasPrefix("BEGIN:VCALENDAR"))
        XCTAssertEqual(text.components(separatedBy: "BEGIN:VEVENT").count - 1, CalendarExport.days * CalendarExport.kinds.count)
    }

    private var tokyo: Place { Place(lat: 35.6762, lon: 139.6503, city: "Tokyo", tz: "Asia/Tokyo") }

    func testHijriDayAndMonthNameFollowTheChosenCity() throws {
        let localMidnight = try XCTUnwrap(tokyo.calendar.date(from: DateComponents(year: 2027, month: 3, day: 1)))
        let hijriTokyo = PrayerEngine.hijriCalendar(for: tokyo)
        XCTAssertEqual(hijriTokyo.timeZone, tokyo.timeZone)
        let expected = hijriTokyo.dateComponents([.month, .day], from: localMidnight)
        XCTAssertEqual(expected.month, 9)
        XCTAssertEqual(expected.day, 22)
        XCTAssertEqual(Fmt.monthName(localMidnight, in: tokyo.timeZone, locale: Locale(identifier: "tr_TR")).lowercased(), "mart")
        XCTAssertEqual(PrayerEngine.hijriDate(localMidnight, place: tokyo, offset: 1), tokyo.calendar.date(byAdding: .day, value: 1, to: localMidnight))
    }

    func testCivilDayAnchorsDoNotRepeatWhenPhoneChangesItsClock() throws {
        // Berlin moves its clocks forward this weekend; the old iteration of phone wall time
        // yielded 28 March twice in Tokyo instead of including 29 March.
        let now = try XCTUnwrap(berlin.calendar.date(from: DateComponents(year: 2027, month: 3, day: 27, hour: 16, minute: 30)))
        let days = PrayerEngine.dayAnchors(from: now, place: tokyo, offsets: 0...2)
        XCTAssertEqual(days.map { SharedStore.dayKey($0, calendar: tokyo.calendar) }, ["2027-03-28", "2027-03-29", "2027-03-30"])
        XCTAssertTrue(days.allSatisfy { tokyo.calendar.component(.hour, from: $0) == 0 })
    }

    func testHijriOffsetUsesCivilDayAcrossDaylightSaving() throws {
        let midnight = try XCTUnwrap(berlin.calendar.date(from: DateComponents(year: 2027, month: 3, day: 28)))
        let following = PrayerEngine.hijriDate(midnight, place: berlin, offset: 1)
        XCTAssertEqual(berlin.calendar.component(.day, from: following), 29)
        XCTAssertEqual(berlin.calendar.component(.hour, from: following), 0)
        XCTAssertEqual(following.timeIntervalSince(midnight), 23 * 3600, accuracy: 1)
    }

    func testPreviousEveningIshaEndWarningStillOccursAfterMidnight() throws {
        // Following midnight, the previous day's isha ends at today's fajr. Planning must include it.
        let midnight = try XCTUnwrap(berlin.calendar.date(from: DateComponents(year: 2026, month: 12, day: 20)))
        let days = PrayerEngine.dayAnchors(from: midnight, place: berlin, offsets: -1...6)
        let previous = try XCTUnwrap(days.first)
        XCTAssertEqual(SharedStore.dayKey(previous, calendar: berlin.calendar), "2026-12-19")
        let end = try XCTUnwrap(PrayerEngine.endOfTime(for: .isha, on: previous, place: berlin))
        let today = try XCTUnwrap(PrayerEngine.times(for: midnight, place: berlin))
        XCTAssertEqual(end, today.time(.fajr))
        XCTAssertGreaterThan(end.addingTimeInterval(-15 * 60), midnight)
    }

    func testUTCNotificationComponentsPreserveBothRepeatedLocalHours() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let first = try XCTUnwrap(utc.date(from: DateComponents(year: 2027, month: 10, day: 31, hour: 0, minute: 30)))
        let second = first.addingTimeInterval(3600)
        XCTAssertEqual(berlin.calendar.component(.hour, from: first), berlin.calendar.component(.hour, from: second))
        for instant in [first, second] {
            let components = PrayerEngine.notificationDateComponents(for: instant)
            XCTAssertEqual(components.timeZone, utc.timeZone)
            XCTAssertEqual(components.date, instant)
        }
        XCTAssertNotEqual(PrayerEngine.notificationDateComponents(for: first).hour, PrayerEngine.notificationDateComponents(for: second).hour)
    }

    private func withCalculationDefaults(_ body: () throws -> Void) rethrows {
        let keys = [SharedStore.Key.calcMethod, SharedStore.Key.asrMethod, SharedStore.Key.highLat,
                    SharedStore.Key.offsets, SharedStore.Key.hijriOffset]
        let defaults = SharedStore.defaults
        let saved = keys.map { defaults.object(forKey: $0) }
        defer {
            for (key, value) in zip(keys, saved) {
                if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
            }
        }
        defaults.set(CalcMethod.turkey.rawValue, forKey: SharedStore.Key.calcMethod)
        defaults.set(AsrMethod.standard.rawValue, forKey: SharedStore.Key.asrMethod)
        defaults.set(HighLatRule.auto.rawValue, forKey: SharedStore.Key.highLat)
        defaults.set(0, forKey: SharedStore.Key.hijriOffset)
        TimeOffsets.stored = TimeOffsets()
        try body()
    }

    func testMidnightBeforePreviousIshaStarts() throws {
        try withCalculationDefaults {
            let freiburg = Place(lat: 47.999, lon: 7.842, city: "Freiburg", tz: "Europe/Berlin")
            let now = try XCTUnwrap(freiburg.calendar.date(from: DateComponents(year: 2027, month: 6, day: 21)))
            let m = try XCTUnwrap(PrayerEngine.moment(at: now, place: freiburg))
            XCTAssertEqual(m.current, .maghrib)
            XCTAssertEqual(m.next, .isha)
            XCTAssertTrue(m.nextDay < now)
            XCTAssertLessThanOrEqual(m.currentStart, now)
            XCTAssertGreaterThan(m.nextDate, now)
        }
    }

    func testPolarFallbackAndExtremeOffsetsPreserveOrder() throws {
        try withCalculationDefaults {
            let tromso = Place(lat: 69.65, lon: 18.96, city: "Tromsø", tz: "Europe/Oslo")
            let day = try XCTUnwrap(tromso.calendar.date(from: DateComponents(year: 2027, month: 6, day: 21)))
            let estimated = try XCTUnwrap(PrayerEngine.times(for: day, place: tromso))
            XCTAssertTrue(estimated.isEstimated)
            var o = TimeOffsets()
            o[.maghrib] = 30; o[.isha] = -30
            TimeOffsets.stored = o
            let berlinSummer = try XCTUnwrap(PrayerEngine.times(for: day, place: berlin))
            XCTAssertLessThan(berlinSummer.time(.maghrib), berlinSummer.time(.isha))
            XCTAssertTrue(berlinSummer.offsetsLimited)
            for place in [tromso, Place(lat: -77.85, lon: 166.67, city: "McMurdo", tz: "Antarctica/McMurdo")] {
                let start = try XCTUnwrap(place.calendar.date(from: DateComponents(year: 2027, month: 12, day: 15)))
                var previous: DayTimes?
                o[.isha] = 30; o[.fajr] = -30; TimeOffsets.stored = o
                for d in PrayerEngine.dayAnchors(from: start, place: place, offsets: 0...7) {
                    let t = try XCTUnwrap(PrayerEngine.times(for: d, place: place))
                    let values = t.ordered.map(\.1)
                    XCTAssertTrue(zip(values, values.dropFirst()).allSatisfy { $1.timeIntervalSince($0) >= 60 })
                    if let previous { XCTAssertGreaterThanOrEqual(t.time(.fajr).timeIntervalSince(previous.time(.isha)), 60) }
                    previous = t
                }
            }
        }
    }

    func testNotificationPlanPrioritizesSpecialDays() throws {
        try withCalculationDefaults {
            let now = try XCTUnwrap(berlin.calendar.date(from: DateComponents(year: 2027, month: 3, day: 4)))
            let items = NotificationService.plan(now: now, place: berlin, settings: NotifSettings(), special: SpecialReminders(), prayed: [:])
            XCTAssertLessThanOrEqual(items.count, 60)
            XCTAssertEqual(items.filter { $0.id.hasSuffix(".start") }.count, 35)
            XCTAssertTrue(items.contains { $0.id == "nv.2027-03-05.holy" })
            XCTAssertTrue(items.contains { $0.id == "nv.2027-03-08.holy" })
            XCTAssertTrue(items.contains { $0.id.hasSuffix(".friday") })
            XCTAssertTrue(items.contains { $0.id.hasSuffix(".suhoor") })
            XCTAssertTrue(items.contains { $0.id.hasSuffix(".iftar") })
        }
    }

    func testShortPrayerEndWarningAndSnooze() throws {
        try withCalculationDefaults {
            let oslo = Place(lat: 59.91, lon: 10.75, city: "Oslo", tz: "Europe/Oslo")
            let day = try XCTUnwrap(oslo.calendar.date(from: DateComponents(year: 2027, month: 6, day: 21)))
            let t = try XCTUnwrap(PrayerEngine.times(for: day, place: oslo))
            var settings = NotifSettings()
            for k in PrayerKind.allCases {
                settings.perPrayer[k.rawValue] = .init(on: k == .maghrib, before: 0, beforeEnd: 45, sound: "bildirim")
            }
            let items = NotificationService.plan(now: day, place: oslo, settings: settings, special: SpecialReminders(), prayed: [:])
            let warning = try XCTUnwrap(items.first { $0.id == "nv.2027-06-21.maghrib.end" })
            XCTAssertGreaterThan(warning.date, t.time(.maghrib))
            XCTAssertLessThan(warning.date, t.time(.isha))
            let fire = warning.date.addingTimeInterval(600)
            XCTAssertTrue(NotificationService.validSnooze(info: warning.info, place: oslo, settings: settings, prayed: [:], now: warning.date, fireDate: fire))
            XCTAssertFalse(NotificationService.validSnooze(info: warning.info, place: oslo, settings: settings, prayed: ["2027-06-21": ["maghrib"]], now: warning.date, fireDate: fire))
            XCTAssertFalse(NotificationService.validSnooze(info: warning.info, place: berlin, settings: settings, prayed: [:], now: warning.date, fireDate: fire))
            XCTAssertFalse(NotificationService.validSnooze(info: warning.info, place: oslo, settings: settings, prayed: [:], now: warning.date, fireDate: t.time(.isha)))
        }
    }

    func testInvalidPlaceDoesNotBecomeConfigured() {
        let missing = Place(lat: 52.52, lon: 13.405, city: "Berlin")
        let invalid = Place(lat: 52.52, lon: 13.405, city: "Berlin", tz: "not/a/timezone")
        XCTAssertFalse(missing.isUsable)
        XCTAssertNil(PrayerEngine.times(for: Date(), place: missing))
        XCTAssertTrue(NotificationService.plan(now: Date(), place: missing, settings: NotifSettings(), special: SpecialReminders(), prayed: [:]).isEmpty)
        XCTAssertFalse(invalid.isUsable)
        XCTAssertFalse(Place(lat: .nan, lon: 13.405, city: "Berlin", tz: "Europe/Berlin").isUsable)
        XCTAssertTrue(berlin.isUsable)
    }

    func testICSExportsDifferentCityIdentifiers() throws {
        let a = try String(contentsOf: CalendarExport.icsFile(place: berlin), encoding: .utf8)
        let b = try String(contentsOf: CalendarExport.icsFile(place: tokyo), encoding: .utf8)
        let idsA = Set(a.components(separatedBy: "\r\n").filter { $0.hasPrefix("UID:") })
        let idsB = Set(b.components(separatedBy: "\r\n").filter { $0.hasPrefix("UID:") })
        XCTAssertFalse(idsA.isEmpty)
        XCTAssertFalse(idsB.isEmpty)
        XCTAssertTrue(idsA.isDisjoint(with: idsB))
    }

    func testEndOnlyNotificationIsPrimary() throws {
        try withCalculationDefaults {
            let now = try XCTUnwrap(berlin.calendar.date(from: DateComponents(year: 2027, month: 3, day: 4)))
            var settings = NotifSettings()
            settings.perPrayer[PrayerKind.asr.rawValue] = .init(on: true, before: 0, beforeEnd: 15, atStart: false, sound: "bildirim")
            let items = NotificationService.plan(now: now, place: berlin, settings: settings, special: SpecialReminders(), prayed: [:])
            XCTAssertTrue(items.contains { $0.id.hasSuffix(".asr.end") && $0.priority == 0 })
            XCTAssertFalse(items.contains { $0.id.hasSuffix(".asr.start") })
        }
    }

}

final class QiblaCompassTests: XCTestCase {
    func testWMM2025ReferenceValues() throws {
        // NOAA WMM2025testvalues.pdf: date, altitude in km, latitude, longitude, declination.
        let cases: [(Double, Double, Double, Double, Double)] = [
            (2025, 0, 80, 0, 1.28), (2025, 0, 0, 120, -0.16), (2025, 0, -80, 240, 68.78),
            (2025, 100, 80, 0, 0.85), (2025, 100, 0, 120, -0.15), (2025, 100, -80, 240, 68.21),
            (2027.5, 0, 80, 0, 2.59), (2027.5, 0, 0, 120, -0.24), (2027.5, 0, -80, 240, 68.49),
            (2027.5, 100, 80, 0, 2.16), (2027.5, 100, 0, 120, -0.23), (2027.5, 100, -80, 240, 67.93)
        ]
        for (year, height, lat, lon, expected) in cases {
            let actual = try XCTUnwrap(MagneticDeclination.degrees(latitude: lat, longitude: lon, year: year, altitudeKm: height))
            XCTAssertEqual(actual, expected, accuracy: 0.01)
        }
    }

    func testInvalidOrExpiredMagneticModelFailsSafely() throws {
        XCTAssertNil(MagneticDeclination.degrees(latitude: 45, longitude: 8, year: 2030))
        XCTAssertNil(MagneticDeclination.degrees(latitude: 45, longitude: 8, year: 2024.9))
        XCTAssertNil(MagneticDeclination.degrees(latitude: 90, longitude: 0, year: 2026))
        XCTAssertNil(MagneticDeclination.degrees(latitude: .nan, longitude: 0, year: 2026))
        // Plus/minus 180 longitude convention must be equivalent.
        let east = try XCTUnwrap(MagneticDeclination.degrees(latitude: -45, longitude: 240, year: 2026))
        let west = try XCTUnwrap(MagneticDeclination.degrees(latitude: -45, longitude: -120, year: 2026))
        XCTAssertEqual(east, west, accuracy: 0.000001)
    }

    func testTrueNorthAndAccuracyTiers() throws {
        func reading(_ accuracy: Double, trueHeading: Double = 140) -> QiblaGuidance {
            QiblaGuidance(reading: CompassReading(trueHeading: trueHeading, magneticHeading: 123, accuracy: accuracy), qibla: 142, declination: 5)
        }
        let good = reading(7)
        XCTAssertEqual(good.quality, .good)
        XCTAssertEqual(good.heading, 140)
        XCTAssertTrue(good.isNear)
        XCTAssertEqual(reading(10).quality, .good)
        XCTAssertFalse(reading(10).isNear) // combined uncertainty is too high for confirmation
        XCTAssertEqual(reading(10.01).quality, .approximate)
        XCTAssertFalse(reading(10.01).isNear)
        XCTAssertEqual(reading(25).quality, .approximate)
        XCTAssertFalse(reading(25).isNear)
        XCTAssertEqual(reading(25.01).quality, .approximate)
        XCTAssertEqual(reading(25.01).heading, 140)
        XCTAssertFalse(reading(25.01).isNear)
        XCTAssertEqual(reading(60).quality, .approximate)
        XCTAssertFalse(reading(60).isNear)
        XCTAssertEqual(reading(90.01).quality, .calibration)
        XCTAssertNil(reading(90.01).heading)
        XCTAssertEqual(reading(-1).quality, .calibration)
        XCTAssertEqual(reading(.nan).quality, .calibration)
        XCTAssertEqual(reading(.infinity).quality, .calibration)
    }

    func testManualCityWithoutLocationPermission() throws {
        let reading = CompassReading(trueHeading: -1, magneticHeading: 358, accuracy: 4)
        let corrected = QiblaGuidance(reading: reading, qibla: 2, declination: 5)
        XCTAssertEqual(corrected.quality, .approximate)
        XCTAssertEqual(corrected.heading, 3)
        XCTAssertEqual(corrected.difference, -1)
        XCTAssertTrue(corrected.usedMagneticCorrection)
        XCTAssertFalse(corrected.isNear)
        let west = QiblaGuidance(reading: reading, qibla: 350, declination: -8)
        XCTAssertEqual(west.heading, 350)
        XCTAssertEqual(west.difference, 0)
        XCTAssertFalse(west.isNear)
        let unknown = QiblaGuidance(reading: reading, qibla: 2, declination: nil)
        XCTAssertEqual(unknown.quality, .correctionUnavailable)
        XCTAssertNil(unknown.heading)
        XCTAssertNil(unknown.difference)
    }

    func testDialKeepsTurningWhileUncalibrated() {
        // 1.4 behaviour: the dial follows the sensor even when accuracy is poor or unknown.
        let poor = QiblaGuidance(reading: CompassReading(trueHeading: 140, magneticHeading: 123, accuracy: 120), qibla: 142, declination: 5)
        XCTAssertEqual(poor.quality, .calibration)
        XCTAssertEqual(poor.displayHeading, 140)
        XCTAssertEqual(poor.displayDifference, 2)
        XCTAssertFalse(poor.isFacing)
        let magnetic = QiblaGuidance(reading: CompassReading(trueHeading: -1, magneticHeading: 130, accuracy: 15), qibla: 140, declination: 5)
        XCTAssertEqual(magnetic.displayHeading, 135)
        XCTAssertEqual(magnetic.displayDifference, 5)
        let facing = QiblaGuidance(reading: CompassReading(trueHeading: 139, magneticHeading: 130, accuracy: 15), qibla: 140, declination: 5)
        XCTAssertTrue(facing.isFacing)
    }

    func testMissingAndInvalidSensors() {
        let waiting = QiblaGuidance(reading: nil, qibla: 140, declination: nil)
        XCTAssertEqual(waiting.quality, .waiting)
        XCTAssertEqual(QiblaGuidance(reading: nil, qibla: 140, declination: nil, supported: false).quality, .unavailable)
        let bad = CompassReading(trueHeading: -1, magneticHeading: .nan, accuracy: 1)
        XCTAssertEqual(QiblaGuidance(reading: bad, qibla: 140, declination: 5).quality, .calibration)
        let north = CompassReading(trueHeading: 359, magneticHeading: 5, accuracy: 2)
        XCTAssertEqual(QiblaGuidance(reading: north, qibla: 1, declination: nil).difference, 2)
        XCTAssertEqual(QiblaGuidance(reading: north, qibla: .nan, declination: nil).quality, .calibration)
    }

    func testUnverifiedCityCannotConfirmAlignment() {
        let reading = CompassReading(trueHeading: 140, magneticHeading: 123, accuracy: 3)
        let result = QiblaGuidance(reading: reading, qibla: 140, declination: nil, locationVerified: false)
        XCTAssertEqual(result.quality, .approximate)
        XCTAssertFalse(result.isNear)
        XCTAssertEqual(result.difference, 0)
    }



    func testPointerTargetsKaabaNotNorth() throws {
        let cases: [(Double, Double, Double)] = [
            (136, 0, 136), (136, 90, 46), (136, 136, 0),
            (136, 270, -134), (1, 359, 2), (359, 1, -2),
            (293, 0, -67), (180, 0, -180)
        ]
        for (bearing, heading, expected) in cases {
            let reading = CompassReading(trueHeading: heading, magneticHeading: heading, accuracy: 3)
            let result = QiblaGuidance(reading: reading, qibla: bearing, declination: nil)
            XCTAssertEqual(try XCTUnwrap(result.difference), expected, accuracy: 0.000001)
        }
    }

    func testBearingFromDifferentCities() throws {
        // Independent great-circle initial bearings to the Kaaba.
        let cities: [(Double, Double, Double)] = [
            (47.999, 7.842, 124.774), (52.52, 13.405, 136.685),
            (41.0082, 28.9784, 151.621), (40.7128, -74.006, 58.482),
            (35.6762, 139.6503, 292.999), (-33.8688, 151.2093, 277.500)
        ]
        for (lat, lon, expected) in cities {
            let place = Place(lat: lat, lon: lon, city: "Test", tz: "Etc/UTC")
            let bearing = PrayerEngine.qibla(place)
            XCTAssertEqual(bearing, expected, accuracy: 0.1)
            XCTAssertEqual(QiblaGuidance.turnAngle(qibla: bearing, heading: bearing), 0, accuracy: 0.000001)
            XCTAssertNotEqual(QiblaGuidance.turnAngle(qibla: bearing, heading: 0), 0)
        }
    }

    func testMagneticMeasurementSurvivesLossOfTrueNorth() throws {
        let raw = CompassReading(trueHeading: 125, magneticHeading: 121, accuracy: 4)
        let magnetic = raw.magneticOnly()
        XCTAssertEqual(magnetic.reference, .magnetic)
        XCTAssertEqual(magnetic.heading, 121)
        let corrected = QiblaGuidance(reading: magnetic, qibla: 125, declination: 4)
        XCTAssertEqual(try XCTUnwrap(corrected.difference), 0, accuracy: 0.000001)
        XCTAssertFalse(corrected.isNear)
    }

    func testStaleReadingRetainsApproximateArrowButNotConfirmation() throws {
        let raw = CompassReading(trueHeading: 125, magneticHeading: 121, accuracy: 4)
        let stale = QiblaGuidance(reading: raw, qibla: 125, declination: nil, readingFresh: false)
        XCTAssertEqual(stale.quality, .approximate)
        XCTAssertEqual(try XCTUnwrap(stale.difference), 0, accuracy: 0.000001)
        XCTAssertFalse(stale.isNear)
        let fresh = QiblaGuidance(reading: raw, qibla: 125, declination: nil)
        XCTAssertTrue(fresh.isNear)
    }

}
