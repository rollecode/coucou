import AppKit
import Combine

/// Tells whether an app fills the island's display, while `watching` is on.
final class FullScreenWatcher {

    private static let pollInterval: TimeInterval = 1.5

    @Published private(set) var active = false

    private var timer: Timer?
    private var observers: [NSObjectProtocol] = []
    private let screen: () -> NSScreen?

    init(screen: @escaping () -> NSScreen?) {
        self.screen = screen
    }

    var watching = false {
        didSet {
            guard watching != oldValue else { return }
            watching ? start() : stop()
        }
    }

    private func start() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.check()
            })
        }
        // Games and browser videos can fill the display without a Space or app change.
        timer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            self?.check()
        }
        check()
    }

    private func stop() {
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.removeAll()
        timer?.invalidate()
        timer = nil
        if active { active = false }
    }

    private func check() {
        let now = isFullScreen()
        if now != active { active = now }
    }

    private func isFullScreen() -> Bool {
        guard let number = screen()?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return false }

        let windows = list.compactMap { info -> FullScreenCheck.Window? in
            guard let pid = info[kCGWindowOwnerPID as String] as? Int32,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  let dict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict) else { return nil }
            return .init(pid: pid, layer: layer, bounds: bounds,
                         owner: info[kCGWindowOwnerName as String] as? String ?? "",
                         alpha: info[kCGWindowAlpha as String] as? Double ?? 1)
        }
        return FullScreenCheck.isFullScreen(windows, display: CGDisplayBounds(number.uint32Value),
                                            ownPid: ProcessInfo.processInfo.processIdentifier)
    }
}
