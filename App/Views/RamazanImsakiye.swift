import SwiftUI

/// Ramadan imsakiye shown in the calendar tab: the current Ramadan, or the next one.
struct RamazanImsakiye: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var state: AppState

    private var days: [Date] {
        let cal = Calendar.current
        var day = cal.startOfDay(for: Date())
        if let d = PrayerEngine.ramadanDay(day) {
            day = cal.date(byAdding: .day, value: -(d - 1), to: day) ?? day
        } else {
            for _ in 0..<400 {
                guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
                if PrayerEngine.ramadanDay(day) == 1 { break }
            }
        }
        var list: [Date] = []
        var d = day
        while PrayerEngine.isRamadan(d) && list.count < 30 {
            list.append(d)
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
        }
        return list
    }

    var body: some View {
        let list = days
        VStack(alignment: .leading, spacing: 12) {
            if let first = list.first, let last = list.last {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Loc.f("Ramazan %@", String(PrayerEngine.hijriYear(first)))).font(.title3.bold())
                    Text(verbatim: "\(Fmt.shortDate(first)) – \(Fmt.shortDate(last)) · \(state.place.city)")
                        .font(.footnote).foregroundStyle(scheme == .light ? Theme.goldInk : Theme.goldText)
                    if !PrayerEngine.isRamadan(Date()) {
                        let n = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: first).day ?? 0
                        Text(Loc.f("Ramazan'a %lld gün kaldı", n)).font(.subheadline.weight(.semibold)).foregroundStyle(scheme == .light ? Theme.bordo : Theme.gold)
                    }
                }
                .foregroundStyle(scheme == .light ? Theme.deep : Theme.cream)
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background { HeroBackground(cornerRadius: 22) }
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
            Text(Loc.s("Ramazan tarihleri Ümmü'l-Kurâ takvimine göre hesaplanır; Diyanet'in ilan ettiği tarihlerden bir gün farklı olabilir."))
                .font(.caption).foregroundStyle(Theme.muted)
        }
    }

    private func row(day: Date, number: Int, total: Int) -> some View {
        let t = state.times(for: day)
        let isToday = Calendar.current.isDateInToday(day)
        let note: String? = number == 1 ? "İlk oruç" : number == 26 ? "Kadir Gecesi (akşam)" : number == total ? "Arife" : nil
        return HStack {
            Text(verbatim: "\(number)").font(.system(.subheadline, design: .rounded).bold()).frame(width: 40, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                Text(Fmt.shortDate(day)).font(.subheadline.weight(isToday ? .bold : .medium))
                if let note { Text(Loc.s(note)).font(.caption2.bold()).foregroundStyle(isToday ? Theme.gold : Theme.goldInk) }
            }
            Spacer()
            Text(t.map { Fmt.time($0.time(.fajr)) } ?? "–").frame(width: 60, alignment: .trailing)
            Text(t.map { Fmt.time($0.time(.maghrib)) } ?? "–").frame(width: 60, alignment: .trailing)
        }
        .font(.system(.subheadline, design: .rounded)).monospacedDigit()
        .padding(.horizontal, 8).frame(minHeight: 38)
        .foregroundStyle(isToday ? Color.white : Theme.text)
        .background(isToday ? Theme.bordo : number % 2 == 0 ? Theme.background : Color.clear, in: RoundedRectangle(cornerRadius: 10))
    }
}
