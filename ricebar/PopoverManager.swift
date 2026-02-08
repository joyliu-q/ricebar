//
//  PopoverManager.swift
//  ricebar
//
//  Created by Joy Liu on 11/11/24.
//

import AppKit
import SwiftUI
import ObjectiveC

private var keyUpMonitorKey: UInt8 = 0
private var globalKeyDownMonitorKey: UInt8 = 0
private var globalKeyUpMonitorKey: UInt8 = 0

/// Constants (replace with the appropriate real values for your app)
private let RICEBAR_TITLE = "Ricebar"
private let RICEBAR_HEIGHT: CGFloat = 10

// TODO: Properly detect notch width instead of hardcoding:
private let DEFAULT_NOTCH_WIDTH: CGFloat = 210

/// A manager class responsible for showing/hiding a popover-like NSPanel
/// and handling keyboard-based movement (e.g., for Pong).
final class PopoverManager {
    static let shared = PopoverManager()
    
    /// Panel window that simulates the popover
    private(set) var popoverWindow: NSWindow?
    
    /// Pong game window (created once, reused)
    private var pongWindow: NSPanel?
    
    /// Whether an animation (show/hide) is currently in progress
    private var isAnimating = false
    
    /// Tracks the visible state of the popover
    private(set) var isVisible: Bool = false
    
    /// Observation token for window movement notifications
    private var windowObserver: Any?
    
    /// A repeating timer for continuous movement (arrow key "hold-down")
    private var moveTimer: Timer?
    
    /// A local event monitor that listens for keyboard events
    private var keyboardMonitor: Any?
    
    /// Global hotkey monitor (works even when app is unfocused)
    private var globalHotkeyMonitor: Any?
    
    /// The step size for incremental movement. Larger value => faster movement
    private let moveStep: CGFloat = 15.0
    
    /// The default X position on screen (i.e., top-right or near the notch)
    private var originalXPosition: CGFloat?
    
    /// Current direction of movement (-1 for left, 1 for right, 0 for none).
    private var currentDirection: CGFloat = 0
    
    private var localHotkeyMonitor: Any?
    
    private var hotkeySetupAttempted = false
    
    func showPongWindow() {
        if pongWindow == nil {
            let window = NSPanel(
                contentRect: NSScreen.main?.frame ?? .zero,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            window.title = "Pong"
            window.level = .mainMenu + 1
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
            window.isFloatingPanel = true
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: PongView())
            pongWindow = window
        }
        
        pongWindow?.makeKeyAndOrderFront(nil)
        
        if let position = popoverWindow?.frame.midX {
            PongView.updatePaddlePosition(position)
        }
    }
    
