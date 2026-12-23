import SwiftUI
import MapKit
import CoreLocation

struct AyarlarView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    private var version: String {
        var v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        // "1.1.0" → "1.1": the trailing ".0" adds nothing for users.
        while v.hasSuffix(".0") && v.filter({ $0 == "." }).count > 1 { v.removeLast(2) }
        return v
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        NavigationStack {
            ScreenScroll {
                ScreenTitle(title: Loc.s("Ayarlar"))

                SectionTitle(key: "GÖRÜNÜM")
                // Three separate cards so each setting reads as its own row.
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Loc.s("Tema")).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                        Picker(Loc.s("Tema"), selection: $state.theme) {
                            Text(Loc.s("Açık")).tag("acik")
                            Text(Loc.s("Koyu")).tag("koyu")
                            Text(Loc.s("Sistem")).tag("sistem")
                        }
                        .pickerStyle(.segmented)
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Loc.s("Renk Teması")).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                        HStack(spacing: 0) {
                            ForEach(AppTheme.allCases) { t in themeButton(t) }
                        }
                        Text(Loc.s("Uygulama renkleri, widgetlar ve ana ekran simgesi birlikte değişir."))
                            .font(.caption).foregroundStyle(Theme.muted)
                        switch state.iconStatus {
                        case .idle:
                            EmptyView()
                        case .changing:
                            HStack(spacing: 8) {
                                ProgressView()
                                Text(Loc.s("Ana ekran simgesi güncelleniyor…"))
                            }
                            .font(.caption).foregroundStyle(Theme.muted)
                        case .failed:
                            VStack(alignment: .leading, spacing: 6) {
                                Text(Loc.s("Ana ekran simgesi değiştirilemedi. Renk teması kaydedildi."))
                                    .font(.caption).foregroundStyle(Theme.muted)
                                Button(Loc.s("Simgeyi yeniden dene")) { state.syncColorIcon() }
                                    .font(.footnote.weight(.semibold))
                            }
                        case .unavailable:
                            Text(Loc.s("Bu cihazda ana ekran simgesi değiştirilemiyor. Renk teması kaydedildi."))
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Loc.s("Saat biçimi")).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                        Picker(Loc.s("Saat biçimi"), selection: $state.timeFormat) {
                            ForEach(TimeFormat.allCases) { Text(Loc.s($0.nameKey)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                SectionTitle(key: "DİL")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        languageRow("oto", Loc.s("Otomatik"), Loc.f("Cihazın diline göre seçilir · şu an %@", languageName(Loc.activeLanguage)), first: true)
                        languageRow("tr", "Türkçe", nil)
                        languageRow("en", "English", nil)
                        languageRow("de", "Deutsch", nil)
                    }
                    .padding(.horizontal, 14)
                }

                SectionTitle(key: "KONUM")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ToggleRow(title: Loc.s("Otomatik konum"), subtitle: Loc.s("Vakitler bulunduğun yere göre güncellenir"), isOn: $state.autoLocation)
                        if let status = state.locationStatus {
                            Text(Loc.s(status)).font(.footnote).foregroundStyle(Theme.muted)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
                        }
                        RowDivider()
                        linkRow(Loc.s("Manuel konum"), value: SharedStore.placeIsSet ? state.place.city : nil,
                                subtitle: Loc.s(!SharedStore.placeIsSet ? "Konumun Bilinmiyor" : state.autoLocation ? "Otomatik konum kapalıyken kullanılır" : "Şu an bu konum kullanılıyor")) { KonumView() }
                        RowDivider()
                        linkRow(Loc.s("Hesaplama yöntemi"), value: nil,
                                subtitle: state.calcMethod.name + " · " + Loc.s(state.asrMethod.nameKey)) { HesaplamaView() }
                        RowDivider()
                        linkRow(Loc.s("Vakit ayarları"), value: nil,
                                subtitle: Loc.s("Hazır ayarlar, yüksek enlem, dakika ve hicri tarih düzeltmesi")) { VakitAyarlariView() }
                    }
                    .padding(.horizontal, 14)
                }

                SectionTitle(key: "BİLDİRİMLER")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ToggleRow(title: Loc.s("Vakit bildirimleri"), isOn: $state.notif.master)
                        if let issue = state.notificationIssue {
                            Text(Loc.s(issue)).font(.footnote).foregroundStyle(Theme.muted)
                        }
                        RowDivider()
                        linkRow(Loc.s("Vakit bazlı bildirimler"),
                                value: "\(PrayerKind.allCases.filter { state.notif.setting($0).on }.count)/6",
                                subtitle: Loc.s("Her vakit için hatırlatma, ses ve “vakit çıkmadan” uyarısı")) { BildirimlerView() }
                        RowDivider()
                        linkRow(Loc.s("Özel hatırlatmalar"), value: nil, subtitle: Loc.s("Cuma, sahur, iftar, kandiller")) { BildirimlerView() }
                        RowDivider()
                        linkRow(Loc.s("Cuma namazı"), value: state.fridayMinutes.map { m in
                                    Fmt.time(state.place.calendar.date(byAdding: .minute, value: m, to: state.place.calendar.startOfDay(for: Date())) ?? Date())
                                } ?? Loc.s("Öğle"),
                                subtitle: Loc.s("Camindeki Cuma saati ve hatırlatma")) { CumaView() }
                    }
                    .padding(.horizontal, 14)
                    .opacity(state.notif.master ? 1 : 0.5)
                }

                SectionTitle(key: "TAKVİM")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        linkRow(Loc.s("Vakitleri takvime ekle"), value: nil,
                                subtitle: Loc.s("iPhone Takvimi, Outlook, Google Takvim")) { TakvimeEkleView() }
                    }
                    .padding(.horizontal, 14)
                }

                SectionTitle(key: "CANLI ETKİNLİK")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        ToggleRow(title: Loc.s("Kilit ekranında geri sayım"), subtitle: Loc.s("Sıradaki vakte kalan süre"), isOn: $state.liveActivity)
                        RowDivider()
                        ToggleRow(title: Loc.s("Dynamic Island'da göster"), isOn: $state.dynamicIsland)
                    }
                    .padding(.horizontal, 14)
                }

                SectionTitle(key: "HAKKINDA")
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        HStack {
                            Text(Loc.s("Sürüm")).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                            Spacer()
                            Text(verbatim: version).foregroundStyle(Theme.muted)
                        }
                        .frame(minHeight: 48)
                        RowDivider()
                        linkRow(Loc.s("Gizlilik politikası"), value: nil, subtitle: nil) { LegalView(kind: .privacy) }
                        RowDivider()
                        Link(destination: URL(string: "mailto:\(LegalInfo.email)")!) {
                            HStack {
                                Text(Loc.s("Bize ulaşın")).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                                Spacer()
                                Image(systemName: "envelope").foregroundStyle(Theme.muted)
                            }
                            .frame(minHeight: 48)
                        }
                    }
                    .padding(.horizontal, 14)
                }

                SectionTitle(key: "DESTEK")
                SupportCard()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func languageName(_ code: String) -> String {
        switch code {
        case "tr": return "Türkçe"
        case "de": return "Deutsch"
        default: return "English"
        }
    }

    private func languageRow(_ id: String, _ title: String, _ subtitle: String?, first: Bool = false) -> some View {
        VStack(spacing: 0) {
            if !first { RowDivider() }
            Button { state.language = id } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: title).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                        if let subtitle { Text(verbatim: subtitle).font(.caption).foregroundStyle(Theme.muted) }
                    }
                    Spacer()
                    if state.language == id { Image(systemName: "checkmark").font(.body.bold()).foregroundStyle(Theme.accent) }
                }
                .frame(minHeight: 54).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(state.language == id ? .isSelected : [])
        }
    }

    private func themeButton(_ t: AppTheme) -> some View {
        let p = t.palette
        let selected = state.colorTheme == t
        return Button { state.selectColorTheme(t) } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: p.iconLightA), Color(hex: p.iconLightB)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 50, height: 50)
                    .overlay(MosqueMark(bodyColor: Color(hex: p.iconMosque), goldColor: Color(hex: p.iconGold)).padding(4))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(selected ? Theme.accent : Color.clear, lineWidth: 2.5).padding(-4))
                Text(Loc.s(t.nameKey)).font(.caption2.weight(selected ? .bold : .medium))
                    .foregroundStyle(selected ? Theme.accent : Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 78)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(state.iconStatus == .changing)
        .accessibilityIdentifier("colorTheme.\(t.rawValue)")
        .accessibilityLabel(Loc.s(t.nameKey))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func linkRow<D: View>(_ title: String, value: String?, subtitle: String?, @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.body.weight(.semibold)).foregroundStyle(Theme.text)
                    if let subtitle { Text(verbatim: subtitle).font(.caption).foregroundStyle(Theme.muted) }
                }
                Spacer()
                if let value { Text(verbatim: value).font(.subheadline).foregroundStyle(Theme.muted) }
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Theme.muted)
            }
            .frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Calculation method

