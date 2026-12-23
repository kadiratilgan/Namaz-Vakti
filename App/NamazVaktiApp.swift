import SwiftUI
import UserNotifications
import BackgroundTasks

@main
struct NamazVaktiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var state = AppState()
    @Environment(\.scenePhase) private var scenePhase

    nonisolated static let refreshTaskID = "com.kadiratilgan.namazvakti.refresh"

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .environment(\.locale, Loc.locale)
                .preferredColorScheme(state.colorScheme)
                .tint(Theme.accent)
                .environment(\.appColorTheme, state.colorTheme)
                // Only a language change recreates the root; colours update in place.
                .id(state.language)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                state.refreshAll()
                Self.scheduleRefresh()
            }
        }
        .backgroundTask(.appRefresh(Self.refreshTaskID)) {
            // Await the work itself: the system may suspend the app as soon as this closure returns.
            await NotificationService.reschedule()
            await LiveActivityService.sync(
                enabled: SharedStore.placeIsSet && SharedStore.bool(SharedStore.Key.liveActivity, default: true),
                island: SharedStore.bool(SharedStore.Key.dynamicIsland, default: true),
                place: SharedStore.place, allowStart: false)
            await MainActor.run { SharedStore.reloadWidgets() }
            if CalendarExport.isSyncing {
                let p = SharedStore.place
                _ = try? await Task.detached(priority: .utility) { try CalendarExport.sync(place: p, onlyIfEnabled: true) }.value
            }
            Self.scheduleRefresh()
        }
    }

    nonisolated static func scheduleRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskID)
        // Ask to run right after the next prayer time, so the lock-screen countdown can move on to the
        // following prayer (iOS decides the exact moment); at the latest in 3 hours.
        let later = Date().addingTimeInterval(3 * 3600)
        let nextPrayer = PrayerEngine.moment(at: Date(), place: SharedStore.place)?.nextDate.addingTimeInterval(30)
        request.earliestBeginDate = min(nextPrayer ?? later, later)
        try? BGTaskScheduler.shared.submit(request)
    }
}

/// Shows notifications while the app is open and handles the "Snooze" button.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        NotificationService.registerCategories()
        TipStore.observeTransactions()
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        switch response.actionIdentifier {
        case NotificationService.Action.snooze:
            Task {
                await NotificationService.snooze(response.notification.request.content)
                completionHandler()
            }
        default:
            completionHandler()
        }
    }

}

struct RootView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @State private var tab = 0

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        if state.onboarded {
            TabView(selection: $tab) {
                VakitlerView()
                    .tabItem { Label(Loc.s("Vakitler"), systemImage: "clock") }.tag(0)
                TakvimView()
                    .tabItem { Label(Loc.s("Takvim"), systemImage: "calendar") }.tag(1)
                KibleView()
                    .id(state.colorTheme) // Refresh the compass artwork without changing its code.
                    .tabItem { Label(Loc.s("Kıble"), systemImage: "location.north.circle") }.tag(2)
                AyarlarView()
                    .tabItem { Label(Loc.s("Ayarlar"), systemImage: "slider.horizontal.3") }.tag(3)
            }
        } else {
            OnboardingView()
        }
    }
}

/// First launch: explains why location and notifications are needed, then asks for them.
struct OnboardingView: View {
    @Environment(\.appColorTheme) private var appColorTheme
    @EnvironmentObject private var state: AppState
    @State private var step = 0

    var body: some View {
        let _ = appColorTheme // Redraw with the selected colour theme.
        ZStack {
            Theme.heroGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                Spacer()
                AppBadge(size: 96)
                Text(Loc.s("Namaz Vakti")).font(.largeTitle.bold()).foregroundStyle(Theme.cream)
                Group {
                    if step == 0 {
                        Text(Loc.s("Vakitleri ve kıbleyi cihazında hesaplamak için konumuna ihtiyacımız var. Şehir adı ve yakın camiler için Apple hizmetleri kullanılabilir."))
                    } else {
                        Text(Loc.s("Vakit girdiğinde ve vakit çıkmadan önce haber verebilmemiz için bildirimlere izin ver."))
                    }
                }
                .font(.body).multilineTextAlignment(.center).foregroundStyle(Theme.goldText).padding(.horizontal, 32)
                Spacer()
                Button {
                    if step == 0 {
                        state.location.requestPermission()
                        step = 1
                    } else {
                        Task {
                            _ = await NotificationService.requestAuthorization()
                            await MainActor.run {
                                state.onboarded = true
                                state.refreshAll()
                            }
                        }
                    }
                } label: {
                    Text(step == 0 ? Loc.s("Konuma izin ver") : Loc.s("Bildirimlere izin ver"))
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Theme.gold, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(Theme.deep)
                }
                .padding(.horizontal, 24)
                Button(Loc.s("Şimdi değil")) {
                    if step == 0 { step = 1 } else { state.onboarded = true; state.refreshAll() }
                }
                .foregroundStyle(Theme.cream)
                .padding(.bottom, 24)
            }
        }
    }
}
