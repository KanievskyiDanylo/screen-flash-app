import AppKit
import Carbon

// MARK: - Global Hotkey Handler

private var globalHotKeyHandler: (() -> Void)?

private func hotKeyCallback(
    nextHandler: EventHandlerCallRef?,
    event: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    globalHotKeyHandler?()
    return noErr
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var countdownTimer: Timer?
    private var timeRemaining: TimeInterval = 60.0
    private var isRunning = false
    private var hotKeyRef: EventHotKeyRef?
    private var flashWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupGlobalHotKey()
        updateDisplay()
    }

    func applicationWillTerminate(_ notification: Notification) {
        unregisterHotKey()
    }

    // MARK: - Status Item Setup

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Start/Stop (Cmd+Shift+F)", action: #selector(toggleTimer), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    // MARK: - Global Hotkey

    private func setupGlobalHotKey() {
        globalHotKeyHandler = { [weak self] in
            DispatchQueue.main.async {
                self?.toggleTimer()
            }
        }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyCallback,
            1,
            &eventType,
            nil,
            nil
        )

        // Cmd+Shift+F: keycode 3 is 'F'
        let hotKeyID = EventHotKeyID(signature: OSType(0x4653_4841), id: 1) // "FSHA"
        let modifiers: UInt32 = UInt32(cmdKey | shiftKey)

        RegisterEventHotKey(
            UInt32(kVK_ANSI_F),
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    private func unregisterHotKey() {
        if let hotKeyRef = hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
    }

    // MARK: - Timer Control

    @objc private func toggleTimer() {
        if isRunning {
            stopTimer()
        } else {
            startTimer()
        }
    }

    private func startTimer() {
        isRunning = true
        timeRemaining = 60.0

        countdownTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.timerTick()
        }

        updateDisplay()
    }

    private func stopTimer() {
        isRunning = false
        countdownTimer?.invalidate()
        countdownTimer = nil
        timeRemaining = 60.0
        updateDisplay()
    }

    private func timerTick() {
        timeRemaining -= 0.1

        if timeRemaining <= 0 {
            flashScreen()
            timeRemaining = 60.0
        }

        updateDisplay()
    }

    // MARK: - Display Update

    private func updateDisplay() {
        let seconds = Int(ceil(timeRemaining))
        let minutes = seconds / 60
        let secs = seconds % 60
        let timeString = String(format: "%d:%02d", minutes, secs)

        if isRunning {
            statusItem.button?.title = timeString
        } else {
            statusItem.button?.title = "▶ \(timeString)"
        }
    }

    // MARK: - Flash Effect

    private func flashScreen() {
        guard let screen = NSScreen.main else { return }

        let originalTitle = statusItem.button?.title
        statusItem.button?.title = "⚡"

        flashWindow = NSWindow(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        flashWindow?.level = .screenSaver
        flashWindow?.backgroundColor = .white
        flashWindow?.alphaValue = 0.9
        flashWindow?.ignoresMouseEvents = true
        flashWindow?.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        flashWindow?.makeKeyAndOrderFront(nil)

        // Flash for 150ms
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.flashWindow?.close()
            self?.flashWindow = nil
            self?.statusItem.button?.title = originalTitle ?? "0:30"
        }
    }

    // MARK: - Quit

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Main

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // No dock icon
let delegate = AppDelegate()
app.delegate = delegate
app.run()
