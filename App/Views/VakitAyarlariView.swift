import SwiftUI

// MARK: - Fine-tuning the times (presets, high latitude, minute corrections, hijri date)

struct VakitAyarlariView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        List {
            Group {
            Section {
                ForEach(CalcPreset.allCases) { p in
                    let active = state.calcMethod == p.method && state.highLat == p.highLat && state.asrMethod == .standard
                    choiceRow(Loc.s(p.nameKey), Loc.s(p.detailKey), selected: active) { state.apply(p) }
                }
            } header: {
                Text(Loc.s("Hazır ayarlar"))
            } footer: {
                Text(Loc.s("Gittiğin caminin bağlı olduğu kuruma göre seç; yöntem ve yüksek enlem ayarı birlikte değişir."))
            }

            Section {
                ForEach(HighLatRule.allCases) { r in
                    choiceRow(Loc.s(r.nameKey), Loc.s(r.detailKey), selected: state.highLat == r) { state.highLat = r }
                }
            } header: {
                Text(Loc.s("Yüksek enlem"))
            } footer: {
                Text(Loc.s("Kuzey Avrupa'da yazın güneş yeterince batmadığı için yatsı ve imsak hesaplanamaz. Bu ayar o günlerde vakitlerin nasıl bulunacağını belirler."))
            }

            Section {
                ForEach(PrayerKind.allCases) { k in
                    Stepper(value: Binding(get: { state.offsets[k] }, set: { state.offsets[k] = $0 }), in: -30...30) {
                        HStack {
                            Text(k.name)
                            Spacer()
                            Text(verbatim: signed(state.offsets[k]) + " " + Loc.s("dk"))
                                .monospacedDigit()
                                .foregroundStyle(state.offsets[k] == 0 ? Theme.muted : Theme.accent)
                        }
                    }
                }
                if !state.offsets.isEmpty {
                    Button(Loc.s("Sıfırla"), role: .destructive) { state.offsets = TimeOffsets() }
                }
            } header: {
                Text(Loc.s("Dakika düzeltmesi"))
            } footer: {
                Text(Loc.s("Vakitleri camindeki takvimle birebir eşitlemek için her vakte dakika ekle ya da çıkar.") + " " + Loc.s("Vakit sırası bozulacaksa düzeltmeler sınırlandırılır."))
            }

            Section {
                Stepper(value: $state.hijriOffset, in: -2...2) {
                    HStack {
                        Text(Loc.s("Hicri tarih"))
                        Spacer()
                        Text(verbatim: signed(state.hijriOffset) + " " + Loc.s("gün")).monospacedDigit()
                            .foregroundStyle(state.hijriOffset == 0 ? Theme.muted : Theme.accent)
                    }
                }
                Text(verbatim: PrayerEngine.hijriString(Date())).foregroundStyle(Theme.muted)
            } header: {
                Text(Loc.s("Hicri takvim"))
            } footer: {
                Text(Loc.s("Ramazan ve bayram, yaşadığın ülkede bir gün önce ya da sonra başlıyorsa buradan düzelt. İmsakiye ve kandil hatırlatmaları da buna göre kayar."))
            }
                    }
            .listRowBackground(Theme.card)
            .foregroundStyle(Theme.text)
        }
        .themedList()
        .navigationTitle(Loc.s("Vakit ayarları"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func signed(_ v: Int) -> String { v > 0 ? "+\(v)" : "\(v)" }
}

/// A tappable list row with a checkmark, shared by the settings lists.
func choiceRow(_ title: String, _ detail: String?, selected: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).foregroundStyle(Theme.text)
                if let detail { Text(verbatim: detail).font(.caption).foregroundStyle(Theme.muted) }
            }
            Spacer()
            if selected { Image(systemName: "checkmark").foregroundStyle(Theme.accent).fontWeight(.bold) }
        }
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selected ? .isSelected : [])
}

// MARK: - Friday prayer

