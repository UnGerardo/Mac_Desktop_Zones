import SwiftUI

protocol InputMonitorDelegate: AnyObject {
    func didActivateOverlay()
    func didDeactivateOverlay()
    func didMoveMouse(_ point: CGPoint)
}