struct HesaplamaView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        List {
            Group {
            Section {
                ForEach(CalcMethod.allCases) { m in
                    Button { state.calcMethod = m } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: m.name).foregroundStyle(Theme.text)
                                Text(verbatim: Loc.s(m.regionKey)).font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            if state.calcMethod == m { Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.bold) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(state.calcMethod == m ? .isSelected : [])
                }
            } header: {
                Text(Loc.s("Hesaplama yöntemi"))
            } footer: {
                Text(Loc.s("Bulunduğun ülkede ya da gittiğin camide kullanılan yöntemi seç. Yöntemler arasında imsak ve yatsı vakitleri birkaç dakikadan yarım saate kadar farklı olabilir."))
            }
            Section {
                ForEach(AsrMethod.allCases) { a in
                    Button { state.asrMethod = a } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Loc.s(a.nameKey)).foregroundStyle(Theme.text)
                                Text(Loc.s(a.detailKey)).font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            if state.asrMethod == a { Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.bold) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(state.asrMethod == a ? .isSelected : [])
                }
            } header: {
                Text(Loc.s("İkindi vakti"))
            }
                    }
            .listRowBackground(Theme.card)
            .foregroundStyle(Theme.text)
        }
        .themedList()
        .navigationTitle(Loc.s("Hesaplama yöntemi"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Manual location

struct KonumView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var resultQuery = ""
    @State private var searchFailed = false
    @State private var searchRetry = 0
    private struct CitySearchID: Equatable { let query: String; let retry: Int }
    @State private var resolving = false
    @State private var selectionTask: Task<Void, Never>?
    @State private var selectionError = false
    @State private var naming = false
    @State private var label = ""

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        List {
            Group {
            Section {
                Button {
                    state.autoLocation = true
                } label: {
                    Label(Loc.s("Bulunduğum konumu kullan"), systemImage: "location.fill")
                }
                if let status = state.locationStatus {
                    Text(Loc.s(status)).font(.footnote).foregroundStyle(Theme.muted)
                }
                if state.locationCurrent && state.autoLocation {
                    Text(Loc.f("Konum: %@", state.place.city)).font(.footnote)
                    Button(Loc.s("Tamam")) { dismiss() }
                }
                Button(Loc.s("Ayarları Aç")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
            }
            Section {
                ForEach(state.savedPlaces) { sp in
                    Button {
                        beginSelection(sp.place)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(verbatim: sp.label).foregroundStyle(Theme.text)
                                Text(verbatim: sp.place.city).font(.caption).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            if sp.place == state.place && !state.autoLocation {
                                Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.bold)
                            }
                        }
                    }
                }
                .onDelete { state.savedPlaces.remove(atOffsets: $0) }
                if SharedStore.placeIsSet && !state.savedPlaces.contains(where: { $0.place == state.place }) {
                    Button {
                        label = ""
                        naming = true
                    } label: {
                        Label(Loc.f("“%@” konumunu kaydet", state.place.city), systemImage: "bookmark")
                    }
                }
            } header: {
                Text(Loc.s("Kayıtlı konumlar"))
            } footer: {
                Text(Loc.s("Ev, iş ya da memleket gibi yerleri kaydet, tek dokunuşla geç."))
            }
            Section(Loc.s("Şehir ara")) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                    TextField(Loc.s("Şehir veya ülke yaz"), text: $query)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted) }
                            .buttonStyle(.plain)
                    }
                }
                if query.count >= 2 {
                    if resultQuery != query || resolving {
                        ProgressView()
                    } else if searchFailed {
                        Text(Loc.s("Arama yapılamadı. İnternet bağlantını kontrol edip tekrar dene.")).font(.footnote)
                        Button(Loc.s("Tekrar dene")) { searchRetry += 1 }
                    } else if results.isEmpty {
                        Text(Loc.s("Sonuç bulunamadı")).font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
                ForEach(resultQuery == query ? results : [], id: \.self) { item in
                    Button {
                        let c = item.placemark.coordinate
                        let p = Place(lat: c.latitude, lon: c.longitude, city: item.name ?? item.placemark.locality ?? "", tz: item.timeZone?.identifier)
                        beginSelection(p)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(verbatim: item.name ?? "").foregroundStyle(Theme.text)
                            Text(verbatim: [item.placemark.administrativeArea, item.placemark.country].compactMap { $0 }.joined(separator: ", "))
                                .font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
                    }
            .listRowBackground(Theme.card)
            .foregroundStyle(Theme.text)
        }
        .themedList()
        .disabled(resolving)
        .task(id: CitySearchID(query: query, retry: searchRetry)) {
            let searched = query
            results = []
            resultQuery = ""
            searchFailed = false
            guard searched.count >= 2 else { return }
            do {
                try await Task.sleep(nanoseconds: 300_000_000)
                let request = MKLocalSearch.Request()
                request.naturalLanguageQuery = searched
                request.resultTypes = [.address, .pointOfInterest]
                let items = try await MKLocalSearch(request: request).start().mapItems
                guard !Task.isCancelled, query == searched else { return }
                results = items
                resultQuery = searched
            } catch {
                guard !Task.isCancelled, query == searched else { return }
                let e = error as NSError
                searchFailed = !(e.domain == MKErrorDomain && e.code == MKError.Code.placemarkNotFound.rawValue)
                resultQuery = searched
            }
        }
        .alert(Loc.s("Şehrin saat dilimi belirlenemedi. Şehri tekrar seç veya yeniden dene."), isPresented: $selectionError) {
            Button(Loc.s("Tamam"), role: .cancel) {}
        }
        .navigationTitle(Loc.s("Manuel konum"))
        .onDisappear { selectionTask?.cancel() }
        .alert(Loc.s("Konuma bir ad ver"), isPresented: $naming) {
            TextField(Loc.s("Ev, İş, Memleket…"), text: $label)
            Button(Loc.s("Kaydet")) {
                let name = label.trimmingCharacters(in: .whitespaces)
                state.savedPlaces.append(SavedPlace(label: name.isEmpty ? state.place.city : name, place: state.place))
            }
            Button(Loc.s("Vazgeç"), role: .cancel) {}
        }
    }

    private func beginSelection(_ place: Place) {
        selectionTask?.cancel()
        selectionTask = Task { await select(place) }
    }

    private func select(_ place: Place) async {
        guard !resolving else { return }
        resolving = true
        defer { resolving = false }
        var p = place
        if !p.hasValidTimeZone {
            let loc = CLLocation(latitude: p.lat, longitude: p.lon)
            let marks = try? await CLGeocoder().reverseGeocodeLocation(loc, preferredLocale: Loc.locale)
            p.tz = marks?.first?.timeZone?.identifier
        }
        guard !Task.isCancelled else { return }
        guard state.setManualPlace(p) else { selectionError = true; return }
        dismiss()
    }
}

// MARK: - Legal texts

enum LegalInfo {
    static let email = "katechie@gmx.com"
}

struct LegalView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    enum Kind { case privacy }
    let kind: Kind

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        ScreenScroll {
            switch kind {
            case .privacy:
                ScreenTitle(title: Loc.s("Gizlilik politikası"))
                Text(Loc.s("Namaz Vakti geliştiricinin sunucularına kişisel veri göndermez. Namaz vakitleri ve kıble cihazında hesaplanır; son konumun çevrimdışı kullanım için cihazında saklanır. Şehir adı, saat dilimi ve yakın camiler için Apple konum ve harita hizmetlerine konum veya arama bilgisi gönderilebilir; bu işlemler Apple'ın gizlilik koşullarına tabidir. Namaz takibi kayıtların ve ayarların cihazında kalır. Reklam, analiz veya takip aracı yoktur. Takvim erişimi yalnızca vakitleri takvime eklemek istediğinde kullanılır; seçtiğin takvim hesabı bu etkinlikleri eşitleyebilir. Bağışlar Apple üzerinden ödenir; ödeme bilgilerini görmeyiz."))
            }
        }
        .foregroundStyle(Theme.text)
        .navigationBarTitleDisplayMode(.inline)
    }
}
