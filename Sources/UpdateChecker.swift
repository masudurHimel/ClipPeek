import Foundation

/// Asks the ClipPeekUpdater helper for the latest release. This process has no network access itself.
enum UpdateChecker {
    enum Result {
        case upToDate
        case available(String)
        case failed(String)
    }

    static let releasesPage = URL(string: "https://github.com/masudurHimel/ClipPeek/releases/latest")!
    static let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    static func check() async -> Result {
        let connection = NSXPCConnection(serviceName: "local.clippeek.updater")
        connection.remoteObjectInterface = NSXPCInterface(with: UpdateService.self)
        connection.resume()
        defer { connection.invalidate() }

        return await withCheckedContinuation { continuation in
            let service = connection.remoteObjectProxyWithErrorHandler { error in
                continuation.resume(returning: .failed(error.localizedDescription))
            } as! UpdateService
            service.latestTag { tag, problem in
                guard let tag else { return continuation.resume(returning: .failed(problem ?? "Unknown error")) }
                guard let latest = numbers(tag) else {
                    return continuation.resume(returning: .failed("The latest release has an unreadable version."))
                }
                let version = latest.map(String.init).joined(separator: ".")
                continuation.resume(returning: isNewer(tag, than: currentVersion) ? .available(version) : .upToDate)
            }
        }
    }

    static func isNewer(_ tag: String, than current: String) -> Bool {
        guard var new = numbers(tag), var old = numbers(current) else { return false }
        while new.count < old.count { new.append(0) }
        while old.count < new.count { old.append(0) }
        return old.lexicographicallyPrecedes(new)
    }

    /// Automatic checks run at most once a day.
    static func isDue(last: Date?, now: Date) -> Bool {
        guard let last else { return true }
        return now.timeIntervalSince(last) >= 86_400
    }

    private static func numbers(_ version: String) -> [Int]? {
        let parts = version.drop { $0 == "v" }.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        let valid = parts.compactMap { $0 }
        return valid.count == parts.count ? valid : nil
    }
}
