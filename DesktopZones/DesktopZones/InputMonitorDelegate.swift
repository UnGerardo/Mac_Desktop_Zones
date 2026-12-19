import CoreGraphics

protocol InputMonitorDelegate: AnyObject {
    func didActivateOverlay()
    func didDeactivateOverlay()
    func didMoveMouse(_ point: CGPoint)
    func activeZoneFrame() -> CGRect?
}
