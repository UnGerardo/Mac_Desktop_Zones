import AppKit
import SwiftUI

class OverlayPanel: NSPanel, InputMonitorDelegate {
    weak var zoneState: ZoneState?
    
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
        self.setFrame(NSScreen.screens[0].visibleFrame, display: true)
    }
    
    func didActivateOverlay() {
        self.orderFrontRegardless()
    }
    
    func didDeactivateOverlay() {
        self.orderOut(nil)
    }
    
    func didMoveMouse(_ point: CGPoint) {
        self.zoneState?.updateActiveZone(convertCGCoordToPanelCoord(point))
    }
    
    func convertCGCoordToPanelCoord(_ point: CGPoint) -> CGPoint {
        let screenFrameHeight = NSScreen.screens[0].frame.maxY
        let dockOffset = NSScreen.screens[0].visibleFrame.origin.y
        
        // use screenFrameHeight since it already takes into account menuOffset
        // need to offset dock since the method used in ZoneState uses 'frame'
        let updatedY = screenFrameHeight - point.y - dockOffset
        return CGPoint(x: point.x, y: updatedY)
    }
}
