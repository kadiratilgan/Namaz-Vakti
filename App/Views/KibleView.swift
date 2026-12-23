import SwiftUI
import MapKit

struct KibleView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        NavigationStack {
            KibleContent(location: state.location)
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct KibleContent: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @ObservedObject var location: LocationService
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    @State private var correctedPlace: Place?
    @State private var declination: Double?

    // GPS, whenever available, is the origin of the qibla even if prayer times use another city.
    // The chosen city is the offline/no-permission fallback. Never write these GPS fixes to settings.
    private var target: Place? {
        if let fix = location.currentCompassFix {
            return Place(lat: fix.coordinate.latitude, lon: fix.coordinate.longitude,
                         city: Loc.s("Cihaz konumu"), tz: state.place.timeZone.identifier)
        }
        return SharedStore.placeIsSet ? state.place : nil
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        let origin = target
        let qibla = origin.map(PrayerEngine.qibla)
        let distance = origin.map(PrayerEngine.distanceToKaaba)
        let fix = location.currentCompassFix
        // At the Kaaba, a coarse position may put it on either side of the phone. Do not confirm in that case.
        let verified = fix.map { f in
            let km = distance ?? 0
            let baseline = min(km, max(0, Double.pi * 6371 - km))
            return f.horizontalAccuracy <= 3000 && baseline > 0
                && f.horizontalAccuracy / 1000 <= baseline * sin(Double.pi / 180)
        } ?? false
        let guidance = QiblaGuidance(
            reading: location.compassReading,
            qibla: qibla ?? .nan,
            declination: correctedPlace == origin ? declination : nil,
            supported: location.headingSupported,
            locationVerified: verified,
            readingFresh: location.headingFresh)
        let tooClose = fix.map { (distance ?? .infinity) * 1000 <= max(2, $0.horizontalAccuracy) } ?? false
        let angle = tooClose ? nil : guidance.displayDifference
        let aligned = origin != nil && !tooClose && guidance.isFacing

        ScreenScroll {
            ScreenTitle(title: Loc.s("Kıble"),
                        subtitle: origin?.city ?? Loc.s("Konumun Bilinmiyor"))
            if origin == nil {
                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(Loc.s("Kıble için bulunduğun şehri seç.")).foregroundStyle(Theme.muted)
                        NavigationLink(destination: KonumView()) { Text(Loc.s("Şehir Seç")).font(.headline) }
                    }
                }
            } else {
                Card(padding: 18) {
                    VStack(spacing: 14) {
                        Compass(heading: guidance.displayHeading ?? 0, qibla: qibla ?? 0)
                            .frame(width: 290, height: 290)
                            .frame(maxWidth: .infinity)
                            .accessibilityElement()
                            .accessibilityLabel(Loc.f("Kıble açısı %lld derece", Int((qibla ?? 0).rounded())))
                        if angle != nil {
                            Text(Loc.s("Ok Kâbe’yi gösterir. Telefonu yatay tut ve oku ekranın üstüne getir."))
                                .font(.footnote).foregroundStyle(Theme.muted)
                                .multilineTextAlignment(.center)
                        }
                        Group {
                            if tooClose {
                                Text(Loc.s("Kâbe’ye çok yakınsın; yönü yerinde kontrol et."))
                            } else if let diff = angle {
                                Text(abs(diff) <= 3
                                     ? Loc.s("Kıble yönündesiniz")
                                     : Loc.f(diff > 0 ? "%lld° sağa çevirin" : "%lld° sola çevirin", Int(abs(diff).rounded())))
                            } else {
                                switch guidance.quality {
                                case .unavailable: Text(Loc.s("Bu cihazda pusula yok"))
                                case .calibration: Text(Loc.s("Pusulayı kalibre edin"))
                                case .correctionUnavailable: Text(Loc.s("Kıble yönü hesaplanamıyor"))
                                default: Text(Loc.s("Pusula bekleniyor…"))
                                }
                            }
                        }
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 40)
                        .background(aligned ? Theme.gold : Theme.soft, in: Capsule())
                        .foregroundStyle(aligned ? Theme.deep : Theme.accent)
                        .accessibilityAddTraits(.updatesFrequently)

                        if fix == nil {
                            compassNotice(Loc.s("Kıble seçili şehre göre hesaplanıyor. Bulunduğun şehrin doğru olduğundan emin ol."))
                        } else if !verified {
                            compassNotice(Loc.s("Konum hassasiyeti düşük. Gösterilen kıble yönü yaklaşıktır."))
                        }
                        // One short notice at most: none up to 15° sensor error (normal indoors),
                        // a single "approximate" line up to 25°, the calibration hint above that.
                        if guidance.quality == .calibration || (guidance.accuracy ?? 0) > 25 {
                            compassNotice(Loc.s("Pusula hassas değil. Telefonu havada 8 çizerek birkaç kez çevir ve metal eşyalardan uzak tut."))
                        } else if let accuracy = guidance.accuracy, accuracy > 15 {
                            compassNotice(Loc.f("Yaklaşık yön · pusula hata payı %lld°", Int(ceil(accuracy))))
                        } else if guidance.quality == .correctionUnavailable {
                            compassNotice(Loc.s("Manyetik sapma hesaplanamadı. Doğru pusula yönü için konum izni verin. Kıble açısı aşağıda gösterilir."))
                        }
                        if location.headingSupported && guidance.displayHeading == nil {
                            Button { location.retryHeading() } label: {
                                Label(Loc.s("Pusulayı yeniden başlat"), systemImage: "arrow.clockwise")
                            }
                            .font(.footnote.weight(.semibold))
                        }
                    }
                }
                if let qibla, qibla.isFinite, let distance, distance.isFinite {
                    HStack(spacing: 12) {
                        info(Loc.s("Kıble açısı"), "\(Int(CompassReading.normalize(qibla).rounded()) % 360)°")
                        info(Loc.s("Kâbe'ye uzaklık"), Fmt.km(distance))
                    }
                }
                // Do not launch MapKit searches for every live GPS change.
                if SharedStore.placeIsSet { NearbyMosques(place: state.place) }
            }
        }
        .onAppear {
            visible = true
            updateDeclination(origin)
            if scenePhase == .active { location.startHeading() }
        }
        .onChange(of: origin) { _, value in updateDeclination(value) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && visible { location.startHeading() }
            else { location.stopHeading() }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 1_000_000_000) } catch { return }
                location.refreshCompassState()
            }
        }
        .onDisappear { visible = false; location.stopHeading() }
        .sensoryFeedback(.success, trigger: aligned) { _, new in new }
    }

    private func updateDeclination(_ origin: Place?) {
        correctedPlace = origin
        declination = origin.flatMap { MagneticDeclination.degrees(latitude: $0.lat, longitude: $0.lon) }
    }

    private func compassNotice(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote).foregroundStyle(Theme.goldInk)
            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
    }

    private func info(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(Theme.muted)
            Text(value).font(.system(.title2, design: .rounded).bold()).foregroundStyle(Theme.text)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// The 1.4 compass: the dial turns with the phone, the gold needle and Kaaba mark show the qibla.
private struct Compass: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @Environment(\.colorScheme) private var scheme
    let heading: Double
    let qibla: Double

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        let dark = scheme == .dark
        ZStack {
            ZStack {
                if dark {
                    Circle().fill(Theme.heroGradient).overlay(Circle().stroke(Theme.gold.opacity(0.35), lineWidth: 2))
                } else {
                    Circle().fill(Theme.background).overlay(Circle().stroke(Theme.line, lineWidth: 2))
                }
                ForEach(0..<72, id: \.self) { i in
                    Rectangle().fill(i % 18 == 0 ? (dark ? Theme.gold : Theme.accent) : (dark ? Theme.cream.opacity(0.4) : Theme.muted.opacity(0.5)))
                        .frame(width: i % 18 == 0 ? 3 : 1.5, height: i % 18 == 0 ? 14 : 7)
                        .offset(y: -128)
                        .rotationEffect(.degrees(Double(i) * 5))
                }
                ForEach(Array(["K", "D", "G", "B"].enumerated()), id: \.offset) { index, letter in
                    Text(Loc.s(letter)).font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(index == 0 ? (dark ? Theme.gold : Theme.accent) : (dark ? Theme.cream : Theme.text))
                        .rotationEffect(.degrees(-Double(index) * 90 + heading))
                        .offset(y: -100)
                        .rotationEffect(.degrees(Double(index) * 90))
                }
                // Qibla direction
                ZStack {
                    Capsule().fill(Theme.gold).frame(width: 4, height: 90).offset(y: -45)
                    Image(systemName: "arrowtriangle.up.fill").font(.system(size: 22)).foregroundStyle(Theme.gold).offset(y: -96)
                    RoundedRectangle(cornerRadius: 3).fill(Color(hex: 0x0B0507))
                        .overlay(Rectangle().fill(Theme.gold).frame(height: 3).offset(y: -5))
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(Theme.gold, lineWidth: 1))
                        .frame(width: 22, height: 22).offset(y: -128)
                }
                .rotationEffect(.degrees(qibla))
            }
            .rotationEffect(.degrees(-heading))

            Image(systemName: "arrowtriangle.down.fill").font(.system(size: 16)).foregroundStyle(Theme.accent).offset(y: -150)
            Group {
                if dark { Circle().fill(Color.black.opacity(0.28)).overlay(Circle().stroke(Theme.gold.opacity(0.5), lineWidth: 1.5)) }
                else { Circle().fill(Theme.heroGradient) }
            }
            .frame(width: 60, height: 60)
                .overlay(Text(verbatim: "\(Int(heading.rounded()) % 360)°").font(.system(.headline, design: .rounded)).foregroundStyle(Theme.cream))
        }
    }
}

