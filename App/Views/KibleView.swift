import SwiftUI
import MapKit

struct KibleView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        NavigationStack {
            KibleContent(location: state.location)
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}

private struct KibleContent: View {
    @EnvironmentObject private var state: AppState
    @ObservedObject var location: LocationService
    @State private var lastAligned = false

    var body: some View {
        let qibla = PrayerEngine.qibla(state.place)
        let heading = location.heading
        let diff: Double? = heading.map { ((qibla - $0 + 540).truncatingRemainder(dividingBy: 360)) - 180 }
        // The compass reading is only trusted when iOS reports a usable accuracy (negative = invalid).
        let acc = location.headingAccuracy
        let needsCalibration = heading != nil && (acc < 0 || acc > 25)
        let aligned = !needsCalibration && (diff.map { abs($0) <= 3 } ?? false)

        ScreenScroll {
            ScreenTitle(title: Loc.s("Kıble"),
                        subtitle: "\(state.place.city) · " + Loc.s(state.autoLocation ? "Otomatik konum açık" : "Manuel konum"))
            Card(padding: 18) {
                VStack(spacing: 14) {
                    Compass(heading: heading ?? 0, qibla: qibla)
                        .frame(width: 290, height: 290)
                        .frame(maxWidth: .infinity)
                        .accessibilityElement()
                        .accessibilityLabel(Loc.f("Kıble açısı %lld derece", Int(qibla.rounded())))
                    Group {
                        if let diff {
                            Text(aligned ? Loc.s("Kıble yönündesiniz")
                                 : Loc.f(diff > 0 ? "%lld° sağa çevirin" : "%lld° sola çevirin", Int(abs(diff).rounded())))
                        } else {
                            Text(Loc.s("Pusula bekleniyor…"))
                        }
                    }
                    .font(.headline)
                    .padding(.horizontal, 16).frame(minHeight: 40)
                    .background(aligned ? Theme.gold : Theme.soft, in: Capsule())
                    .foregroundStyle(aligned ? Theme.deep : Theme.accent)
                    .accessibilityAddTraits(.updatesFrequently)
                    if needsCalibration {
                        Label(Loc.s("Pusula hassas değil. Telefonu havada 8 çizerek birkaç kez çevir ve metal eşyalardan uzak tut."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(Theme.goldInk)
                            .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            HStack(spacing: 12) {
                info(Loc.s("Kıble açısı"), "\(Int(qibla.rounded()))°")
                info(Loc.s("Kâbe'ye uzaklık"), Fmt.km(PrayerEngine.distanceToKaaba(state.place)))
            }
            NearbyMosques(place: state.place)
        }
        .onAppear { location.startHeading() }
        .onDisappear { location.stopHeading() }
        .sensoryFeedback(.success, trigger: aligned) { _, new in new }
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

private struct Compass: View {
    @Environment(\.colorScheme) private var scheme
    let heading: Double
    let qibla: Double

    var body: some View {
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
            .animation(.easeOut(duration: 0.25), value: heading)

            Image(systemName: "arrowtriangle.down.fill").font(.system(size: 16)).foregroundStyle(Theme.accent).offset(y: -150)
            Group {
                if dark { Circle().fill(Color.black.opacity(0.28)).overlay(Circle().stroke(Theme.gold.opacity(0.5), lineWidth: 1.5)) }
                else { Circle().fill(Theme.heroGradient) }
            }
            .frame(width: 60, height: 60)
                .overlay(Text(verbatim: "\(Int(heading.rounded()))°").font(.system(.headline, design: .rounded)).foregroundStyle(Theme.cream))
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
    let place: Place
    @State private var mosques: [Mosque] = []
    @State private var loading = true

    /// Apple Maps has no "mosque" category, so we search by name in several languages and keep only real matches.
    private static let queries = ["mosque", "Moschee", "cami", "mosquée", "moskee", "masjid"]
    private static let keywords = ["mosque", "moschee", "cami", "camii", "mescid", "mescit", "masjid", "mosquée", "mosquee",
                                   "moskee", "moské", "moske", "meczet", "džamija", "dzamija", "ditib", "igmg", "vikz", "atib",
                                   "islam", "مسجد", "جامع"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(key: "YAKINDAKİ CAMİLER")
            if loading {
                Card { HStack { ProgressView(); Text(Loc.s("Camiler aranıyor…")).foregroundStyle(Theme.muted) } }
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
        .task(id: place) { await search() }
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
        let center = CLLocationCoordinate2D(latitude: place.lat, longitude: place.lon)
        let here = CLLocation(latitude: place.lat, longitude: place.lon)
        let region = MKCoordinateRegion(center: center, latitudinalMeters: 15_000, longitudinalMeters: 15_000)
        var found: [String: Mosque] = [:]
        await withTaskGroup(of: [MKMapItem].self) { group in
            for q in Self.queries {
                group.addTask {
                    let r = MKLocalSearch.Request()
                    r.naturalLanguageQuery = q
                    r.region = region
                    r.resultTypes = .pointOfInterest
                    return (try? await MKLocalSearch(request: r).start().mapItems) ?? []
                }
            }
            for await items in group {
                for item in items {
                    let name = (item.name ?? "").lowercased()
                    guard Self.keywords.contains(where: { name.contains($0) }) else { continue }
                    let c = item.placemark.coordinate
                    let km = here.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude)) / 1000
                    guard km <= 25 else { continue }
                    let key = String(format: "%.4f,%.4f", c.latitude, c.longitude)
                    found[key] = Mosque(id: key, item: item, distance: km)
                }
            }
        }
        mosques = Array(found.values.sorted { $0.distance < $1.distance }.prefix(10))
        loading = false
    }
}
