import SwiftUI

@MainActor
final class AppState: ObservableObject {
    let settings: SettingsStore
    let dataset: DatasetStore
    let network: NetworkMonitor

    private let coordinator: UpdateCoordinator

    init() {
        let settings = SettingsStore()
        let dataset = DatasetStore(settings: settings)
        let network = NetworkMonitor()

        self.settings = settings
        self.dataset = dataset
        self.network = network

        let coordinator = UpdateCoordinator(store: dataset, settings: settings, network: network)
        self.coordinator = coordinator

        // Set the delegate here as well: iOS can launch the app directly in
        // the background for a BGAppRefreshTask before any view appears.
        BackgroundRefreshManager.shared.delegate = coordinator
        network.start()
    }

    func start() {
        coordinator.start()
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        coordinator.scenePhaseChanged(phase)
    }
}
