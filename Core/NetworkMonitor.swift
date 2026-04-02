import Foundation
import Network

/// Monitors network availability and notifies the UI when connection status changes
final class NetworkMonitor {
    static let shared = NetworkMonitor()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitorQueue")
    
    /// Stores the latest known network status
    private(set) var isConnected = true

    private init() {}

    /// Starts observing network changes and calls the closure on the main thread
    func startMonitoring(onStatusChange: ((Bool) -> Void)? = nil) {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            self?.isConnected = connected
            DispatchQueue.main.async {
                onStatusChange?(connected)
            }
        }

        monitor.start(queue: queue)
    }
}
