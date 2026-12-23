import SwiftUI

@main
struct EmergencyCardWatchApp: App {
    @State private var model = WatchModel()

    var body: some Scene {
        WindowGroup {
            WatchCardView(model: model)
        }
        .backgroundTask(.watchConnectivity) { [model] in await model.receivePending() }
    }
}
