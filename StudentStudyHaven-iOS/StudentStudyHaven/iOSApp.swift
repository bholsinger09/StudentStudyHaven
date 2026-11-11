import SwiftUI
import App
import os.log

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let log = OSLog(subsystem: "com.bholsinger.studentstudyhaven", category: "startup")
        os_log("🚀 [1/7] App launching - AppDelegate.application() called", log: log, type: .info)
        os_log("🚀 [2/7] App version: %{public}@", log: log, type: .info, Bundle.main.appVersion)
        os_log("🚀 [3/7] Build number: %{public}@", log: log, type: .info, Bundle.main.appBuild)
        return true
    }
}

@main
struct iOSApp: App {
    @StateObject private var appState = AppState()
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    init() {
        let log = OSLog(subsystem: "com.bholsinger.studentstudyhaven", category: "startup")
        os_log("🚀 [4/7] iOSApp.init() - Creating app state", log: log, type: .info)
    }

    var body: some Scene {
        let log = OSLog(subsystem: "com.bholsinger.studentstudyhaven", category: "startup")
        os_log("🚀 [5/7] iOSApp.body - Building scene", log: log, type: .info)
        
        return WindowGroup {
            let log = OSLog(subsystem: "com.bholsinger.studentstudyhaven", category: "startup")
            os_log("🚀 [6/7] WindowGroup - Creating RootView", log: log, type: .info)
            
            RootView()
                .environmentObject(appState)
                .onAppear {
                    let log = OSLog(subsystem: "com.bholsinger.studentstudyhaven", category: "startup")
                    os_log("🚀 [7/7] RootView appeared - App fully loaded", log: log, type: .info)
                }
        }
    }
}
