import SwiftUI

/// Ramadan imsakiye shown in the calendar tab: the current Ramadan, or the next one.
struct RamazanImsakiye: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var state: AppState
    @State private var shareFile: SharedFile?

    private var days: [Date] {
        let cal = state.place.calendar
        var day = cal.startOfDay(for: Date())
        if let d = PrayerEngine.ramadanDay(day, place: state.place) {
            day = cal.date(byAdding: .day, value: -(d - 1), to: day) ?? day
        } else {
            for _ in 0..<400 {
                guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
                if PrayerEngine.ramadanDay(day, place: state.place) == 1 { break }
            }
        }
        var list: [Date] = []
        var d = day
        while PrayerEngine.isRamadan(d, place: state.place) && list.count < 30 {
            list.append(d)
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return list
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        let list = days
        VStack(alignment: .leading, spacing: 12) {
            if let first = list.first, let last = list.last {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Loc.f("Ramazan %@", String(PrayerEngine.hijriYear(first, place: state.place)))).font(.title3.bold())
                    Text(verbatim: "\(Fmt.shortDate(first)) – \(Fmt.shortDate(last)) · \(state.place.city)")
                        .font(.footnote).foregroundStyle(scheme == .light ? Theme.goldInk : Theme.goldText)
                    if !PrayerEngine.isRamadan(Date(), place: state.place) {
                        let n = state.place.calendar.dateComponents([.day], from: state.place.calendar.startOfDay(for: Date()), to: first).day ?? 0
                        Text(Loc.f("Ramazan'a %lld gün kaldı", n)).font(.subheadline.weight(.semibold)).foregroundStyle(scheme == .light ? Theme.bordo : Theme.gold)
                    }
                }
                .foregroundStyle(scheme == .light ? Theme.deep : Theme.cream)
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background { HeroBackground(cornerRadius: 22) }

                if SharedStore.placeIsSet { FastCountdownCard() }

                Button {
                    // Build the file first, on the main thread, then open the share sheet with a ready URL.
                    if let url = try? pdf(list).write() { shareFile = SharedFile(url: url) }
                } label: {
                    Label(Loc.s("PDF olarak indir / paylaş"), systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity).frame(height: 44)
                        .foregroundStyle(Theme.accent)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 1))
                }
                .disabled(!SharedStore.placeIsSet)
            }
            Card(padding: 8) {
                VStack(spacing: 2) {
                    HStack {
                        Text(Loc.s("GÜN")).frame(width: 40, alignment: .leading)
                        Text(Loc.s("TARİH"))
                        Spacer()
                        Text(Loc.s("İMSAK")).frame(width: 60, alignment: .trailing)
                        Text(Loc.s("İFTAR")).frame(width: 60, alignment: .trailing)
                    }
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                    .padding(.horizontal, 8).padding(.vertical, 8)
                    ForEach(Array(list.enumerated()), id: \.offset) { index, day in
                        row(day: day, number: index + 1, total: list.count)
                    }
                }
            }
            if list.contains(where: { state.times(onDay: $0)?.isEstimated == true }) {
                Text(Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.")).font(.caption).foregroundStyle(Theme.muted)
            }
            Text(Loc.s("Ramazan tarihleri Ümmü'l-Kurâ takvimine göre hesaplanır; Diyanet'in ilan ettiği tarihlerden bir gün farklı olabilir."))
                .font(.caption).foregroundStyle(Theme.muted)
        }
        .sheet(item: $shareFile) { file in
            ActivityView(items: [file.url]).ignoresSafeArea()
        }
    }

    private func note(_ number: Int, _ total: Int) -> String? {
        number == 1 ? "İlk oruç" : number == 26 ? "Kadir Gecesi (akşam)" : number == total ? "Arife" : nil
    }

    private func pdf(_ list: [Date]) -> ImsakiyePDF {
        let year = list.first.map { String(PrayerEngine.hijriYear($0, place: state.place)) } ?? ""
        let range = list.first.flatMap { f in list.last.map { "\(Fmt.shortDate(f)) – \(Fmt.shortDate($0))" } } ?? ""
        let wd = DateFormatter()
        wd.locale = Loc.locale; wd.timeZone = state.place.timeZone; wd.setLocalizedDateFormatFromTemplate("EEE")
        let rows: [[String]] = list.enumerated().map { i, day in
            let t = state.times(onDay: day)
            return ["\(i + 1)", "\(Fmt.shortDate(day)) \(wd.string(from: day))"]
                + PrayerKind.allCases.map { k in t.map { $0.formattedTime(k) } ?? "–" }
        }
        let header = [Loc.s("GÜN"), Loc.s("TARİH")] + PrayerKind.allCases.map { $0.name.uppercased(with: Loc.locale) }
        let city = state.place.city
        let safeCity = city.folding(options: [.diacriticInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber }
        return ImsakiyePDF(
            title: Loc.f("Ramazan %@", year) + " · " + city,
            subtitle: "\(range) · \(state.calcMethod.name)",
            header: header,
            rows: rows,
            notes: list.indices.map { i in note(i + 1, list.count).map { Loc.s($0) } ?? "" },
            footer: (list.contains { state.times(onDay: $0)?.isEstimated == true } ? Loc.s("~ Tahmini vakitler; yerel cami takvimini kontrol et.") + " " : "") + Loc.s("Namaz Vakti uygulamasıyla hazırlandı.") + " " + Loc.s("Ramazan tarihleri Ümmü'l-Kurâ takvimine göre hesaplanır; Diyanet'in ilan ettiği tarihlerden bir gün farklı olabilir."),
            fileName: "Imsakiye-\(year)-\(safeCity.isEmpty ? "Ramazan" : safeCity).pdf")
    }

    private func row(day: Date, number: Int, total: Int) -> some View {
        let t = state.times(onDay: day)
        let isToday = state.place.calendar.isDate(day, inSameDayAs: Date())
        let noteText = note(number, total)
        return HStack {
            Text(verbatim: "\(number)").font(.system(.subheadline, design: .rounded).bold()).frame(width: 40, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                Text(Fmt.shortDate(day)).font(.subheadline.weight(isToday ? .bold : .medium))
                if let noteText { Text(Loc.s(noteText)).font(.caption2.bold()).foregroundStyle(isToday ? Theme.gold : Theme.goldInk) }
            }
            Spacer()
            Text(t.map { $0.formattedTime(.fajr) } ?? "–").frame(width: 60, alignment: .trailing)
            Text(t.map { $0.formattedTime(.maghrib) } ?? "–").frame(width: 60, alignment: .trailing)
        }
        .font(.system(.subheadline, design: .rounded)).monospacedDigit()
        .padding(.horizontal, 8).frame(minHeight: 38)
        .foregroundStyle(isToday ? Color.white : Theme.text)
        .background(isToday ? Theme.bordo : number % 2 == 0 ? Theme.background : Color.clear, in: RoundedRectangle(cornerRadius: 10))
    }
}


