import SwiftUI
import CoreLocation

/// App-wide state. Settings are persisted in the shared App Group so widgets see the same values.
@MainActor
final class AppState: ObservableObject {
    private let d = SharedStore.defaults
    private typealias K = SharedStore.Key

    @Published var place: Place = SharedStore.place
    @Published var language: String { didSet { d.set(language, forKey: K.language); afterChange() } }
    @Published var theme: String { didSet { d.set(theme, forKey: K.theme) } }
    /// Colour theme (app colours, widgets and Home Screen icon together).
    @Published private(set) var colorTheme: AppTheme
    enum IconStatus: Equatable { case idle, changing, failed, unavailable }
    @Published private(set) var iconStatus: IconStatus = .idle
    @Published var autoLocation: Bool {
        didSet {
            d.set(autoLocation, forKey: K.autoLocation)
            if autoLocation {
                requestAutomaticLocation()
            } else {
                locationRequest = UUID()
                geocoder.cancelGeocode()
                locationCurrent = false
                locationStatus = nil
            }
        }
    }
    @Published private(set) var locationStatus: String?
    /// Only real problems are shown as a card. The short "Konum güncelleniyor…" step at every launch is not:
    /// it appeared for a moment and disappeared, pushing the whole screen down and up (a visible jolt).
    var locationIssue: String? {
        guard let s = locationStatus, s != "Konum güncelleniyor…" else { return nil }
        return s
    }
    @Published private(set) var locationCurrent = false
    @Published private(set) var notificationIssue = NotificationService.lastIssue
    @Published var notif: NotifSettings { didSet { NotifSettings.stored = notif; reschedule() } }
    @Published var special: SpecialReminders { didSet { SpecialReminders.stored = special; reschedule() } }
    @Published var liveActivity: Bool { didSet { d.set(liveActivity, forKey: K.liveActivity); syncLiveActivity() } }
    @Published var dynamicIsland: Bool { didSet { d.set(dynamicIsland, forKey: K.dynamicIsland); syncLiveActivity() } }
    @Published var onboarded: Bool { didSet { d.set(onboarded, forKey: K.onboarded) } }
    @Published var calcMethod: CalcMethod { didSet { d.set(calcMethod.rawValue, forKey: K.calcMethod); afterChange() } }
    @Published var asrMethod: AsrMethod { didSet { d.set(asrMethod.rawValue, forKey: K.asrMethod); afterChange() } }
    @Published var highLat: HighLatRule { didSet { d.set(highLat.rawValue, forKey: K.highLat); afterChange() } }
    @Published var offsets: TimeOffsets { didSet { TimeOffsets.stored = offsets; afterChange() } }
    @Published var hijriOffset: Int { didSet { d.set(hijriOffset, forKey: K.hijriOffset); afterChange() } }
    @Published var timeFormat: TimeFormat { didSet { d.set(timeFormat.rawValue, forKey: K.timeFormat); afterChange() } }
    @Published var fridayMinutes: Int? { didSet { FridayPrayer.fixedMinutes = fridayMinutes; reschedule() } }
    @Published var fridayBefore: Int { didSet { FridayPrayer.reminderBefore = fridayBefore; reschedule() } }
    @Published var savedPlaces: [SavedPlace] { didSet { SavedPlace.stored = savedPlaces } }
    /// Prayer tracker: day key ("2026-12-13") → prayers marked as performed. Stays on the device.
    @Published var prayed: [String: [String]] { didSet { SharedStore.set(prayed, for: K.prayed) } }

    let location = LocationService()
    private let geocoder = CLGeocoder()
    private var locationRequest = UUID()
    private var notificationObserver: NSObjectProtocol?

    /// Days are counted in the chosen city's time zone, like the prayer times themselves.
    private func trackerKey(_ day: Date) -> String { SharedStore.dayKey(day, calendar: place.calendar) }

    func isPrayed(_ kind: PrayerKind, on day: Date) -> Bool {
        prayed[trackerKey(day)]?.contains(kind.rawValue) ?? false
    }

    func togglePrayed(_ kind: PrayerKind, on day: Date) {
        guard SharedStore.placeIsSet, kind.isFard else { return }
        let key = trackerKey(day)
        var list = prayed[key] ?? []
        if let i = list.firstIndex(of: kind.rawValue) {
            list.remove(at: i)
            prayed[key] = list.isEmpty ? nil : list
            reschedule()   // brings back the "time is ending" warning
        } else {
            list.append(kind.rawValue)
            prayed[key] = list
            // Already prayed: no "time is ending" warning for this prayer. Remove it now, and plan again so a
            // planning run that was already going cannot bring it back.
            NotificationService.removeEndWarning(kind: kind, day: day, calendar: place.calendar)
            reschedule()
        }
    }

