import SwiftUI

@main
struct BoykotDedektifiApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState.dataset)
                .environmentObject(appState.settings)
                .environmentObject(appState.network)
                .onAppear {
                    appState.start()
                }
        }
        .onChange(of: scenePhase) { phase in
            appState.scenePhaseChanged(phase)
        }
    }
}
