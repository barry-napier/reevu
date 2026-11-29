import SwiftData
import SwiftUI

@main
struct ReevuApp: App {
    private let container: ModelContainer

    init() {
        Fonts.register()
        container = Store.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                #if os(macOS)
                .frame(minWidth: 380, minHeight: 560)
                #endif
        }
        .modelContainer(container)
        #if os(macOS)
        .defaultSize(width: 1320, height: 860)
        .windowStyle(.hiddenTitleBar)
        #endif
    }
}
