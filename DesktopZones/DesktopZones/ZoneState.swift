import SwiftUI
import Observation

struct Zone: Identifiable {
    let id = UUID()
    let frame: CGRect
}

@Observable
class ZoneState {
    var zones: [Zone] = []
    var activeZoneId: UUID?
    
    init() {
        let screenWidth = Int(NSScreen.screens[0].visibleFrame.width)
        let screenWidthFourth = screenWidth / 4
        let screenHeight = Int(NSScreen.screens[0].visibleFrame.height)
        
        var currentStartingLeft = 0
        for _ in 1...4 {
            let newZone = Zone(
                frame: CGRect(x: currentStartingLeft, y: 0, width: screenWidthFourth, height: screenHeight)
            )
            zones.append(newZone)
            currentStartingLeft += screenWidthFourth
        }
    }
    
    func updateActiveZone(_ point: CGPoint) {
        activeZoneId = zones.first { zone in
            zone.frame.contains(point)
        }?.id
    }
}
