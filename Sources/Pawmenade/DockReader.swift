import AppKit
import PawmenadeCore

/// Reads the Dock's settings, which needs no permission.
enum DockReader {
    enum Side { case left, bottom, right }

    struct Reading {
        let side: Side
        let isHidden: Bool
        let estimate: DockEstimate
    }

    static func read(widthAdjustment: Int) -> Reading {
        let defaults = UserDefaults(suiteName: "com.apple.dock")
        let savedSize = defaults?.double(forKey: "tilesize") ?? 0
        let side: Side
        switch defaults?.string(forKey: "orientation") {
        case "left":  side = .left
        case "right": side = .right
        default:      side = .bottom
        }
        return Reading(
            side: side,
            isHidden: defaults?.bool(forKey: "autohide") ?? false,
            estimate: DockEstimate(iconSize: savedSize > 0 ? savedSize : 48,   // 48 is the macOS default
                                   iconCount: iconCount(defaults),
                                   widthAdjustment: CGFloat(widthAdjustment)))
    }

    private static func iconCount(_ defaults: UserDefaults?) -> Int {
        func tiles(_ key: String) -> [[String: Any]] { defaults?.array(forKey: key) as? [[String: Any]] ?? [] }
        func appID(_ tile: [String: Any]) -> String? {
            (tile["tile-data"] as? [String: Any])?["bundle-identifier"] as? String
        }

        let pinned = tiles("persistent-apps")
        let showsRecents = defaults?.object(forKey: "show-recents") as? Bool ?? true
        let running = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }

        // A set, because an app can be pinned, recent and running but has one icon.
        var apps: Set<String> = ["com.apple.finder"]
        apps.formUnion(pinned.compactMap(appID))
        apps.formUnion(running.compactMap(\.bundleIdentifier))
        if showsRecents { apps.formUnion(tiles("recent-apps").compactMap(appID)) }

        let pinnedWithoutID = pinned.filter { appID($0) == nil }.count   // such as spacers
        let trash = 1
        return apps.count + pinnedWithoutID + tiles("persistent-others").count + trash
    }
}