    func setupGlobalHotkeyIfNeeded() {
        guard !hotkeySetupAttempted else { return }
        hotkeySetupAttempted = true
        
        if AXIsProcessTrusted() {
            setupHotkeyMonitors()
        } else {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
            AXIsProcessTrustedWithOptions(options)
            
            // Poll for permission grant
            Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
                if AXIsProcessTrusted() {
                    timer.invalidate()
                    self?.setupHotkeyMonitors()
                }
            }
        }
    }
    
    private func setupHotkeyMonitors() {
        guard globalHotkeyMonitor == nil else { return }
        
        globalHotkeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleHotkey(event)
        }
        
        localHotkeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleHotkey(event) == true {
                return nil
            }
            return event
        }
    }
    
    @discardableResult
    private func handleHotkey(_ event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.control) && event.keyCode == 15 {
            toggle()
            return true
        }
        return false
    }

    /// Toggles the popover's visibility.
    /// - Parameter visible: If provided, forces the popover to that visibility state. Otherwise, toggles.
    func toggle(visible: Bool? = nil) {
        guard !isAnimating else { return }
        
        let targetVisible = visible ?? !isVisible
        
        if targetVisible {
            showPopover()
        } else {
            hidePopover()
        }
    }
    
    /// Moves the popover left/right (for Pong).
    /// - Parameter direction: Positive = move right, Negative = move left.
    private func move(direction: CGFloat) {
        guard let window = popoverWindow, let screen = NSScreen.main else { return }
        
        // If Pong window is closed, reset position to original
        let isPongOpen = NSApp.windows.contains(where: { $0.title == "Pong" })
        if !isPongOpen, let original = originalXPosition {
            var frame = window.frame
            frame.origin.x = original
            window.setFrame(frame, display: true)
            return
        }
        
        var frame = window.frame
        frame.origin.x += direction * moveStep
        
        let minX: CGFloat = 0
        let maxX: CGFloat = screen.frame.width - frame.width
        frame.origin.x = max(minX, min(frame.origin.x, maxX))
        
        window.setFrame(frame, display: true)
        PongView.updatePaddlePosition(frame.midX)
    }
    
    /// Moves the popover to a percentage along the screen width (0.0 to 1.0).
    /// - Parameter percentage: 0.0 = left edge, 1.0 = right edge.
    func move(percentage: CGFloat) {
        guard let window = popoverWindow, let screen = NSScreen.main else { return }
        
        var frame = window.frame
        let clampedPercentage = max(0.0, min(percentage, 1.0))
        frame.origin.x = (screen.frame.width - frame.width) * clampedPercentage
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            window.animator().setFrame(frame, display: true)
        }
    }
    
    /// Resets the popover’s position back to the original point near the notch (or top-right).
    func resetPosition() {
        guard let window = popoverWindow, let original = originalXPosition else { return }
        
        var frame = window.frame
        frame.origin.x = original
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            window.animator().setFrame(frame, display: true)
        }
    }
}

// MARK: - Show/Hide
private extension PopoverManager {
    
    func showPopover() {
        guard !isAnimating else { return }
        guard let screenFrame = NSScreen.main?.frame else { return }
        
        // Set up global hotkey on first show
        setupGlobalHotkeyIfNeeded()
        
        // Hardcoded notch width. Replace with real detection if needed.
        let notchWidth = DEFAULT_NOTCH_WIDTH
        let halfScreenWidth = screenFrame.width / 2
        
        let xPosition = screenFrame.midX + notchWidth / 2
        originalXPosition = xPosition
        
        // The width from the screen’s midpoint to the right edge minus half the notch
        let popoverWidth = halfScreenWidth - (notchWidth / 2)
        
        let window = NSPanel(
            contentRect: NSRect(
                x: xPosition,
                y: screenFrame.maxY - RICEBAR_HEIGHT,
                width: popoverWidth,
                height: RICEBAR_HEIGHT
            ),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        window.isReleasedWhenClosed = false
        window.title = RICEBAR_TITLE
        window.level = .mainMenu + 1  // Above regular windows but below status menu
        window.isOpaque = false
        window.backgroundColor = NSColor(deviceRed: 0, green: 0, blue: 0, alpha: 0)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.hasShadow = false
        window.isMovableByWindowBackground = true
        
        window.contentView = NSHostingView(rootView: MenuBarView {
            self.hidePopover()
        })
        
        window.makeKeyAndOrderFront(nil)
        popoverWindow = window
        isVisible = true
        
        // Start show animation
        isAnimating = true
        if let contentView = window.contentView {
            contentView.wantsLayer = true
            contentView.layer?.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            applyRollingAnimation(to: contentView, isShowing: true) {
                self.isAnimating = false
            }
        }
        
        windowObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            guard let windowPosition = self?.popoverWindow?.frame.midX else { return }
            PongView.updatePaddlePosition(windowPosition)
        }
    }
    
    func hidePopover() {
        guard !isAnimating, let popoverWindow = popoverWindow,
              let contentView = popoverWindow.contentView else {
            return
        }
        
        // Stop any movement timer
        stopMoving()
        
        isAnimating = true
        applyRollingAnimation(to: contentView, isShowing: false) {
            popoverWindow.close()
            self.popoverWindow = nil
            self.isAnimating = false
            self.isVisible = false
        }
        
        // Remove observer to prevent memory leaks
        if let observer = windowObserver {
            NotificationCenter.default.removeObserver(observer)
            windowObserver = nil
        }
        
        // Remove keyboard monitoring
        removeKeyboardMonitor()
    }
    
