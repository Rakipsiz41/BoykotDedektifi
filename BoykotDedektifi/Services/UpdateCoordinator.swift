import Combine
import SwiftUI

@MainActor
final class UpdateCoordinator: BackgroundRefreshDelegate {
    private let store: DatasetStore
    private let settings: SettingsStore
    private let network: NetworkMonitor

    private var cancellables = Set<AnyCancellable>()
    private var started = false
    private var lastWiFiAttempt: Date?

    init(store: DatasetStore, settings: SettingsStore, network: NetworkMonitor) {
        self.store = store
        self.settings = settings
        self.network = network
    }

    func start() {
        guard !started else { return }
        started = true

        BackgroundRefreshManager.shared.delegate = self
        network.onWiFiConnected = { [weak self] in
            self?.handleWiFiConnected()
        }
        network.start()
        observeSettings()
        scheduleNextBackgroundRefresh()

        Task {
            guard settings.effectiveDataURL != nil else { return }
            await network.waitForFirstPath()
            await refreshIfNeeded(reason: .initial)
        }
    }

    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active:
            scheduleNextBackgroundRefresh()
            Task { await refreshIfNeeded(reason: .foreground) }
        case .background:
            scheduleNextBackgroundRefresh()
        case .inactive:
            break
        @unknown default:
            break
        }
    }

    func performBackgroundRefresh() async -> Bool {
        // A build without an injected data URL should not surface an error or
        // wake the network stack just to fail.
        guard settings.effectiveDataURL != nil else { return true }

        await network.waitForFirstPath(timeout: 2)

        guard settings.settings.autoUpdateEnabled,
              settings.settings.updateInterval.seconds != nil else {
            return true
        }

        if settings.settings.wifiOnly && !network.isWiFi {
            return false
        }

        guard store.shouldAutoRefresh(now: Date(), isWiFi: network.isWiFi) else {
            return true
        }

        guard !Task.isCancelled else { return false }
        return await store.refresh(trigger: .background)
    }

    func scheduleNextBackgroundRefresh() {
        guard settings.effectiveDataURL != nil,
              settings.settings.autoUpdateEnabled,
              settings.settings.backgroundRefreshEnabled,
              let interval = settings.settings.updateInterval.seconds else {
            BackgroundRefreshManager.shared.cancel()
            return
        }
        BackgroundRefreshManager.shared.schedule(after: interval)
    }

    private func observeSettings() {
        settings.$settings
            .removeDuplicates()
            .sink { [weak self] _ in
                // @Published emits before the property changes, so defer the
                // scheduling decision by one run-loop turn.
                Task { @MainActor in
                    self?.scheduleNextBackgroundRefresh()
                }
            }
            .store(in: &cancellables)
    }

    private func handleWiFiConnected() {
        guard settings.effectiveDataURL != nil,
              settings.settings.autoUpdateEnabled,
              settings.settings.updateOnWiFi else {
            return
        }
        guard !store.isRefreshing else { return }

        let now = Date()
        if let lastWiFiAttempt,
           now.timeIntervalSince(lastWiFiAttempt) < AppConfig.minimumWiFiRefreshInterval {
            return
        }
        lastWiFiAttempt = now
        Task { _ = await store.refresh(trigger: .wifi) }
    }

    private func refreshIfNeeded(reason: RefreshTrigger) async {
        guard settings.effectiveDataURL != nil,
              settings.settings.autoUpdateEnabled else {
            return
        }
        guard store.shouldAutoRefresh(now: Date(), isWiFi: network.isWiFi) else { return }
        if settings.settings.wifiOnly && !network.isWiFi { return }
        _ = await store.refresh(trigger: reason)
    }
}