    /// Number of the five daily prayers marked on a day.
    func prayedCount(on day: Date) -> Int {
        (prayed[trackerKey(day)] ?? []).filter { $0 != PrayerKind.sunrise.rawValue }.count
    }

    init() {
        // First launch: pick the method used in the phone's region. Earlier users who never changed it keep
        // Diyanet, which was the default until 1.2, so their times do not shift after the update.
        if d.string(forKey: K.calcMethod) == nil {
            let isNewUser = !d.bool(forKey: K.onboarded)
            let method = isNewUser ? CalcMethod.regionDefault() : .turkey
            d.set(method.rawValue, forKey: K.calcMethod)
            if isNewUser, method == .karachi, d.string(forKey: K.asrMethod) == nil {
                d.set(AsrMethod.hanafi.rawValue, forKey: K.asrMethod)   // South Asia mostly follows the Hanafi asr
            }
        }
        language = d.string(forKey: K.language) ?? "oto"
        prayed = SharedStore.get(K.prayed, as: [String: [String]].self) ?? [:]
        theme = d.string(forKey: K.theme) ?? "sistem"
        colorTheme = AppTheme.current
        autoLocation = SharedStore.bool(K.autoLocation, default: true)
        notif = NotifSettings.stored
        special = SpecialReminders.stored
        liveActivity = SharedStore.bool(K.liveActivity, default: true)
        dynamicIsland = SharedStore.bool(K.dynamicIsland, default: true)
        onboarded = d.bool(forKey: K.onboarded)
        calcMethod = CalcMethod.stored
        asrMethod = AsrMethod.stored
        highLat = HighLatRule.stored
        offsets = TimeOffsets.stored
        hijriOffset = d.integer(forKey: K.hijriOffset)
        timeFormat = TimeFormat.stored
        fridayMinutes = FridayPrayer.fixedMinutes
        fridayBefore = FridayPrayer.reminderBefore
        savedPlaces = SavedPlace.stored

        // UI tests: skip onboarding, use a fixed city and the requested language/theme.
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uitest") {
            onboarded = true
            autoLocation = false
            let p = Place(lat: 52.52, lon: 13.405, city: "Berlin", tz: "Europe/Berlin")
            place = p
            SharedStore.place = p
            if let i = args.firstIndex(of: "-lang"), i + 1 < args.count { language = args[i + 1]; d.set(language, forKey: K.language) }
            if let i = args.firstIndex(of: "-theme"), i + 1 < args.count { theme = args[i + 1] }
        }

