import AppKit
import SwiftUI

class OverlayPanel: NSPanel {
    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        self.ignoresMouseEvents = true
        self.isOpaque = false
        self.backgroundColor = .clear
        // TODO: will want the overlay to be above all windows except the selected one
        self.level = .floating
        // TODO: think about how it will work on multiple monitors
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        if let screenFrame = NSScreen.main?.visibleFrame {
            self.setFrame(screenFrame, display: true)
        }
        
        let hostingView = NSHostingView(rootView: ZoneOverlayView())
        self.contentView = hostingView
    }
    
    func show() {
        self.orderFrontRegardless()
    }
    
    func hide() {
        self.orderOut(nil)
    }
}
