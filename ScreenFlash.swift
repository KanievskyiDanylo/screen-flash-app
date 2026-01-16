import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    var timer: Timer?
    var flashWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("Screen Flash App started. Will flash screen every 2 minutes.")
        print("Press Ctrl+C to quit.")

        // Schedule flash after 2 minutes, repeating
        timer = Timer.scheduledTimer(withTimeInterval: 120, repeats: true) { [weak self] _ in
            self?.flashScreen()
        }
    }

    func flashScreen() {
        print("Flashing screen...")

        // Get the main screen bounds
        guard let screen = NSScreen.main else { return }
        let screenRect = screen.frame

        // Create a fullscreen borderless window
        flashWindow = NSWindow(
            contentRect: screenRect,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        guard let window = flashWindow else { return }

        window.level = .screenSaver
        window.backgroundColor = .white
        window.isOpaque = true
        window.ignoresMouseEvents = true

        // Flash sequence: show and hide multiple times
        var flashCount = 0
        let maxFlashes = 6

        func doFlash() {
            if flashCount >= maxFlashes {
                window.orderOut(nil)
                self.flashWindow = nil
                print("Flash complete.")
                return
            }

            if flashCount % 2 == 0 {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderOut(nil)
            }

            flashCount += 1

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                doFlash()
            }
        }

        doFlash()
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
    }
}

// Main entry point
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
