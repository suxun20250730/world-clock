import SwiftUI

@main
struct WorldClockmacOSApp: App {
    @StateObject private var model = WorldClockAppViewModel()

    var body: some Scene {
        WindowGroup {
            WorldClockRootView(model: model)
                .frame(minWidth: 480, minHeight: 620)
                .task {
                    await model.load()
                }
        }
    }
}
