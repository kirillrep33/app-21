import SwiftUI

@main
struct MainApp: App {
    init() {
        UserDefaults.standard.register(defaults: [
            AppStorageKeys.themeMinimalOwned: true,
            AppStorageKeys.activeVisualTheme: ActiveVisualTheme.minimalism.rawValue
        ])
    }

    var body: some Scene {
        WindowGroup {
            RootShellView()
        }
    }
}
