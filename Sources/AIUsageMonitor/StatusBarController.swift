import AppKit
import SwiftUI
import Combine

@MainActor
final class StatusBarController: NSObject {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    let usageManager: UsageManager
    private var cancellables = Set<AnyCancellable>()
    private var eventMonitor: Any?

    init(usageManager: UsageManager) {
        self.usageManager = usageManager
        statusItem = NSStatusBar.system.statusItem(withLength: 50)
        popover = NSPopover()
        super.init()

        setupPopover()
        setupButton()
        observe()
    }

    deinit {
        if let monitor = eventMonitor { NSEvent.removeMonitor(monitor) }
    }

    // MARK: - Setup

    private func setupPopover() {
        popover.contentSize = NSSize(width: 340, height: 460)
        popover.behavior = .applicationDefined  // we manage dismiss ourselves for better UX
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(manager: usageManager).frame(width: 340)
        )
    }

    private func setupButton() {
        guard let btn = statusItem.button else { return }
        btn.target = self
        btn.action = #selector(handleClick(_:))
        btn.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateImage(progress: 0, isLoading: false)
    }

    private func observe() {
        usageManager.$snapshots
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updateImage(progress: self.usageManager.overallProgress,
                                 isLoading: false)
            }
            .store(in: &cancellables)

        usageManager.$isRefreshing
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                guard let self, loading else { return }
                self.updateImage(progress: self.usageManager.overallProgress, isLoading: true)
            }
            .store(in: &cancellables)
    }

    // MARK: - Image rendering

    private func updateImage(progress: Double, isLoading: Bool) {
        let img = makeProgressBarImage(progress: progress, isLoading: isLoading)
        img.isTemplate = false
        statusItem.button?.image = img
        statusItem.button?.imagePosition = .imageOnly
    }

    // MARK: - Toggle

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        if popover.isShown {
            closePopover()
        } else {
            openPopover(sender)
        }
    }

    private func openPopover(_ button: NSStatusBarButton) {
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()

        // Close on click outside
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePopover()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }
}

// MARK: - Progress bar rendering

private func makeProgressBarImage(progress: Double, isLoading: Bool) -> NSImage {
    let width: CGFloat = 50
    let height: CGFloat = 22
    let barH: CGFloat = 6
    let barY: CGFloat = (height - barH) / 2
    let barX: CGFloat = 3
    let barW: CGFloat = width - 6
    let r: CGFloat = 3

    return NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
        // Track background
        let trackColor: NSColor = .init(white: 0.5, alpha: 0.28)
        trackColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: barX, y: barY, width: barW, height: barH),
                     xRadius: r, yRadius: r).fill()

        if isLoading {
            // Animated-feel: show a semi-transparent pulsing bar in the center
            NSColor(white: 0.6, alpha: 0.45).setFill()
            NSBezierPath(roundedRect: NSRect(x: barX + barW * 0.3, y: barY, width: barW * 0.4, height: barH),
                         xRadius: r, yRadius: r).fill()
            return true
        }

        let p = max(0.005, min(1.0, progress))
        let fillW = barW * CGFloat(p)

        // Color: green (hue 0.35) → yellow (0.15) → red (0.0)
        let hue = CGFloat((1.0 - p) * 0.35)
        let sat: CGFloat = p > 0.7 ? 0.9 : 0.82
        let bri: CGFloat = p > 0.85 ? 1.0 : 0.88
        NSColor(hue: hue, saturation: sat, brightness: bri, alpha: 1.0).setFill()
        NSBezierPath(roundedRect: NSRect(x: barX, y: barY, width: fillW, height: barH),
                     xRadius: r, yRadius: r).fill()

        // Edge highlight (thin white gloss on top half)
        NSColor(white: 1, alpha: 0.18).setFill()
        NSBezierPath(roundedRect: NSRect(x: barX, y: barY + barH / 2, width: fillW, height: barH / 2),
                     xRadius: r, yRadius: r).fill()

        return true
    }
}
