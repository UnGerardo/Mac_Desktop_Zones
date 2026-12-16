import ApplicationServices

protocol OverlayDelegate: AnyObject {
    func showOverlay()
    func hideOverlay()
}
