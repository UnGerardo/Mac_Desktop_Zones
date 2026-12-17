import AppKit
import SwiftUI

class OverlayPanel: NSPanel, InputMonitorDelegate {
    let zoneModel: ZoneModel
    
    init(_ zoneModel: ZoneModel) {
        self.zoneModel = zoneModel
        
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
        self.setFrame(NSScreen.screens[0].visibleFrame, display: true)
        
        self.contentView = NSHostingView(rootView: ZoneOverlayView(zoneModel: zoneModel))
    }
    
    func didActivateOverlay() {
        self.orderFrontRegardless()
    }
    
    func didDeactivateOverlay() {
        self.orderOut(nil)
    }
    
    func didMoveMouse(_ point: CGPoint) {
        self.zoneModel.updateActiveZone(applyMousePositionViewOffsets(point))
    }
    
    func applyMousePositionViewOffsets(_ point: CGPoint) -> CGPoint {
        let visibleFrameYOffset = NSScreen.screens[0].visibleFrame.origin.y
        let visibleFrameHeight = NSScreen.screens[0].visibleFrame.height
        let frameHeight = NSScreen.screens[0].frame.height
        
        let menuOffset = frameHeight - (visibleFrameYOffset + visibleFrameHeight)
        let visibleFrameXOffset = NSScreen.screens[0].visibleFrame.origin.x
        
        let updatedX = point.x - visibleFrameXOffset
        let updatedY = point.y - menuOffset
        return CGPoint(x: updatedX, y: updatedY)
    }
}
