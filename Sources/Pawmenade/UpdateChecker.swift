import AppKit
import PawmenadeCore

/// Asks GitHub for the latest version, only when the user chooses Check for Updates.
enum UpdateChecker {
    private static let latest = URL(string: "https://api.github.com/repos/hurshhazari/Pawmenade/releases/latest")!

    /// Gives nil if GitHub can't be reached or its answer can't be read.
    static func check(then finish: @escaping (Release?) -> Void) {
        var request = URLRequest(url: latest, timeoutInterval: 10)
        request.setValue("Pawmenade", forHTTPHeaderField: "User-Agent")
        // Ephemeral, so nothing about the request is kept on the Mac.
        let session = URLSession(configuration: .ephemeral)
        session.dataTask(with: request) { data, response, _ in
            let isOK = (response as? HTTPURLResponse)?.statusCode == 200
            let release = isOK ? data.flatMap(Release.init) : nil
            // Not DispatchQueue.main, which would stand still while an alert is open.
            RunLoop.main.perform { finish(release) }
        }.resume()
        session.finishTasksAndInvalidate()
    }

    static func show(_ release: Release?) {
        let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let alert = NSAlert()
        guard let release = release else {
            alert.messageText = "Couldn’t Check for Updates"
            alert.informativeText = "Check your internet connection, or try again later."
            alert.runModal()
            return
        }
        guard release.isNewer(than: installed) else {
            alert.messageText = "Pawmenade Is Up to Date"
            alert.informativeText = "You have version \(installed)."
            alert.runModal()
            return
        }
        alert.messageText = "Pawmenade \(release.version) Is Available"
        if Bundle.main.bundleURL.resolvingSymlinksInPath().path.contains("/Cellar/") {
            alert.informativeText = """
                You have version \(installed), installed with Homebrew. To update, run this in Terminal, then quit Pawmenade and open it again:

                brew update && brew upgrade pawmenade
                """
            alert.runModal()
            return
        }
        alert.informativeText = "You have version \(installed). The download page says what’s new and how to install it."
        alert.addButton(withTitle: "Download")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string: "https://github.com/hurshhazari/Pawmenade/releases/tag/v\(release.version)")!)
        }
    }
}
