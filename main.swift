// Record Area: lime lines on any display around the part that OBS records. The lines sit just OUTSIDE that part, so they
// are never in the recording, and clicks go through them. Each display has its own size and position (menu bar icon).
// Model.swift: sizes and arithmetic. Panel.swift: the panel. Build and install: ./build.sh
import SwiftUI

final class App: NSObject, NSApplicationDelegate {
    let store = Store()
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let popover = NSPopover()
    var lines: [NSWindow] = []

    func applicationDidFinishLaunching(_ n: Notification) {
        let host = NSHostingController(rootView: Panel(store: store))
        host.sizingOptions = .preferredContentSize
        popover.contentViewController = host
        popover.behavior = .transient
        popover.appearance = NSAppearance(named: .darkAqua)
        item.button?.target = self
        item.button?.action = #selector(click)
        store.changed = { [weak self] in self?.draw() }
        NotificationCenter.default.addObserver(self, selector: #selector(screens), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        draw()
    }

    /// Opening the app again (Spotlight, Dock) shows the panel.
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { show(); return false }

    @objc func screens() { store.refresh() }
    @objc func click() { popover.isShown ? popover.performClose(nil) : show() }

    func show() {
        guard !popover.isShown, let b = item.button else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func draw() {
        lines.forEach { $0.orderOut(nil) }
        lines = store.displays.flatMap { store.lines($0) }.map { r in
            let w = NSWindow(contentRect: r, styleMask: .borderless, backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.backgroundColor = NSColor(lime)
            w.hasShadow = false
            w.ignoresMouseEvents = true
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            w.setFrame(r, display: true)
            w.orderFrontRegardless()
            return w
        }
        item.button?.image = barIcon(on: !lines.isEmpty)
    }
}

/// The app's icon, simplified for the menu bar: in colour when lines are on the screen, grey when not.
func barIcon(on: Bool) -> NSImage {
    let grey = NSColor(white: 0.55, alpha: 1)
    let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
        NSColor(srgbRed: 0.09, green: 0.10, blue: 0.13, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 1, y: 0, width: 18, height: 18), xRadius: 4.5, yRadius: 4.5).fill()
        NSColor(white: 1, alpha: 0.28).setStroke()
        let edge = NSBezierPath(roundedRect: NSRect(x: 1.25, y: 0.25, width: 17.5, height: 17.5), xRadius: 4.25, yRadius: 4.25)
        edge.lineWidth = 0.5
        edge.stroke()
        (on ? NSColor(lime) : grey).setFill()
        for x in [5.0, 13.5] { NSBezierPath(roundedRect: NSRect(x: x, y: 3, width: 1.5, height: 12), xRadius: 0.75, yRadius: 0.75).fill() }
        (on ? NSColor(srgbRed: 1, green: 0x4D / 255, blue: 0x5E / 255, alpha: 1) : grey).setFill()
        NSBezierPath(ovalIn: NSRect(x: 7.75, y: 6.75, width: 4.5, height: 4.5)).fill()
        return true
    }
    image.accessibilityDescription = on ? "Record Area, lines on" : "Record Area, lines off"
    return image
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
