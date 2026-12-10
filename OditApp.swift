import SwiftUI
import SwiftData

@main
struct OditApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(SharedStore.container)
    }
}
