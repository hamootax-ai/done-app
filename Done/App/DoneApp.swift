import SwiftUI
import SwiftData
import UserNotifications

@main
struct DoneApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TodayView()
                .tint(Theme.sageDeep)
                .demoAppearance()
                .task {
                    #if DEBUG
                    await Engine.shared.seedDemoIfNeeded()
                    #endif
                    await Engine.shared.requestPermissions()
                }
        }
        .modelContainer(Engine.shared.container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Engine.shared.refresh() }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Must be set before launch finishes, or actions tapped while the app was closed are lost.
        UNUserNotificationCenter.current().delegate = self
        NotificationService.registerCategories()
        // Time zone / clock / midnight changes: recompute everything.
        NotificationCenter.default.addObserver(forName: UIApplication.significantTimeChangeNotification,
                                               object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { Engine.shared.refresh() }
        }
        return true
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let action = response.actionIdentifier
        let occurrenceID = response.notification.request.content.userInfo["occ"] as? String
        await Engine.shared.handle(action: action, occurrenceID: occurrenceID)
    }
}
