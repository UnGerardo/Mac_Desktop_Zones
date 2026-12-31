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
        zoneModel.startingZone = nil
    }
    
    func didMoveMouse(_ point: CGPoint, _ OverlayMultiSelect: Bool) {
        self.zoneModel.updateActiveZones(applyMousePositionViewOffsets(point), OverlayMultiSelect)
    }
    
    func didDeactivateOverlayMultiSelect() {
        guard let currentZone = self.zoneModel.endingZone else {
            return
        }
        let pointInCurrentZone = currentZone.frame.origin
        self.zoneModel.updateActiveZones(pointInCurrentZone, false)
    }
    
    func panelOriginCG() -> CGPoint {
        let screenHeight = NSScreen.screens[0].frame.height
        let safeTop = screenHeight - self.frame.maxY
        
        return CGPoint(x: self.frame.minX, y: safeTop)
    }
    
    func activeZoneFrame() -> CGRect? {
        let activeZone = zoneModel.encompassingZone
        
        var offsetZoneOrigin = activeZone.origin
        let panelOrigin = panelOriginCG()
        // translate point to coordinates of the entire screen
        offsetZoneOrigin.x += panelOrigin.x
        offsetZoneOrigin.y += panelOrigin.y
        
        return CGRect(origin: offsetZoneOrigin, size: activeZone.size)
    }
    
    func applyMousePositionViewOffsets(_ point: CGPoint) -> CGPoint {
        let panelOrigin = panelOriginCG()
        // translate point to coordinates of the panel/visibleFrame/safe screen space
        let updatedX = point.x - panelOrigin.x
        let updatedY = point.y - panelOrigin.y
        return CGPoint(x: updatedX, y: updatedY)
    }
}
