import Foundation

/// The only network code in ClipPeek: one GET to the GitHub Releases API, in its own sandboxed process.
final class Updater: NSObject, UpdateService, NSXPCListenerDelegate {
    private static let latestRelease = URL(string: "https://api.github.com/repos/masudurHimel/ClipPeek/releases/latest")!

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        connection.exportedInterface = NSXPCInterface(with: UpdateService.self)
        connection.exportedObject = self
        connection.resume()
        return true
    }

    func latestTag(reply: @escaping (String?, String?) -> Void) {
        // Ephemeral: no cookies or cache are kept.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForResource = 15
        configuration.httpAdditionalHeaders = ["User-Agent": "ClipPeek"]
        let session = URLSession(configuration: configuration)
        session.dataTask(with: Self.latestRelease) { data, response, error in
            if let error { return reply(nil, error.localizedDescription) }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 404 { return reply(nil, "No release has been published yet.") }
            if status == 403 || status == 429 { return reply(nil, "GitHub is limiting requests from this network. Try again later.") }
            guard status == 200, let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String
            else { return reply(nil, "GitHub gave an unexpected answer (status \(status)).") }
            reply(tag, nil)
        }.resume()
        session.finishTasksAndInvalidate()
    }
}

let updater = Updater()
let listener = NSXPCListener.service()
listener.delegate = updater
listener.resume()
