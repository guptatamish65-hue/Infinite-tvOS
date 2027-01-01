import Foundation

/// Everything the build needs to know about your deployment.
/// The defaults come from Info.plist, and the server address + token can both be
/// changed at runtime in Settings → Server (that is what makes a server change
/// land on the TV in about a second).
enum Config {
    private static var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }

    static var proxyBase: String {
        (info["INFINITE_PROXY_BASE"] as? String) ?? "http://192.168.1.10:8787"
    }
    static var proxyToken: String {
        (info["INFINITE_PROXY_TOKEN"] as? String) ?? ""
    }
    static var serverName: String {
        (info["INFINITE_SERVER_NAME"] as? String) ?? "AIOStreams"
    }
    static var version: String {
        let v = (info["CFBundleShortVersionString"] as? String) ?? "1.0.0"
        let b = (info["CFBundleVersion"] as? String) ?? "1"
        return "\(v) (\(b))"
    }
    static var bundleID: String { (info["CFBundleIdentifier"] as? String) ?? "com.infinite.tv" }

    /// App group used to hand the Top Shelf its content. Empty when the build has
    /// no App Group entitlement (personal teams), in which case the extension
    /// falls back to the bundled sample.
    static let appGroup = "group.com.infinite.tv"

    static let shelfFile = "topshelf.json"
}
