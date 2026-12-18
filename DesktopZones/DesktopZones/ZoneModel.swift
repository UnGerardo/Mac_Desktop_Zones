import Foundation
import Observation
import CoreGraphics

struct Zone: Identifiable {
    let id = UUID()
    let frame: CGRect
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
        
        var currentX: CGFloat = 0
        for _ in 1...4 {
            let newZone = Zone(
                frame: CGRect(x: currentX, y: 0, width: screenWidthFourth, height: screenHeight)
            )
            newZones.append(newZone)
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
