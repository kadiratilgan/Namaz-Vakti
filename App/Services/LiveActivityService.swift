import ActivityKit
import Foundation
import UIKit
import os

/// Serialize activity updates; a background refresh can update/end but not start a Live Activity.
@MainActor
enum LiveActivityService {
    private static var lastRun: Task<Void, Never>?
    private static let logger = Logger(subsystem: "com.kadiratilgan.namazvakti", category: "LiveActivity")

    static func sync(enabled: Bool, island: Bool, place: Place, allowStart: Bool = true) async {
        let previous = lastRun
        let run = Task { @MainActor in
            await previous?.value
            await update(enabled: enabled, island: island, place: place, allowStart: allowStart)
        }
        lastRun = run
        await run.value
    }

    private static func update(enabled: Bool, island: Bool, place: Place, allowStart: Bool) async {
        let activities = Activity<PrayerActivityAttributes>.activities
        guard enabled, place.isUsable, ActivityAuthorizationInfo().areActivitiesEnabled,
              let m = PrayerEngine.moment(at: Date(), place: place) else {
            for a in activities { await a.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let state = PrayerActivityAttributes.ContentState(
            currentKey: m.current.rawValue, nextKey: m.next.rawValue,
            currentStart: m.currentStart, nextDate: m.nextDate, showIsland: island, isEstimated: m.isEstimated,
            timeZoneID: place.timeZone.identifier, colorThemeID: AppTheme.current.rawValue)
        let content = ActivityContent(state: state, staleDate: m.nextDate)

        if let existing = activities.first, existing.attributes.city == place.city {
            await existing.update(content)
            for extra in activities.dropFirst() { await extra.end(nil, dismissalPolicy: .immediate) }
        } else {
            for a in activities { await a.end(nil, dismissalPolicy: .immediate) }
            guard allowStart, UIApplication.shared.applicationState == .active else { return }
            do {
                _ = try Activity.request(attributes: PrayerActivityAttributes(city: place.city), content: content, pushType: nil)
            } catch {
                logger.error("Live Activity request failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
