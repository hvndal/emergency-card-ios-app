import SwiftUI
import SwiftData

@main
struct EmergencyCardApp: App {
    private let container: ModelContainer?

    init() {
        var demo = false
        #if DEBUG
        demo = DemoData.isRequested
        #endif
        do {
            let container = try Persistence.makeContainer(inMemory: demo)
            #if DEBUG
            if demo {
                // "--demo-empty" starts with no card, to capture the first setup.
                if !ProcessInfo.processInfo.arguments.contains("--demo-empty") { DemoData.seed(container.mainContext) }
                UserDefaults.standard.set(!ProcessInfo.processInfo.arguments.contains("--demo-intro"),
                                          forKey: "onboarding.seen")
            }
            #endif
            self.container = container
        } catch {
            container = nil
        }
        // The default page dots are white, which the onboarding's light background hides.
        UIPageControl.appearance().currentPageIndicatorTintColor = UIColor(Color.brand)
        UIPageControl.appearance().pageIndicatorTintColor = .tertiaryLabel
        WatchSync.shared.activate()
        ExportEngine.removeTemporaryFiles()
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView().modelContainer(container)
            } else {
                StoreFailureView()
            }
        }
    }
}

/// A medical app must never silently run on a throwaway store: say what happened instead.
struct StoreFailureView: View {
    var body: some View {
        ContentUnavailableView("Couldn't open your card", systemImage: "lock.trianglebadge.exclamationmark",
                               description: Text("Unlock your iPhone and open the app again. If this keeps happening, restart your iPhone."))
    }
}