/// A printable A4 imsakiye that can be shared as a PDF file.
struct SharedFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// UIKit share sheet; more reliable than ShareLink for a file generated on demand.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct ImsakiyePDF {
    let title: String
    let subtitle: String
    let header: [String]
    let rows: [[String]]
    let notes: [String]
    let footer: String
    let fileName: String

    @MainActor
    func write() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: url)
        let renderer = ImageRenderer(content: ImsakiyePage(pdf: self))
        renderer.proposedSize = .init(width: 595, height: 842)
        var failed = false
        renderer.render { size, draw in
            var box = CGRect(x: 0, y: 0, width: 595, height: 842)
            guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil) else { failed = true; return }
            ctx.beginPDFPage(nil)
            draw(ctx)
            ctx.endPDFPage()
            ctx.closePDF()
        }
        if failed { throw CocoaError(.fileWriteUnknown) }
        return url
    }
}

private struct ImsakiyePage: View {
    @Environment(\.appColorTheme) private var appColorTheme
    let pdf: ImsakiyePDF
    private let bordo = Color(hex: 0x7A2438)
    private let ink = Color(hex: 0x3E0F1C)
    private let gold = Color(hex: 0xB07A22)
    private let stripe = Color(hex: 0xF8F1EE)

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                MosqueMark().frame(width: 34, height: 34)
                    .padding(6).background(bordo, in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: pdf.title).font(.system(size: 20, weight: .bold)).foregroundStyle(bordo)
                    Text(verbatim: pdf.subtitle).font(.system(size: 10)).foregroundStyle(gold)
                }
            }
            .padding(.bottom, 14)

            row(pdf.header, index: -1)
            ForEach(Array(pdf.rows.enumerated()), id: \.offset) { i, cells in
                row(cells, index: i)
            }

            Spacer(minLength: 8)
            Text(verbatim: pdf.footer).font(.system(size: 8)).foregroundStyle(.gray)
        }
        .padding(36)
        .frame(width: 595, height: 842, alignment: .topLeading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }

    private func row(_ cells: [String], index: Int) -> some View {
        let isHeader = index < 0
        let note = index >= 0 && index < pdf.notes.count ? pdf.notes[index] : ""
        return HStack(spacing: 0) {
            ForEach(Array(cells.enumerated()), id: \.offset) { c, text in
                Text(verbatim: text)
                    .frame(width: c == 0 ? 30 : c == 1 ? 92 : 54, alignment: c < 2 ? .leading : .trailing)
                    .fontWeight(c == 2 || c == 6 ? .bold : nil)
                    .foregroundStyle(isHeader ? .white : (c == 2 || c == 6) ? bordo : ink)
            }
            Spacer(minLength: 0)
            if !note.isEmpty {
                Text(verbatim: note).font(.system(size: 7, weight: .semibold)).foregroundStyle(gold)
            }
        }
        .font(.system(size: isHeader ? 8 : 10, weight: isHeader ? .bold : .regular, design: .rounded))
        .monospacedDigit()
        .padding(.horizontal, 6)
        .frame(height: isHeader ? 20 : 21)
        .background(isHeader ? bordo : index % 2 == 1 ? stripe : .white,
                    in: RoundedRectangle(cornerRadius: isHeader ? 5 : 0))
    }
}

