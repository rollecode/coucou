import CoreGraphics

/// Decides from the window list whether an app fills a display: a native full-screen
/// Space, a borderless game or a browser video all leave a normal window the display's size on top.
enum FullScreenCheck {

    struct Window {
        let pid: Int32
        let layer: Int
        let bounds: CGRect
        let owner: String
        var alpha: Double = 1
    }

    /// Apps whose display-sized windows are the desktop itself.
    static let desktopOwners: Set<String> = ["Finder", "Dock", "WindowServer"]

    /// `windows` comes front to back, as CGWindowListCopyWindowInfo lists them. The app's own
    /// smaller windows (controls, popups) may sit above its full-screen one; another app's may not.
    static func isFullScreen(_ windows: [Window], display: CGRect, ownPid: Int32) -> Bool {
        let visible = windows.filter { w in
            w.layer == 0 && w.alpha > 0 && w.pid != ownPid && !desktopOwners.contains(w.owner)
                && w.bounds.intersects(display) && w.bounds.width > 1 && w.bounds.height > 1
        }
        guard let index = visible.firstIndex(where: { $0.bounds.contains(display) }) else { return false }

        let pid = visible[index].pid
        return visible[..<index].allSatisfy { $0.pid == pid }
    }
}
