import SwiftUI

struct BildirimlerView: View {
    @EnvironmentObject private var state: AppState
    @State private var open: PrayerKind? = .asr
    @State private var tested = false
    @State private var blocked = false
    @State private var testing = false
    @State private var testFailed = false

    var body: some View {
        ScreenScroll {
            ScreenTitle(title: Loc.s("Bildirimler"),
                        subtitle: Loc.f("%lld vakit açık · %@ saatine göre", PrayerKind.allCases.filter { state.notif.setting($0).on }.count, state.place.city))

            if let issue = state.notificationIssue {
                Card {
                    Text(Loc.s(issue)).font(.footnote).foregroundStyle(Theme.muted)
                    Button(Loc.s("Tekrar dene")) { state.reschedule() }
                }
            }
            SectionTitle(key: "VAKİTLER")
            ForEach(PrayerKind.allCases) { kind in prayerCard(kind) }

            SectionTitle(key: "ÖZEL HATIRLATMALAR")
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ToggleRow(title: Loc.s("Cuma namazı"), subtitle: fridaySubtitle, isOn: $state.special.friday)
                    RowDivider()
                    ToggleRow(title: Loc.s("Sahur (Ramazan)"), subtitle: Loc.s("İmsaktan 45 dk önce uyandırır"), isOn: $state.special.suhoor)
                    RowDivider()
                    ToggleRow(title: Loc.s("İftar (Ramazan)"), subtitle: Loc.s("Akşam vaktinde iftar bildirimi"), isOn: $state.special.iftar)
                    RowDivider()
                    ToggleRow(title: Loc.s("Kandiller ve dini günler"), subtitle: Loc.s("Bir gün önce akşam vaktinde"), isOn: $state.special.holyNights)
                    RowDivider()
                    ToggleRow(title: Loc.s("Kerahat vakitleri"), subtitle: Loc.s("Namaz kılınması mekruh vakitlerde uyarı"), isOn: $state.special.makruh)
                }
                .padding(.horizontal, 14)
            }

