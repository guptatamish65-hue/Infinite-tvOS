import Foundation
import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
//  The only thing this app ever talks to is your proxy.
//
//  Nothing on the Apple TV calls TMDB, OpenSubtitles or an addon directly: your
//  AIOStreams server does that, behind a token, and the proxy shapes the answers
//  into the models in Models.swift. If the proxy is unreachable the app falls
//  back to the bundled library and every screen still works.
// ─────────────────────────────────────────────────────────────────────────────

final class APIClient: ObservableObject {
    static let shared = APIClient()

    @Published private(set) var usingDemo = true
    @Published private(set) var lastPath = "—"
    @Published private(set) var lastStatus = "not requested"

    private var base: URL? { URL(string: SettingsStore.s.serverURL) }

    private func makeRequest(_ path: String, query: [URLQueryItem] = []) -> URLRequest? {
        let clean = path.hasPrefix("/") ? String(path.dropFirst()) : path
        guard var comps = base.flatMap({ URLComponents(url: $0.appendingPathComponent(clean),
                                                       resolvingAgainstBaseURL: false) }) else { return nil }
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 6
        let token = SettingsStore.s.string("apiToken")
        let bearer = token.isEmpty ? Config.proxyToken : token
        if !bearer.isEmpty { req.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization") }
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("Infinite/\(Config.version) tvOS", forHTTPHeaderField: "User-Agent")
        return req
    }

    private func fetch<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async -> T? {
        guard let req = makeRequest(path, query: query) else { return nil }
        lastPath = req.url?.path ?? path
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            lastStatus = "\(code) · \(req.url?.path ?? "")"
            guard code == 200 else { return nil }
            let decoded = try JSONDecoder().decode(T.self, from: data)
            usingDemo = false
            return decoded
        } catch {
            lastStatus = "offline · \(error.localizedDescription)"
            usingDemo = true
            return nil
        }
    }

    // ── public surface ───────────────────────────────────────────────────────
    func home() async -> [HomeRow] {
        if let rows: [HomeRow] = await fetch("/v1/home") { return rows }
        return DemoLibrary.shared.rows
    }

    func title(_ id: String) async -> TitleDetail? {
        if let detail: TitleDetail = await fetch("/v1/title/\(id)") { return detail }
        return DemoLibrary.shared.detail(for: id)
    }

    func person(_ id: String) async -> PersonDetail? {
        if let detail: PersonDetail = await fetch("/v1/person/\(id)") { return detail }
        return DemoLibrary.shared.personDetail(id)
    }

    func studio(_ id: String) async -> StudioDetail? {
        if let detail: StudioDetail = await fetch("/v1/studio/\(id)") { return detail }
        return DemoLibrary.shared.studioDetail(id)
    }

    func search(_ query: String) async -> SearchResponse {
        if let response: SearchResponse = await fetch("/v1/search",
                                                      query: [URLQueryItem(name: "q", value: query)]) {
            return response
        }
        // on-device intent parsing, so search is never a dead end
        return SearchEngine.search(query)
    }

    func streams(for id: String) async -> [StreamSource] {
        if let list: [StreamSource] = await fetch("/v1/streams/\(id)") { return list }
        return DemoLibrary.shared.versions[id] ?? []
    }

    func subtitles(for id: String) async -> [SubtitleTrack] {
        if let list: [SubtitleTrack] = await fetch("/v1/subtitles/\(id)") { return list }
        return DemoLibrary.shared.subtitles[id] ?? []
    }

    func xray(for id: String) async -> XRayPayload? {
        if let payload: XRayPayload = await fetch("/v1/xray/\(id)") { return payload }
        return DemoLibrary.shared.xray[id]
    }

    func serverConfig() async -> ServerConfig? {
        await fetch("/v1/config")
    }

    /// Settings are written back so the next Apple TV picks them up.
    func pushSetting(_ key: String, _ value: String) {
        guard let req = makeRequest("/v1/settings") else { return }
        var request = req
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject:
            ["profile": SettingsStore.s.profileID, "key": key, "value": value])
        URLSession.shared.dataTask(with: request).resume()
    }
}
