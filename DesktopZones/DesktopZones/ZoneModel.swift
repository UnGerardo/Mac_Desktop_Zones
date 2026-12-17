import SwiftUI
import Observation

struct Zone: Identifiable {
    let id = UUID()
    let frame: CGRect
}

@Observable
class ZoneModel {
    var zones: [Zone] = []
    var activeZoneId: UUID?
    
    init() {
        let screenWidth = NSScreen.screens[0].visibleFrame.width
        let screenWidthFourth: CGFloat = screenWidth / 4.0
        let screenHeight = NSScreen.screens[0].visibleFrame.height
        
        var currentStartingLeft: CGFloat = 0
        for _ in 1...4 {
            let newZone = Zone(
                frame: CGRect(x: currentStartingLeft, y: 0, width: screenWidthFourth, height: screenHeight)
            )
            zones.append(newZone)
            currentStartingLeft += screenWidthFourth
        }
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
