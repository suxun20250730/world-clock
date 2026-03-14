import SwiftUI
import apple_world_clock

@main
@available(iOS 16.0, macOS 13.0, *)
struct WorldClockAppMain: App {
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
