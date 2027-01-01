import SwiftUI

@main
struct InfiniteApp: App {
    @StateObject private var settings = SettingsStore.shared
    @StateObject private var router = Router()
    @StateObject private var profiles = ProfileStore()
    @StateObject private var css = CSSEngine.shared
    @StateObject private var cache = CacheManager.shared
    @StateObject private var subtitles = SubtitleMemory.shared
    @StateObject private var server = ServerMonitor.shared
    @StateObject private var api = APIClient.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(router)
                .environmentObject(profiles)
                .environmentObject(css)
                .environmentObject(cache)
                .environmentObject(subtitles)
                .environmentObject(server)
                .environmentObject(api)
                .preferredColorScheme(.dark)
                .onAppear {
                    server.start()
                    TopShelfWriter.write(preset: settings.heroPreset, rotation: 8)
                }
        }
    }
}