/// During Ramadan: time left until iftar (daytime) or until imsak, the end of suhoor (night).
/// Hidden outside Ramadan, and on the evening before Eid. In Debug builds it is always shown, for testing.
private struct FastCountdownCard: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var state: AppState

    private struct Target {
        let isIftar: Bool
        let date: Date
        let start: Date   // for the progress bar
        let isEstimated: Bool
    }

    private func isRamadan(_ date: Date) -> Bool {
        #if DEBUG
        return true
        #else
        return PrayerEngine.isRamadan(date, place: state.place)
        #endif
    }

    private func target(at now: Date) -> Target? {
        guard let today = state.times(for: now) else { return nil }
        let imsak = today.time(.fajr), iftar = today.time(.maghrib)
        if isRamadan(now) {
            if now < imsak {
                let yesterday = state.place.calendar.date(byAdding: .day, value: -1, to: now) ?? now
                let start = state.times(for: yesterday)?.time(.maghrib) ?? imsak.addingTimeInterval(-8 * 3600)
                return Target(isIftar: false, date: imsak, start: start, isEstimated: today.isEstimated)
            }
            if now < iftar { return Target(isIftar: true, date: iftar, start: imsak, isEstimated: today.isEstimated) }
        }
        // After iftar: suhoor for tomorrow, if tomorrow is still Ramadan (this also covers the first night).
        guard let tomorrow = state.place.calendar.date(byAdding: .day, value: 1, to: now), isRamadan(tomorrow),
              let next = state.times(for: tomorrow) else { return nil }
        return Target(isIftar: false, date: next.time(.fajr), start: iftar, isEstimated: next.isEstimated || today.isEstimated)
    }

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            if let t = target(at: ctx.date) {
                let total = max(t.date.timeIntervalSince(t.start), 1)
                let done = min(max(ctx.date.timeIntervalSince(t.start) / total, 0), 1)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: t.isIftar ? "sunset.fill" : "moon.stars.fill")
                        Text(Loc.s(t.isIftar ? "İftara Kalan" : "İmsaka Kalan"))
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(t.isIftar ? Loc.f("İftar %@", (t.isEstimated ? "~" : "") + Fmt.time(t.date)) : Loc.f("İmsak vakti %@", (t.isEstimated ? "~" : "") + Fmt.time(t.date)))
                            .font(.subheadline.weight(.semibold)).monospacedDigit()
                    }
                    .foregroundStyle(scheme == .light ? Theme.bordo : Theme.goldText)
                    Text(Fmt.countdown(t.date.timeIntervalSince(ctx.date)))
                        .font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(scheme == .light ? Theme.deep : Theme.cream)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill((scheme == .light ? Theme.bordo : Theme.cream).opacity(0.15))
                            Capsule().fill(Theme.gold).frame(width: geo.size.width * done)
                        }
                    }
                    .frame(height: 6)
                    if !t.isIftar {
                        Text(Loc.s("Sahur imsak vaktinde biter."))
                            .font(.caption).foregroundStyle(scheme == .light ? Theme.goldInk : Theme.goldText)
                    }
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background { HeroBackground(cornerRadius: 22) }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
