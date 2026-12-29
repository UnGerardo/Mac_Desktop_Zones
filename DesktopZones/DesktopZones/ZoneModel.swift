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
    var zones: [Zone] = []
    var activeZoneId: UUID?
    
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
        self.activeZoneId = nil
    }
    
    func updateActiveZone(_ point: CGPoint) {
        let containingZoneId = zones.first { zone in
            zone.frame.contains(point)
        }?.id
        
        if containingZoneId == activeZoneId {
            return
        }
        
        activeZoneId = containingZoneId
    }
}
