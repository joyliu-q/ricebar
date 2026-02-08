import SwiftUI
import AppKit

struct StoreButton: View {
    var body: some View {
        Button(action: { openStoreWindow() }) {
            IconView(systemName: "gear")
                .hoverable()
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func openStoreWindow() {
        if let existingWindow = NSApp.windows.first(where: { $0.title == "Customize Menubar" }) {
            existingWindow.makeKeyAndOrderFront(nil)
            return
        }
        
        let screenFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 800, height: 600)
        let windowWidth: CGFloat = 480
        let windowHeight: CGFloat = 540
        let windowX = (screenFrame.width - windowWidth) / 2
        let windowY = (screenFrame.height - windowHeight) / 2
        
        let window = NSPanel(
            contentRect: NSRect(x: windowX, y: windowY, width: windowWidth, height: windowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        window.title = "Customize Menubar"
        window.level = .mainMenu + 1
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.isFloatingPanel = true
        window.isMovableByWindowBackground = true
        window.center()
        
        window.contentView = NSHostingView(rootView: StoreModal(window: window))
        window.makeKeyAndOrderFront(nil)
    }
}
