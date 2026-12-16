import SwiftUI

struct ZoneOverlayView: View {
    var body: some View {
        Rectangle()
            .fill(Color.red.opacity(0.2))
            .strokeBorder(Color.red, lineWidth: 4)    }
}
