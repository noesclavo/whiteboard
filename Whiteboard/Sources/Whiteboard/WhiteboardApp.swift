import SwiftUI
import AppKit

@main
struct WhiteboardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

// MARK: - Resizable panel that doesn't steal focus from other apps

final class WhiteboardPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - App Delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: WhiteboardPanel?
    private var statusItem: NSStatusItem?
    private let canvasState = CanvasState()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupPanel()
        setupMenuBar()
        NSApp.setActivationPolicy(.accessory)
    }

    // MARK: - Panel (resizable annotation window)

    private func setupPanel() {
        let contentView = ContentView(canvas: canvasState)
        let hostingView = NSHostingView(rootView: contentView)

        let panel = WhiteboardPanel(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 520),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        panel.contentView = hostingView
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = false
        panel.titlebarAppearsTransparent = true
        panel.titleVisibility = .hidden
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.minSize = NSSize(width: 320, height: 300)

        // Hide the traffic light buttons
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true

        // Listen for background image drops to resize the panel
        NotificationCenter.default.addObserver(
            forName: .init("WhiteboardResizeForImage"),
            object: nil, queue: .main
        ) { [weak panel] notification in
            guard let size = notification.userInfo?["size"] as? NSSize,
                  let panel else { return }
            // Add space for toolbar (~40) + bottom bar (~34) + dividers
            let totalHeight = size.height + 80
            let totalWidth = max(size.width, 320)
            let origin = panel.frame.origin
            panel.setFrame(
                NSRect(x: origin.x, y: origin.y, width: totalWidth, height: totalHeight),
                display: true, animate: true
            )
        }

        // Restore saved position or anchor below menu bar
        if let x = UserDefaults.standard.object(forKey: "panelX") as? Double,
           let y = UserDefaults.standard.object(forKey: "panelY") as? Double,
           let w = UserDefaults.standard.object(forKey: "panelW") as? Double,
           let h = UserDefaults.standard.object(forKey: "panelH") as? Double {
            panel.setFrame(NSRect(x: x, y: y, width: w, height: h), display: true)
        } else {
            panel.center()
        }

        self.panel = panel

        // Persist position + size on move/resize
        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: panel, queue: .main
        ) { [weak panel] _ in
            Self.persistFrame(panel)
        }
        NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification,
            object: panel, queue: .main
        ) { [weak panel] _ in
            Self.persistFrame(panel)
        }
    }

    private static func persistFrame(_ panel: NSPanel?) {
        guard let frame = panel?.frame else { return }
        UserDefaults.standard.set(frame.origin.x, forKey: "panelX")
        UserDefaults.standard.set(frame.origin.y, forKey: "panelY")
        UserDefaults.standard.set(frame.size.width, forKey: "panelW")
        UserDefaults.standard.set(frame.size.height, forKey: "panelH")
    }

    // MARK: - Menu Bar Icon

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(
                systemSymbolName: "arrow.up.right",
                accessibilityDescription: "Whiteboard"
            )
            button.action = #selector(statusItemClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showStatusMenu()
        } else {
            togglePanel()
        }
    }

    private func showStatusMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit Whiteboard", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        // Clear menu so left-click goes back to toggle
        DispatchQueue.main.async { [weak self] in
            self?.statusItem?.menu = nil
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    @objc private func togglePanel() {
        guard let panel else { return }
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }
}
