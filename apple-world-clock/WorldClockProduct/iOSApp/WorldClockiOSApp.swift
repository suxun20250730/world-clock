import SwiftUI

@main
struct WorldClockiOSApp: App {
    @StateObject private var model = WorldClockAppViewModel()

    var body: some Scene {
        WindowGroup {
            WorldClockRootView(model: model)
                .task {
                    await model.load()
                }
        }
    }
}
