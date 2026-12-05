import BackgroundTasks
import Foundation

@MainActor
protocol BackgroundRefreshDelegate: AnyObject {
    func performBackgroundRefresh() async -> Bool
    func scheduleNextBackgroundRefresh()
}

@MainActor
final class BackgroundRefreshManager {
    static let shared = BackgroundRefreshManager()

    weak var delegate: BackgroundRefreshDelegate?

    private var isRegistered = false

    private init() {}

    func register() {
        guard !isRegistered else { return }
        isRegistered = true

        let identifier = AppConfig.backgroundTaskIdentifier
        let registered = BGTaskScheduler.shared.register(
            forTaskWithIdentifier: identifier,
            using: nil
        ) { [weak self] task in
            Task { @MainActor in
                self?.handle(task)
            }
        }

        if !registered {
            #if DEBUG
            print("[BackgroundRefresh] registration failed for \(identifier)")
            #endif
        }
    }

    func schedule(after interval: TimeInterval) {
        let request = BGAppRefreshTaskRequest(identifier: AppConfig.backgroundTaskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: max(interval, 15 * 60))
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: AppConfig.backgroundTaskIdentifier)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            #if DEBUG
            print("[BackgroundRefresh] schedule failed: \(error)")
            #endif
        }
    }

    func cancel() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: AppConfig.backgroundTaskIdentifier)
    }

    private func handle(_ task: BGTask) {
        guard let refreshTask = task as? BGAppRefreshTask else {
            task.setTaskCompleted(success: false)
            return
        }

        delegate?.scheduleNextBackgroundRefresh()

        let work = Task { @MainActor [weak self] in
            guard let self, let delegate = self.delegate else {
                task.setTaskCompleted(success: false)
                return
            }
            let success = await delegate.performBackgroundRefresh()
            task.setTaskCompleted(success: success && !Task.isCancelled)
        }

        refreshTask.expirationHandler = {
            work.cancel()
        }
    }
}
