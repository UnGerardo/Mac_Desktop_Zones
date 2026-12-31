import SwiftUI

struct ZoneOverlayView: View {
    let zoneModel: ZoneModel
    var body: some View {
        ZStack {
            ForEach(zoneModel.zones) { zone in
                let isActive = zoneModel.activeZoneIds.contains(zone.id)
                
                Rectangle()
                    .fill(isActive ? Color.red.opacity(0.45) : Color.red.opacity(0.2))
                    .strokeBorder(Color.red, lineWidth: 4)
                    .frame(width: zone.frame.width, height: zone.frame.height)
                    .position(x: zone.frame.midX, y: zone.frame.midY)
            }
        }
    }
}
