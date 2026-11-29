import XCTest
@testable import NamazVakti

final class PrayerEngineTests: XCTestCase {
    private let cities: [Place] = [
        Place(lat: 41.0082, lon: 28.9784, city: "İstanbul"),
        Place(lat: 39.9334, lon: 32.8597, city: "Ankara"),
        Place(lat: 52.52, lon: 13.405, city: "Berlin"),
        Place(lat: 48.1351, lon: 11.582, city: "München"),
        Place(lat: 21.4225, lon: 39.8262, city: "Mekke")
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
}
