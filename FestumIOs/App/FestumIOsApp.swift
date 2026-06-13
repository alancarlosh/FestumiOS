import SwiftUI

@main
struct FestumIOsApp: App {
    private let dependencies = AppDependencies.live
    @StateObject private var sessionStore = AuthSessionStore()

    var body: some Scene {
        WindowGroup {
            AppRootView(dependencies: dependencies)
                .environmentObject(sessionStore)
        }
    }
}