    /// 3D rotation ("rolling") animation around the y-axis.
    /// - Parameters:
    ///   - view: The NSView to animate
    ///   - isShowing: If true, rotates from π to 0; if false, from 0 to π
    ///   - completion: Called after the animation completes
    func applyRollingAnimation(to view: NSView,
                               isShowing: Bool,
                               completion: (() -> Void)? = nil) {
        let animation = CABasicAnimation(keyPath: "transform.rotation.y")
        animation.fromValue = isShowing ? CGFloat.pi : 0
        animation.toValue   = isShowing ? 0 : CGFloat.pi
        animation.duration = 0.5
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.fillMode = .forwards
        animation.isRemovedOnCompletion = false
        
        CATransaction.begin()
        CATransaction.setCompletionBlock {
            completion?()
        }
        view.layer?.add(animation, forKey: "rollAnimation")
        CATransaction.commit()
    }
}

// MARK: - Keyboard Monitoring
extension PopoverManager {
    
    private var keyUpMonitor: Any? {
        get { objc_getAssociatedObject(self, &keyUpMonitorKey) }
        set { objc_setAssociatedObject(self, &keyUpMonitorKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    
    private var globalKeyDownMonitor: Any? {
        get { objc_getAssociatedObject(self, &globalKeyDownMonitorKey) }
        set { objc_setAssociatedObject(self, &globalKeyDownMonitorKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    
    private var globalKeyUpMonitor: Any? {
        get { objc_getAssociatedObject(self, &globalKeyUpMonitorKey) }
        set { objc_setAssociatedObject(self, &globalKeyUpMonitorKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }
    
    /// Sets up keyboard monitors to listen for arrow key presses and
    /// move the popover left/right for Pong.
    func setupKeyboardMonitor() {
        removeKeyboardMonitor()
        
        // Local monitors (when app is active)
        keyboardMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            switch event.keyCode {
            case 123: // Left arrow
                self.startMoving(direction: -1)
                return nil
            case 124: // Right arrow
                self.startMoving(direction: 1)
                return nil
            default:
                return event
            }
        }
        
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            guard let self = self else { return event }
            switch event.keyCode {
            case 123, 124:
                self.stopMoving()
                return nil
            default:
                return event
            }
        }
        
        // Global monitors (when app is not active / panel doesn't have focus)
        globalKeyDownMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return }
            switch event.keyCode {
            case 123: // Left arrow
                self.startMoving(direction: -1)
            case 124: // Right arrow
                self.startMoving(direction: 1)
            default:
                break
            }
        }
        
        globalKeyUpMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyUp) { [weak self] event in
            guard let self = self else { return }
            switch event.keyCode {
            case 123, 124:
                self.stopMoving()
            default:
                break
            }
        }
    }
    
    /// Removes the keyboard monitor and stops any ongoing movement.
    func removeKeyboardMonitor() {
        if let monitor = keyboardMonitor {
            NSEvent.removeMonitor(monitor)
            keyboardMonitor = nil
        }
        if let monitor = keyUpMonitor {
            NSEvent.removeMonitor(monitor)
            keyUpMonitor = nil
        }
        if let monitor = globalKeyDownMonitor {
            NSEvent.removeMonitor(monitor)
            globalKeyDownMonitor = nil
        }
        if let monitor = globalKeyUpMonitor {
            NSEvent.removeMonitor(monitor)
            globalKeyUpMonitor = nil
        }
        stopMoving()
    }
    
    /// Starts the auto-repeat movement timer in a specified direction.
    private func startMoving(direction: CGFloat) {
        currentDirection = direction
        moveTimer?.invalidate()
        
        moveTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0,
                                         repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.move(direction: direction)
        }
    }
    
    /// Stops any ongoing movement by invalidating the timer.
    private func stopMoving() {
        moveTimer?.invalidate()
        moveTimer = nil
        currentDirection = 0
    }
}