// MARK: - Nearby mosques

private struct Mosque: Identifiable {
    let id: String
    let item: MKMapItem
    let distance: Double   // km

    var name: String { item.name ?? "" }
    var address: String {
        let p = item.placemark
        return [[p.thoroughfare, p.subThoroughfare].compactMap { $0 }.joined(separator: " "), p.locality ?? ""]
            .filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

private struct NearbyMosques: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let place: Place
    @State private var mosques: [Mosque] = []
    @State private var loading = true
    @State private var loadedPlace: Place?
    @State private var failed = false
    @State private var retry = 0
    private struct SearchID: Equatable { let place: Place; let retry: Int }

    /// Apple Maps has no "mosque" category, so we search by name in several languages and keep only real matches.
    /// One query per language where mosques are commonly named differently (Apple Maps matches words, not a category).
    private static let queries = ["mosque", "Moschee", "cami", "mosquée", "moskee", "masjid",
                                  "mezquita", "moschea", "mesquita", "xhamia", "мечеть", "τζαμί", "মসজিদ", "清真寺"]
    /// Compared without case or accents (mosquée = mosquee, τζαμί = τζαμι, džamija = dzamija).
    private static let keywords: [String] = ["mosque", "moschee", "cami", "camii", "mescid", "mescit", "kulliye", "masjid", "masjed",
                                   "mosquee", "moskee", "moske", "meczet", "dzamija", "џамија", "dzamia", "xhami",
                                   "mezquita", "moschea", "mesquita", "мечеть", "τζαμι", "মসজিদ", "清真寺",
                                   "ditib", "igmg", "vikz", "atib", "islam", "مسجد", "جامع"].map { NearbyMosques.fold($0) }
    /// A place returned by this many different-language searches is a mosque even if its name has none of the words
    /// above (e.g. "Eyüp Sultan", "Fatih"): Apple Maps itself treats it as one.
    private static let confirmingHits = 3

    private static func fold(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(key: "YAKINDAKİ CAMİLER")
            if loading || loadedPlace != place {
                Card { HStack { ProgressView(); Text(Loc.s("Camiler aranıyor…")).foregroundStyle(Theme.muted) } }
            } else if failed {
                Card {
                    Text(Loc.s("Camiler aranamadı. İnternet bağlantını kontrol et.")).foregroundStyle(Theme.muted)
                    Button(Loc.s("Tekrar dene")) { retry += 1 }
                }
            } else if mosques.isEmpty {
                Card { Text(Loc.s("Yakında cami bulunamadı.")).foregroundStyle(Theme.muted) }
            } else {
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(mosques.enumerated()), id: \.element.id) { i, m in
                            if i > 0 { RowDivider() }
                            Button { open(m) } label: { row(m) }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }
        }
        .task(id: SearchID(place: place, retry: retry)) { await search() }
    }

