import CoreGraphics

/// Decides from the window list whether an app fills a display: a native full-screen
/// Space, a borderless game or a browser video all leave a normal window the display's size on top.
enum FullScreenCheck {

    struct Window {
        let pid: Int32
        let layer: Int
        let bounds: CGRect
        let owner: String
    }

    /// Apps whose display-sized windows are the desktop itself.
    static let desktopOwners: Set<String> = ["Finder", "Dock", "WindowServer"]

    /// `windows` comes front to back, as CGWindowListCopyWindowInfo lists them.
    static func isFullScreen(_ windows: [Window], display: CGRect, ownPid: Int32) -> Bool {
        let front = windows.first { w in
            w.layer == 0 && w.pid != ownPid && !desktopOwners.contains(w.owner)
                && w.bounds.intersects(display) && w.bounds.width > 1 && w.bounds.height > 1
        }
        guard let front else { return false }
        return front.bounds.contains(display)
    }
}