            SectionTitle(key: "GENEL")
            Card(padding: 0) {
                VStack(spacing: 0) {
                    ToggleRow(title: Loc.s("Sessiz saatler"), subtitle: Loc.s("23:00 – 04:30 arası hatırlatmalar sessiz gelir; vakit girdi bildirimleri her zaman sesli"), isOn: $state.notif.quietHours)
                }
                .padding(.horizontal, 14)
            }
            Button {
                Task {
                    guard !testing else { return }
                    testing = true
                    defer { testing = false }
                    tested = false
                    testFailed = false
                    guard await NotificationService.isAllowed() else { blocked = true; return }
                    blocked = false
                    do {
                        try await NotificationService.sendNow(title: Loc.s("Namaz Vakti"), body: Loc.s("Test bildirimi"))
                        tested = true
                    } catch { testFailed = true }
                }
            } label: {
                Text(Loc.s(tested ? "Test bildirimi planlandı ✓" : "Test bildirimi gönder"))
                    .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.accent, lineWidth: 1))
                    .foregroundStyle(Theme.accent)
            }
            .buttonStyle(.plain)
            .disabled(testing)
            if testFailed {
                Text(Loc.s("Test bildirimi planlanamadı. Lütfen tekrar dene.")).font(.footnote).foregroundStyle(Theme.muted)
            }
            if blocked {
                VStack(alignment: .leading, spacing: 6) {
                    Text(Loc.s("Bildirimler kapalı. Namaz Vakti'nin bildirim göndermesine iPhone Ayarlar'ından izin ver."))
                        .font(.footnote).foregroundStyle(Theme.text)
                    Button(Loc.s("Ayarları Aç")) {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    .font(.footnote.weight(.semibold)).foregroundStyle(Theme.accent)
                }
            }
            Text(Loc.s("Titreşim için iPhone'u sessize al; bildirimler o zaman titreşimle gelir."))
                .font(.caption).foregroundStyle(Theme.muted)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The real reminder setting, e.g. "30 min before Friday prayer (13:15)".
    private var fridaySubtitle: String {
        guard let m = state.fridayMinutes else { return Loc.f("Cuma günü öğleden %lld dk önce", state.fridayBefore) }
        let cal = state.place.calendar
        let time = cal.date(byAdding: .minute, value: m, to: cal.startOfDay(for: Date())) ?? Date()
        return Loc.f("Cuma namazından %lld dk önce (%@)", state.fridayBefore, Fmt.time(time))
    }

    private func binding(_ kind: PrayerKind) -> Binding<PrayerNotifSetting> {
        Binding(
            get: { state.notif.setting(kind) },
            set: { var n = state.notif; n.perPrayer[kind.rawValue] = $0; state.notif = n }
        )
    }

    private func atStartBinding(_ b: Binding<PrayerNotifSetting>) -> Binding<Bool> {
        Binding(get: { b.wrappedValue.notifyAtStart }, set: { b.wrappedValue.atStart = $0 })
    }

    /// The older "titresim" value is shown (and saved) as "sessiz".
    private func soundBinding(_ b: Binding<PrayerNotifSetting>) -> Binding<String> {
        Binding(get: { b.wrappedValue.isSilent ? "sessiz" : "bildirim" }, set: { b.wrappedValue.sound = $0 })
    }

    private func summary(_ s: PrayerNotifSetting, kind: PrayerKind) -> String {
        guard s.on else { return Loc.s("Kapalı") }
        var parts = [Loc.s(soundKey(s.isSilent ? "sessiz" : s.sound))]
        if s.notifyAtStart { parts.append(Loc.s("vakit girince")) }
        if s.before > 0 { parts.append(Loc.f("%@ önce", Loc.f("%lld dk", s.before))) }
        if kind.isFard && s.beforeEnd > 0 { parts.append(Loc.f("çıkmadan %@", Loc.f("%lld dk", s.beforeEnd))) }
        return parts.joined(separator: " · ")
    }

    private func soundKey(_ s: String) -> String {
        switch s {
        case "ezan": return "Ezan"
        case "kisa": return "Kısa ezan"
        case "sessiz", "titresim": return "Sessiz"
        default: return "Bildirim"
        }
    }

    private func prayerCard(_ kind: PrayerKind) -> some View {
        let b = binding(kind)
        let isOpen = open == kind
        let time = state.times(for: Date())?.time(kind)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Button { withAnimation(.easeInOut(duration: 0.2)) { open = isOpen ? nil : kind } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "\(kind.name) · \(time.map(Fmt.time) ?? "")").font(.body.bold()).foregroundStyle(Theme.text)
                            Text(verbatim: summary(b.wrappedValue, kind: kind)).font(.caption).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.down").rotationEffect(.degrees(isOpen ? 180 : 0)).foregroundStyle(Theme.muted)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isButton)
                .accessibilityValue(Loc.s(isOpen ? "açık" : "kapalı"))
                Toggle("", isOn: b.on).labelsHidden().tint(Theme.accent)
                    .accessibilityLabel(Loc.f("%@ bildirimi", kind.name))
            }
            .frame(minHeight: 60)

            if isOpen {
                VStack(alignment: .leading, spacing: 14) {
                    RowDivider()
                    Toggle(isOn: atStartBinding(b)) {
                        Text(Loc.s("Vakit girince bildir")).font(.subheadline.weight(.semibold))
                    }
                    .tint(Theme.accent)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(Loc.s("Vakitten önce hatırlat")).font(.subheadline.weight(.semibold))
                        ChipPicker(options: [0, 5, 10, 15, 30].map { ($0, $0 == 0 ? Loc.s("Kapalı") : Loc.f("%lld dk", $0)) }, selection: b.before)
                    }
                    if kind.isFard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(Loc.s("Vakit çıkmadan uyar")).font(.subheadline.weight(.semibold))
                            + Text(verbatim: " ") + Text(Loc.s("· vakit bitmeden hatırlatır")).font(.footnote).foregroundStyle(Theme.muted)
                            ChipPicker(options: [0, 15, 30, 45].map { ($0, $0 == 0 ? Loc.s("Kapalı") : Loc.f("%lld dk", $0)) }, selection: b.beforeEnd)
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(Loc.s("Ses")).font(.subheadline.weight(.semibold))
                        ChipPicker(options: ["bildirim", "sessiz"].map { ($0, Loc.s(soundKey($0))) }, selection: soundBinding(b))
                    }
                }
                .foregroundStyle(Theme.text)
                .padding(.bottom, 16)
                .opacity(b.wrappedValue.on ? 1 : 0.45)
                .disabled(!b.wrappedValue.on)
            }
        }
        .padding(.horizontal, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(isOpen ? Theme.accent : Color.clear, lineWidth: 1))
    }
}
