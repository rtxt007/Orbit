import SwiftUI
import UIKit

@main
struct OrbitApp: App {
    @UIApplicationDelegateAdaptor(OrbitAppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = OrbitStore()
    var body: some Scene {
        WindowGroup {
            OrbitRootView(store: store)
                .task { await store.load() }
                .onChange(of: scenePhase) { _, phase in
                    BackgroundProbe.shared.sceneChanged(String(describing: phase))
                    if phase == .background {
                        Task { await store.pauseForBackground(); await EmbeddedComputerHost.shared.pauseCPU() }
                    } else if phase == .active {
                        Task { await EmbeddedComputerHost.shared.resumeCPU() }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                    BackgroundProbe.shared.memoryWarning()
                    Task { await store.pauseForBackground() }
                }
        }
    }
}

final class OrbitAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        BackgroundProbe.shared.register()
        return true
    }
}
