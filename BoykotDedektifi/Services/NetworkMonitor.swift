import Combine
import Foundation
import Network

@MainActor
final class NetworkMonitor: ObservableObject {
    @Published private(set) var isConnected = true
    @Published private(set) var isWiFi = false
    @Published private(set) var isExpensive = false
    @Published private(set) var hasReceivedPathUpdate = false

    var onWiFiConnected: (() -> Void)?

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.boykot.dedektifi.network-monitor")
    private var started = false
    private var previousWiFi = false

    func start() {
        guard !started else { return }
        started = true
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.handle(path)
            }
        }
        monitor.start(queue: queue)
    }

    /// Gives NWPathMonitor a short window to report the current interface.
    /// Without this, a cold launch could incorrectly think it is on cellular
    /// before the first path update arrives.
    func waitForFirstPath(timeout: TimeInterval = 2.5) async {
        guard !hasReceivedPathUpdate else { return }
        let deadline = Date().addingTimeInterval(timeout)
        while !hasReceivedPathUpdate && Date() < deadline {
            if Task.isCancelled { return }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }

    var statusText: String {
        if !isConnected { return "Çevrimdışı" }
        if isWiFi { return "Wi-Fi" }
        return isExpensive ? "Hücresel" : "Bağlı"
    }

    private func handle(_ path: NWPath) {
        let connected = path.status == .satisfied
        let wifi = connected && path.usesInterfaceType(.wifi)
        let wasWiFi = previousWiFi

        isConnected = connected
        isWiFi = wifi
        isExpensive = path.isExpensive
        hasReceivedPathUpdate = true
        previousWiFi = wifi

        if wifi && !wasWiFi {
            onWiFiConnected?()
        }
    }
}
