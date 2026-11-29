import Alondra1Kit
import Alondra1UI
import BackgroundTasks
import SwiftUI
import UIKit
import UserNotifications

/// Launch options from the environment (ALONDRA1_*), set by the UI tests. ALONDRA1_FIXTURES=1 runs on synthetic data
/// in a temporary folder with a fixed clock and in-memory secrets; it never touches the user's data or Keychain.
struct LaunchOptions {
    let fixtures: Bool
    let theme: ThemeMode?
    let tab: Tab?
    let select: String?
    let showOnboarding: Bool

    static let current: LaunchOptions = {
        let env = ProcessInfo.processInfo.environment
        return LaunchOptions(fixtures: env["ALONDRA1_FIXTURES"] == "1", theme: env["ALONDRA1_THEME"].flatMap { ThemeMode(rawValue: $0.capitalized) },
                             tab: env["ALONDRA1_TAB"].flatMap(Tab.init(rawValue:)), select: env["ALONDRA1_SELECT"],
                             showOnboarding: env["ALONDRA1_ONBOARDING"] == "1")
    }()
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static let refreshTask = "com.alondra1.ios.dev.sync"
    @MainActor static weak var model: AppModel?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        // Best-effort background sync: the system decides if and when this runs (no guaranteed background sync).
        BGTaskScheduler.shared.register(forTaskWithIdentifier: AppDelegate.refreshTask, using: nil) { task in
            AppDelegate.scheduleRefresh()
            let work = Task { @MainActor in await AppDelegate.model?.syncNow() }
            task.expirationHandler = { work.cancel() }
            Task { _ = await work.value; task.setTaskCompleted(success: true) }
        }
        return true
    }

    static func scheduleRefresh() {
        let req = BGAppRefreshTaskRequest(identifier: refreshTask)
        req.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        try? BGTaskScheduler.shared.submit(req)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let route = response.notification.request.content.userInfo["route"] as? String
        await MainActor.run { if let route, let url = URL(string: route) { AppDelegate.open(url) } }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }

    /// Deep links alondra1://task|note|event/{id} (SHELL-NAV-03).
    @MainActor static func open(_ url: URL) {
        let id = url.lastPathComponent
        switch url.host {
        case "task": model?.route = .task(id)
        case "note": model?.route = .note(id)
        case "event": model?.route = .event(id)
        default: break
        }
    }
}

@main
struct Alondra1App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @Environment(\.scenePhase) var phase
    @State private var model: AppModel
    let contacts: ContactsSource

    init() {
        let options = LaunchOptions.current
        let model: AppModel
        if options.fixtures {
            let root = FileManager.default.temporaryDirectory.appendingPathComponent("alondra1-fixtures-\(UUID().uuidString)")
            let prefs = UserDefaults(suiteName: "alondra1.fixtures.\(UUID().uuidString)")!
            prefs.set(!options.showOnboarding, forKey: "onboarded")
            prefs.set(2, forKey: "firstWeekday")
            prefs.set(true, forKey: "use24h")
            model = AppModel(root: root, environment: .current(platform: "ios"), secrets: MemorySecrets(), prefs: prefs, now: { Fixtures.now }, zone: Fixtures.zone)
            if !options.showOnboarding { Fixtures.seed(model.workspace) }
            model.reload()
            contacts = FixtureContacts(Fixtures.contacts)
        } else {
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Alondra1")
            model = AppModel(root: support, environment: .current(platform: "ios"), secrets: KeychainSecrets(service: "com.alondra1.ios.dev"))
            contacts = AppleContacts()
        }
        if let t = options.theme { model.theme = t }
        _model = State(initialValue: model)
        AppDelegate.model = model
    }

    var body: some Scene {
        WindowGroup {
            PhoneRoot(contacts: contacts, initialTab: LaunchOptions.current.tab ?? .myDay, select: LaunchOptions.current.select)
                .environment(model)
                .onOpenURL { AppDelegate.open($0) }
        }
        .onChange(of: phase) { _, p in
            if p == .background { AppDelegate.scheduleRefresh() }
            if p == .active { model.scheduleSync(delay: 0.3) }
        }
    }
}
