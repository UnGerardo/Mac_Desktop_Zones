import Foundation
import Observation
import CoreGraphics

struct Zone: Identifiable {
    let id = UUID()
    let frame: CGRect
    
    var top: Double { self.frame.origin.y }
    var bottom: Double { self.frame.origin.y + self.frame.size.height }
    var left: Double { self.frame.origin.x }
    var right: Double { self.frame.origin.x + self.frame.size.width }
}

@Observable
class ZoneModel {
    var startingZone: Zone?
    var endingZone: Zone?
    var encompassingZone = CGRect()
    var zones: [Zone] = []
    var activeZoneIds: [UUID] = []
    
    init(_ screenSize: CGSize) {
        updateZones(screenSize.width, screenSize.height)
    }
    
    func updateZones(_ screenWidth: CGFloat, _ screenHeight: CGFloat) {
        var newZones: [Zone] = []
        let screenWidthFourth = screenWidth / 4.0
        let screenHeightHalf = screenHeight / 2.0
        
        var currentX: CGFloat = 0
        for _ in 1...4 {
            let newTopZone = Zone(
                frame: CGRect(x: currentX, y: 0, width: screenWidthFourth, height: screenHeightHalf)
            )
            let newBottomZone = Zone(
                frame: CGRect(x: currentX, y: screenHeightHalf, width: screenWidthFourth, height: screenHeightHalf)
            )
            
            newZones.append(newTopZone)
            newZones.append(newBottomZone)
            currentX += screenWidthFourth
        }
        
        self.zones = newZones
        self.activeZoneIds = []
    }
    
    func updateActiveZones(_ point: CGPoint, _ OverlayMultiSelect: Bool) {
        let zoneUnderMouse = zones.first { zone in
            zone.frame.contains(point)
        }
        endingZone = zoneUnderMouse
        // originZone is reset to nil in didDeactivateOverlay
        // update startingZone if cmd is not held and if shift is not held, so when shift is pressed and the overlay shows, startingZone is locked in
        if !OverlayMultiSelect || startingZone == nil {
            startingZone = endingZone
        }
        
        guard let endZone = endingZone, let originZone = startingZone else {
            print("endZone or originZone were nil")
            return
        }
        
        let highestY = min(originZone.top, endZone.top)
        let lowestY = max(originZone.bottom, endZone.bottom)
        let leftMostX = min(originZone.left, endZone.left)
        let rightMostX = max(originZone.right, endZone.right)
        encompassingZone = CGRect(x: leftMostX, y: highestY, width: rightMostX - leftMostX, height: lowestY - highestY)
        
        let allSelectedZones = zones.filter { zone in
            // insetBy() used to shrink contained frame to account for floating point differences
            encompassingZone.contains(zone.frame.insetBy(dx: 0.5, dy: 0.5))
        }
        activeZoneIds = allSelectedZones.map { zone in zone.id }
    }
}
