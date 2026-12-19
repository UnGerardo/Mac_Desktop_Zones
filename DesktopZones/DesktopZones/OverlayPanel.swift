import AppKit
import SwiftUI

class OverlayPanel: NSPanel, InputMonitorDelegate {
    let zoneModel: ZoneModel
    
    init(_ zoneModel: ZoneModel, _ visibleFrame: NSRect) {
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
        self.setFrame(visibleFrame, display: true)
        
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
    
    func getPanelOriginCG() -> CGPoint {
        let screenHeight = NSScreen.screens[0].frame.height
        let menuOffset = screenHeight - self.frame.maxY
        
        return CGPoint(x: self.frame.minX, y: menuOffset)
    }
    
    func getActiveZoneInfo() -> (origin: CGPoint, size: CGSize)? {
        let activeZone = zoneModel.zones.first { zone in
            zone.id == zoneModel.activeZoneId
        }
        
        guard let zone = activeZone else {
            print("Active zone was nil during info request")
            return nil
        }
        
        var zoneOrigin = zone.frame.origin
        let zoneSize = zone.frame.size
        
        // translate point to coordinates of the entire screen
        let panelOrigin = getPanelOriginCG()
        zoneOrigin.x += panelOrigin.x
        zoneOrigin.y += panelOrigin.y
        
        return (zoneOrigin, zoneSize)
    }
    
    func applyMousePositionViewOffsets(_ point: CGPoint) -> CGPoint {
        let panelOrigin = getPanelOriginCG()
        // translate point to coordinates of the panel/visibleFrame/safe screen space
        let updatedX = point.x - panelOrigin.x
        let updatedY = point.y - panelOrigin.y
        return CGPoint(x: updatedX, y: updatedY)
    }
}