    private func row(_ m: Mosque) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "building.columns.fill").foregroundStyle(Theme.accent).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: m.name).font(.body.weight(.semibold)).foregroundStyle(Theme.text).lineLimit(1)
                if !m.address.isEmpty {
                    Text(verbatim: m.address).font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(verbatim: Fmt.km(m.distance)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.goldInk).monospacedDigit()
            Image(systemName: "arrow.triangle.turn.up.right.circle.fill").font(.title3).foregroundStyle(Theme.accent)
        }
        .frame(minHeight: 58)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(Loc.s("Apple Haritalar'da yol tarifi açar"))
    }

    private func open(_ m: Mosque) {
        m.item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
    }

    private func search() async {
        loading = true
        failed = false
        mosques = []
        let requestedPlace = place
        let center = CLLocationCoordinate2D(latitude: place.lat, longitude: place.lon)
        let here = CLLocation(latitude: place.lat, longitude: place.lon)
        let region = MKCoordinateRegion(center: center, latitudinalMeters: 15_000, longitudinalMeters: 15_000)
        var found: [String: Mosque] = [:]
        var hits: [String: Int] = [:]
        var named: Set<String> = []
        var successes = 0
        await withTaskGroup(of: [MKMapItem]?.self) { group in
            for q in Self.queries {
                group.addTask {
                    let r = MKLocalSearch.Request()
                    r.naturalLanguageQuery = q
                    r.region = region
                    r.resultTypes = .pointOfInterest
                    do { return try await MKLocalSearch(request: r).start().mapItems }
                    catch {
                        if (error as NSError).domain == MKErrorDomain && (error as NSError).code == MKError.Code.placemarkNotFound.rawValue { return [] }
                        return nil
                    }
                }
            }
            for await result in group {
                guard let items = result else { continue }
                successes += 1
                var seen: Set<String> = []
                for item in items {
                    let c = item.placemark.coordinate
                    let km = here.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude)) / 1000
                    guard km <= 25 else { continue }
                    let key = String(format: "%.4f,%.4f", c.latitude, c.longitude)
                    guard seen.insert(key).inserted else { continue }
                    hits[key, default: 0] += 1
                    let name = Self.fold(item.name ?? "")
                    if Self.keywords.contains(where: { name.contains($0) }) { named.insert(key) }
                    if found[key] == nil { found[key] = Mosque(id: key, item: item, distance: km) }
                }
            }
        }
        guard !Task.isCancelled else { return }
        loadedPlace = requestedPlace
        failed = successes == 0
        let accepted = found.filter { named.contains($0.key) || (hits[$0.key] ?? 0) >= Self.confirmingHits }
        mosques = Array(accepted.values.sorted { $0.distance < $1.distance }.prefix(10))
        loading = false
    }
}
