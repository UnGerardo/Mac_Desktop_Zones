import SwiftUI

struct ZoneOverlayView: View {
    var zoneState: ZoneState
    var body: some View {
        ZStack(alignment: .topLeading) {
            // TODO: needed to fill the entire OverlayPanel, why?
            Color.clear
            
            ForEach(zoneState.zones) { zone in
                let isActive = zoneState.activeZoneId == zone.id
                
                Rectangle()
                    .fill(isActive ? Color.red.opacity(0.45) : Color.red.opacity(0.2))
                    .strokeBorder(Color.red, lineWidth: 4)
                    .position(x: zone.frame.midX, y: zone.frame.midY)
                    .frame(width: zone.frame.width, height: zone.frame.height)
            }
        }
    }
}
