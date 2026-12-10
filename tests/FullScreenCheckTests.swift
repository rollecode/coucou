import CoreGraphics

@main
enum FullScreenCheckTests {

    static var failures = 0

    static func check(_ label: String, _ got: Bool, _ expected: Bool) {
        print(got == expected ? "  ✓ \(label)" : "  ✗ \(label): got \(got)")
        if got != expected { failures += 1 }
    }

    static func win(_ owner: String, _ rect: CGRect, layer: Int = 0, pid: Int32 = 10, alpha: Double = 1) -> FullScreenCheck.Window {
        .init(pid: pid, layer: layer, bounds: rect, owner: owner, alpha: alpha)
    }

    static func main() {
        let display = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let second = CGRect(x: 1512, y: 0, width: 2560, height: 1440)
        let small = CGRect(x: 100, y: 100, width: 800, height: 600)
        let own: Int32 = 1

        print("Full-screen check")
        check("a display-sized app on top", FullScreenCheck.isFullScreen([win("Safari", display)], display: display, ownPid: own), true)
        check("a normal window on top", FullScreenCheck.isFullScreen([win("Safari", small), win("Game", display, pid: 12)], display: display, ownPid: own), false)
        check("Finder's desktop window", FullScreenCheck.isFullScreen([win("Finder", display)], display: display, ownPid: own), false)
        check("menu bar layer skipped", FullScreenCheck.isFullScreen([win("Menubar", display, layer: 25), win("Game", display)], display: display, ownPid: own), true)
        check("Coucou's own window skipped", FullScreenCheck.isFullScreen([win("Coucou", display, pid: own)], display: display, ownPid: own), false)
        check("full screen on the other display", FullScreenCheck.isFullScreen([win("Game", second)], display: display, ownPid: own), false)
        let toolbar = CGRect(x: 0, y: 0, width: 1512, height: 80)
        check("an invisible toolbar over a full-screen browser", FullScreenCheck.isFullScreen([win("Brave", toolbar, alpha: 0), win("Brave", display)], display: display, ownPid: own), true)
        check("the same app's controls above its video", FullScreenCheck.isFullScreen([win("Brave", toolbar), win("Brave", display)], display: display, ownPid: own), true)
        check("another app's window above the video", FullScreenCheck.isFullScreen([win("Notes", small, pid: 11), win("Brave", display)], display: display, ownPid: own), false)
        check("nothing open", FullScreenCheck.isFullScreen([], display: display, ownPid: own), false)

        if failures > 0 { print("\(failures) failed"); exit(1) }
    }
}
