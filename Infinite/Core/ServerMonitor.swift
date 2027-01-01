import Foundation
import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  Live server sync.
//
//  The requirement was specific: a change made on the AIOStreams instance must
//  land on the TV in about a second. Polling an ETag once a second costs nothing
//  (304 Not Modified, no body) and is far more robust than a socket on a LAN, so
//  that is what this does — and the same poll also carries a config change of the
//  server address itself.
// ─────────────────────────────────────────────────────────────────────────────

final class ServerMonitor: ObservableObject {
    static let shared = ServerMonitor()

    @Published private(set) var config = ServerConfig(name: Config.serverName, version: "—",
                                                      etag: "—", catalogCount: 0,
                                                      capabilities: [])
    @Published private(set) var lastChange: Date?
    @Published private(set) var lastStatus: String = "not started"
    @Published private(set) var isReachable = false
    /// bumped whenever the server config changes — views observe this to reload
    @Published private(set) var generation = 0

    private var task: Task<Void, Never>?
    private var etag: String?

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                await self?.poll()
                let interval = SettingsStore.s.bool("etagPolling") ? 1.0 : 15.0
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    private func poll() async {
        guard SettingsStore.s.bool("etagPolling") else { return }
        let raw = SettingsStore.s.serverURL
        guard let url = URL(string: raw.hasSuffix("/") ? raw + "v1/config" : raw + "/v1/config")
        else { lastStatus = "bad server address"; isReachable = false; return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 3
        if let tag = etag { request.setValue(tag, forHTTPHeaderField: "If-None-Match") }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return }
            lastStatus = "\(http.statusCode) · \(http.value(forHTTPHeaderField: "ETag") ?? "no etag")"
            if http.statusCode == 304 {
                isReachable = true
                return
            }
            if http.statusCode == 200 {
                isReachable = true
                let newTag = http.value(forHTTPHeaderField: "ETag")
                if let decoded = try? JSONDecoder().decode(ServerConfig.self, from: data) {
                    config = decoded
                }
                if let newTag, newTag != etag {
                    etag = newTag
                    lastChange = Date()
                    generation += 1
                }
            }
        } catch {
            isReachable = false
            lastStatus = error.localizedDescription
        }
    }
}