        location.onLocation = { [weak self] loc in
            Task { @MainActor in self?.handle(location: loc) }
        }
        location.onAuthorization = { [weak self] status in
            Task { @MainActor in self?.authorizationChanged(status) }
        }
        location.onFailure = { [weak self] in
            Task { @MainActor in
                guard let self, self.autoLocation else { return }
                self.locationCurrent = false
                self.locationStatus = "Konum güncellenemedi. Konumunu kontrol et veya şehrini elle seç."
            }
        }
        if autoLocation, location.authorization == .denied || location.authorization == .restricted {
            authorizationChanged(location.authorization)
        }
        notificationObserver = NotificationCenter.default.addObserver(forName: NotificationService.issueChanged, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.notificationIssue = NotificationService.lastIssue }
        }
    }

    deinit {
        if let notificationObserver { NotificationCenter.default.removeObserver(notificationObserver) }
    }

    // MARK: Derived values

    /// Keep a colour choice even if the native icon request fails: show status and allow retry.
    /// Write the shared value before publishing, so views and timeline requests see the same palette.
    func selectColorTheme(_ selected: AppTheme) {
        guard iconStatus != .changing else { return }
        if selected != colorTheme {
            d.set(selected.rawValue, forKey: K.colorTheme)
            colorTheme = selected
            SharedStore.reloadWidgets()
            syncLiveActivity()
        }
        syncColorIcon()
    }

    /// Reconcile the actual SpringBoard icon with the persisted choice. One system request at a time.
    /// The UI test mode bypasses the system-owned icon confirmation dialog only.
    func syncColorIcon() {
        guard iconStatus != .changing else { return }
        guard !ProcessInfo.processInfo.arguments.contains("-uitest") else { return }
        let app = UIApplication.shared
        let requested = colorTheme.iconName
        guard app.alternateIconName != requested else {
            iconStatus = .idle
            return
        }
        guard app.supportsAlternateIcons else {
            iconStatus = .unavailable
            return
        }
        guard app.applicationState == .active else { return }
        iconStatus = .changing
        app.setAlternateIconName(requested) { [weak self] error in
            Task { @MainActor in
                guard let self else { return }
                if error == nil && UIApplication.shared.alternateIconName == requested {
                    self.iconStatus = .idle
                } else {
                    self.iconStatus = .failed
                }
            }
        }
    }

    var colorScheme: ColorScheme? {
        switch theme {
        case "acik": return .light
        case "koyu": return .dark
        default: return nil
        }
    }

    func times(for day: Date) -> DayTimes? { PrayerEngine.times(for: day, place: place) }
    /// Times for a day of the calendar and imsakiye lists. Those lists count days in the chosen city's time zone
    /// (like everything else), so a city in another country never shows the previous or next day.
    func times(onDay day: Date) -> DayTimes? { PrayerEngine.times(for: day, place: place) }
    func moment(at now: Date) -> PrayerMoment? { PrayerEngine.moment(at: now, place: place) }

    // MARK: Location

    @discardableResult
    func setManualPlace(_ p: Place) -> Bool {
        guard p.isUsable else { return false }
        autoLocation = false
        locationCurrent = false
        apply(place: p)
        return true
    }

    func requestAutomaticLocation() {
        locationCurrent = false
        if location.authorization == .denied || location.authorization == .restricted {
            authorizationChanged(location.authorization)
            return
        }
        locationStatus = "Konum güncelleniyor…"
        location.requestOnce()
    }

    private func authorizationChanged(_ status: CLAuthorizationStatus) {
        guard autoLocation else { return }
        if status == .denied || status == .restricted {
            autoLocation = false
            locationCurrent = false
            locationStatus = "Konum izni yok. Şehrini elle seç veya Ayarlar’dan izin ver."
        }
    }

    private func apply(place p: Place) {
        guard p.isUsable else { return }
        place = p
        SharedStore.place = p
        afterChange()
    }

    private func handle(location loc: CLLocation) {
        guard autoLocation, location.isAuthorized, LocationService.usableFix(loc) else { return }
        let request = UUID()
        locationRequest = request
        geocoder.cancelGeocode()
        geocoder.reverseGeocodeLocation(loc, preferredLocale: Loc.locale) { [weak self] marks, _ in
            let city = marks?.first?.locality ?? marks?.first?.administrativeArea
                ?? String(format: "%.2f, %.2f", loc.coordinate.latitude, loc.coordinate.longitude)
            let tz = marks?.first?.timeZone?.identifier
            Task { @MainActor in
                guard let self, self.autoLocation, self.location.isAuthorized, self.locationRequest == request else { return }
                let candidate = Place(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude, city: city, tz: tz)
                guard candidate.isUsable else {
                    self.locationCurrent = false
                    self.locationStatus = "Şehrin saat dilimi belirlenemedi. Şehri tekrar seç veya yeniden dene."
                    return
                }
                self.locationCurrent = true
                self.locationStatus = nil
                let km = PrayerEngine.distance(from: self.place, toLat: candidate.lat, lon: candidate.lon)
                // Geocode before deciding whether to reuse the city; nearby borders may change timezone.
                if !SharedStore.placeIsSet || km >= 3 || candidate.tz != self.place.tz || candidate.city != self.place.city {
                    self.apply(place: candidate)
                }
            }
        }
    }

    // MARK: Side effects

    private var pendingChange: Task<Void, Never>?

    /// Recomputes everything that depends on the times. Debounced, so tapping a stepper several times
    /// or applying a preset (three settings at once) only reschedules once.
    /// Background work after a change. `delay` is longer at launch so the first screen appears instantly.
    func afterChange(delay: Double = 0.4) {
        pendingChange?.cancel()
        pendingChange = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            self.reschedule()
            self.syncLiveActivity()
            SharedStore.reloadWidgets()
            if CalendarExport.isSyncing {
                let p = self.place
                // Writing 150 calendar events is slow; keep it off the main thread.
                Task.detached(priority: .utility) { _ = try? CalendarExport.sync(place: p, onlyIfEnabled: true) }
            }
        }
    }

    /// Applies one of the organisation presets.
    func apply(_ preset: CalcPreset) {
        calcMethod = preset.method
        asrMethod = .standard
        highLat = preset.highLat
    }

    func reschedule() {
        Task { await NotificationService.reschedule() }
    }

    func syncLiveActivity() {
        // No lock-screen countdown for the example city while the location is unknown.
        Task { @MainActor in
            await LiveActivityService.sync(enabled: liveActivity && SharedStore.placeIsSet, island: dynamicIsland, place: place)
        }
    }

    func refreshAll() {
        // Check an icon mismatch on launch/resume; after a failure let the user retry explicitly.
        if iconStatus == .idle { syncColorIcon() }
        if autoLocation {
            locationCurrent = false
            if location.isAuthorized {
                locationStatus = "Konum güncelleniyor…"
                location.refreshIfAuthorized()
            } else {
                authorizationChanged(location.authorization)
            }
        }
        afterChange(delay: 2)
    }
}