struct CumaView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState

    private var fixed: Binding<Bool> {
        Binding(get: { state.fridayMinutes != nil }, set: { state.fridayMinutes = $0 ? 13 * 60 + 30 : nil })
    }

    private var time: Binding<Date> {
        let cal = state.place.calendar
        return Binding(
            get: { cal.date(byAdding: .minute, value: state.fridayMinutes ?? 0, to: cal.startOfDay(for: Date())) ?? Date() },
            set: { d in
                let c = cal.dateComponents([.hour, .minute], from: d)
                state.fridayMinutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        List {
            Group {
            Section {
                Toggle(Loc.s("Cuma hatırlatması"), isOn: $state.special.friday)
            }
            Section {
                Toggle(Loc.s("Camimde sabit saatte kılınıyor"), isOn: fixed)
                if state.fridayMinutes != nil {
                    DatePicker(Loc.s("Cuma namazı saati"), selection: time, displayedComponents: .hourAndMinute)
                        .environment(\.timeZone, state.place.timeZone)
                }
            } footer: {
                Text(Loc.s("Avrupa'da birçok cami Cuma namazını öğle vaktinin başında değil, sabit bir saatte kılar. Kapalıysa öğle vakti esas alınır."))
            }
            Section {
                Stepper(value: $state.fridayBefore, in: 10...120, step: 5) {
                    HStack {
                        Text(Loc.s("Hatırlatma"))
                        Spacer()
                        Text(Loc.f("%lld dk önce", state.fridayBefore)).foregroundStyle(Theme.muted).monospacedDigit()
                    }
                }
            }
            .disabled(!state.special.friday)
                    }
            .listRowBackground(Theme.card)
            .foregroundStyle(Theme.text)
        }
        .themedList()
        .navigationTitle(Loc.s("Cuma namazı"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Calendar export

struct TakvimeEkleView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @State private var syncing = CalendarExport.isSyncing
    @State private var hasCalendar = CalendarExport.hasSavedCalendar
    @State private var working = false
    @State private var message: String?
    @State private var shareFile: SharedFile?

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        List {
            Group {
            if !SharedStore.placeIsSet {
                Section { NavigationLink(destination: KonumView()) { Label(Loc.s("Şehir Seç"), systemImage: "location.slash") } }
            }
            Section {
                Button {
                    Task { await addToCalendar() }
                } label: {
                    Label(Loc.s(syncing ? "Takvimi şimdi güncelle" : "iPhone Takvimi'ne ekle"), systemImage: "calendar.badge.plus")
                }
                .disabled(!SharedStore.placeIsSet || working)
                if syncing || hasCalendar {
                    Button(role: .destructive) {
                        Task { await removeCalendar() }
                    } label: {
                        Label(Loc.s("Takvimden kaldır"), systemImage: "calendar.badge.minus")
                    }
                    .disabled(working)
                }
            } footer: {
                Text(Loc.s("Önümüzdeki 30 günün beş vakti, ayrı bir “Namaz Vakti” takvimine eklenir ve uygulama her açıldığında güncellenir. iCloud ya da Exchange hesabındaysa Mac'inde ve iş takviminde de görünür."))
            }

            Section {
                Button {
                    do { shareFile = SharedFile(url: try CalendarExport.icsFile(place: state.place)) }
                    catch { message = Loc.s("Takvim dosyası oluşturulamadı. Lütfen tekrar dene.") }
                } label: {
                    Label(Loc.s("Takvim dosyası paylaş (.ics)"), systemImage: "square.and.arrow.up")
                }
                .disabled(!SharedStore.placeIsSet)
            } footer: {
                Text(Loc.s("Outlook, Google Takvim ya da başka bir takvime içe aktarmak için. Dosya 30 günlüktür; ay bitince yeniden paylaşman gerekir."))
            }

            if let message {
                Section { Text(verbatim: message).foregroundStyle(Theme.muted) }
            }
                    }
            .listRowBackground(Theme.card)
            .foregroundStyle(Theme.text)
        }
        .themedList()
        .navigationTitle(Loc.s("Takvime ekle"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareFile) { file in
            ActivityView(items: [file.url]).ignoresSafeArea()
        }
    }

    private func addToCalendar() async {
        guard SharedStore.placeIsSet, !working else { return }
        working = true
        defer { working = false; syncing = CalendarExport.isSyncing; hasCalendar = CalendarExport.hasSavedCalendar }
        guard await CalendarExport.requestAccess() else {
            message = Loc.s("Takvim izni verilmedi. Ayarlar › Namaz Vakti › Takvimler'den tam erişime izin verebilirsin.")
            return
        }
        do {
            let place = state.place
            let n = try await Task.detached(priority: .utility) { try CalendarExport.sync(place: place) }.value
            message = n > 0 ? Loc.f("%lld vakit takvime eklendi.", n) : Loc.s("Takvime eklenemedi. Lütfen tekrar dene.")
        } catch {
            message = Loc.s("Takvime eklenemedi. Lütfen tekrar dene.")
        }
    }
    private func removeCalendar() async {
        guard !working else { return }
        working = true
        defer { working = false; syncing = CalendarExport.isSyncing; hasCalendar = CalendarExport.hasSavedCalendar }
        do {
            try await Task.detached(priority: .utility) { try CalendarExport.remove() }.value
            message = Loc.s("Namaz Vakti takvimi silindi.")
        } catch CalendarExport.ExportError.noAccess {
            message = Loc.s("Takvim silinemedi. Ayarlar’dan takvimlere tam erişim ver ve tekrar dene.")
        } catch {
            message = Loc.s("Takvim silinemedi. Lütfen tekrar dene.")
        }
    }

}
