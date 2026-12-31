import CoreGraphics

protocol InputMonitorDelegate: AnyObject {
    func didActivateOverlay()
    func didDeactivateOverlay()
    func didMoveMouse(_ point: CGPoint, _ OverlayMultiSelect: Bool)
    func didDeactivateOverlayMultiSelect()
    func activeZoneFrame() -> CGRect?
}
