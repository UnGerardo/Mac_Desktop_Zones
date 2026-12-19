import SwiftUI
import AppKit
import ApplicationServices

@main struct MyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        MenuBarExtra("DesktopZones", systemImage: "hammer") {
            StatusMenu()
        }.menuBarExtraStyle(.window)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let zoneModel: ZoneModel
    let overlay: OverlayPanel
    let inputMonitor: InputMonitor
    
    override init() {
        let visibleFrame = NSScreen.screens[0].visibleFrame
        
        let zoneModel = ZoneModel(visibleFrame.size)
        let overlay = OverlayPanel(zoneModel, visibleFrame)
        let inputMonitor = InputMonitor()
        
        self.zoneModel = zoneModel
        self.overlay = overlay
        self.inputMonitor = inputMonitor
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        inputMonitor.delegate = overlay
        inputMonitor.start()
    }
    
    func applicationDidChangeScreenParameters(_ notification: Notification) {
        let visibleFrame = NSScreen.screens[0].visibleFrame
        
        zoneModel.updateZones(visibleFrame.width, visibleFrame.height)
        overlay.setFrame(visibleFrame, display: true)
    }
}

class InputMonitor {
    private var eventMonitorToken: Any?
    private let screenElement = AXUIElementCreateSystemWide()
    weak var delegate: InputMonitorDelegate?
    var appState: AppState = .noAction {
        didSet(prevAppState) {
            if prevAppState.caseIdentifier != appState.caseIdentifier {
//                print("Changed app state from \(prevAppState) to \(appState)")
                if appState.overlayShown {
                    delegate?.didActivateOverlay()
                }
                if prevAppState.overlayShown {
                    delegate?.didDeactivateOverlay()
                }
            }
        }
    }
    
    func start() {
        guard eventMonitorToken == nil else { return }

        self.eventMonitorToken = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .leftMouseDragged, .flagsChanged]) { [unowned self] event in
            
            switch event.type {
            case .leftMouseDown:
                if !AXIsProcessTrusted() {
                    appState = .noAction
                    return
                }
                
                let window: AXUIElement? = getWindowAtMouseDown(event.cgEvent?.location)
                if let window, let initialPosition = getWindowPosition(window){
                    updateState(.leftMouseDown(window, initialPosition))
                } else {
                    print("No window found.")
                }
            case .leftMouseUp:
                updateState(.leftMouseUp)
            case .leftMouseDragged:
                guard let mousePosition = event.cgEvent?.location else {
                    print("No mouse location data during drag: \(event)")
                    return
                }

                let window = appState.window
                let windowsInitialPosition = appState.windowsInitialPosition
                var windowMoved = false
                
                if let window, let windowsInitialPosition {
                    if let windowsCurrentPosition = getWindowPosition(window), windowsCurrentPosition != windowsInitialPosition {
                        windowMoved = true
                    }
                }
                
                updateState(.mouseDrag(mousePosition, windowMoved))
            case .flagsChanged:
                if event.modifierFlags.contains(.shift) {
                    updateState(.shiftActive)
                } else {
                    updateState(.shiftInactive)
                }
            default:
                return
            }
        }
    }
    
    func stop() {
        if let eventMonitorToken {
            NSEvent.removeMonitor(eventMonitorToken)
        }
        eventMonitorToken = nil
    }
    
    func getWindowAtMouseDown(_ mousePosition: CGPoint?) -> AXUIElement? {
        guard let mousePosition else {
            print("CGEvent at mouse down was nil")
            return nil
        }
        
        var clickedElement: AXUIElement?
        guard AXUIElementCopyElementAtPosition(screenElement, Float(mousePosition.x), Float(mousePosition.y), &clickedElement) == .success, let element = clickedElement else {
            // no window clicked
            print("Failed to get element at mouse")
            return nil
        }
        
        // check if kAXWindowRole itself was clicked, if so, return it
        var elemRole: AnyObject?
        if AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &elemRole) == .success, let role = elemRole as? String, role == kAXWindowRole {
            return element
        }
        
        // get parent window
        var windowAttribute: AnyObject?
        guard AXUIElementCopyAttributeValue(element, kAXWindowAttribute as CFString, &windowAttribute) == .success else {
            print("Failed to copy window attribute value")
            return nil
        }
        
        guard windowAttribute != nil else {
            // no window clicked
            print("Window attribute copy succeeded but window was nil")
            return nil
        }
        
        let windowAttributeTypeId = CFGetTypeID(windowAttribute)
        if windowAttributeTypeId == AXUIElementGetTypeID() {
            let window = windowAttribute as! AXUIElement
            return window
        }
        
        print("Copied window attribute was not of type AXUIElement. TypeID: \(windowAttributeTypeId)")
        return nil
    }
    
    func getWindowPosition(_ window: AXUIElement) -> CGPoint? {
        var positionAttribute: AnyObject?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionAttribute) == .success else {
            print("Failed to copy position attribute value")
            return nil
        }
        
        guard positionAttribute != nil else {
            print("Window position attribute copy succeeded but was nil")
            return nil
        }
        
        let positionAttributeTypeId = CFGetTypeID(positionAttribute)
        guard positionAttributeTypeId == AXValueGetTypeID() else {
            print("Copied window position attribute was not of type AXValue. Type: \(positionAttributeTypeId)")
            return nil
        }
        let axValue = positionAttribute as! AXValue
        
        var point = CGPoint.zero
        let success = AXValueGetValue(axValue, .cgPoint, &point)
        
        if success {
            return point
        }
        
        print("Did not succeed in getting window position value")
        return nil
    }
    
    func snapWindowToZone(_ window: AXUIElement) {
        let activeZone = delegate?.activeZoneFrame()
        
        guard var zonePosition = activeZone?.origin, var zoneSize = activeZone?.size else {
            print("Zone attributes were nil during snap")
            return
        }
        
        guard let positionValue = AXValueCreate(.cgPoint, &zonePosition), let sizeValue = AXValueCreate(.cgSize, &zoneSize) else {
            print("AXValue wrap for zone attributes failed")
            return
        }
        
        // check if the app has AXEnhancedUSerInterface attribute enabled, if so, temporarily disable it to prevent movement and resize animation which could interrupt the movement and resizing
        var pid: pid_t = 0
        let pidGetResult = AXUIElementGetPid(window, &pid)
        if pidGetResult != .success {
            print("Process ID retrieval failed: \(pidGetResult) \(pidGetResult.rawValue)")
            return
        }
        let appElement = AXUIElementCreateApplication(pid)
        
        let enhancedUIStr = "AXEnhancedUserInterface" as CFString
        var wasEnhancedUIEnabled = false
        
        var enhancedUIValue: AnyObject?
        let enhancedUIGetResult = AXUIElementCopyAttributeValue(appElement, enhancedUIStr, &enhancedUIValue)
        if enhancedUIGetResult == .success, let isEnabled = enhancedUIValue as? Bool, isEnabled {
            wasEnhancedUIEnabled = true
            AXUIElementSetAttributeValue(appElement, enhancedUIStr, kCFBooleanFalse)
        } else {
            print("AXEnhancedUserInterface retrieval failed, ignoring attribute. \(enhancedUIGetResult) \(enhancedUIGetResult.rawValue)")
        }
        
        defer {
            if wasEnhancedUIEnabled {
                AXUIElementSetAttributeValue(appElement, enhancedUIStr, kCFBooleanTrue)
            }
        }
        
        let firstSizeSetResult = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        let positionSetResult = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, positionValue)
        let secondSizeSetResult = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        
        if firstSizeSetResult != .success { print("First size set failed: \(firstSizeSetResult) \(firstSizeSetResult.rawValue)") }
        if positionSetResult != .success { print("Position set failed: \(positionSetResult) \(positionSetResult.rawValue)") }
        if secondSizeSetResult != .success { print("Second size set failed: \(secondSizeSetResult) \(secondSizeSetResult.rawValue)") }
    }
    
    func updateState(_ userInput: UserInput) {
        switch (appState, userInput) {
        // cases from .noAction
        case (.noAction, .leftMouseDown(let window, let initialPosition)):
            appState = .windowSelected(window, initialPosition)
        case (.noAction, .shiftActive):
            appState = .readyForWindow
        case (.noAction, _):
            break

        // cases from .windowSelected
        case (.windowSelected, .leftMouseUp):
            appState = .noAction
        case (.windowSelected(let window, let initialPosition), .shiftActive):
            appState = .monitoringWindow(window, initialPosition)
        case (.windowSelected(let window, _), .mouseDrag(let mousePosition, let windowMoved)):
            if windowMoved {
                appState = .windowDraggable(window, mousePosition)
            }
        case (.windowSelected, _):
            break

        // cases from .readyForWindow
        case (.readyForWindow, .leftMouseDown(let window, let initialPosition)):
            appState = .monitoringWindow(window, initialPosition)
        case (.readyForWindow, .shiftInactive):
            appState = .noAction
        case (.readyForWindow, _):
            break

        // cases from .monitoringWindow
        case (.monitoringWindow(let window, _), .mouseDrag(let mousePosition, let windowMoved)):
            if windowMoved {
                delegate?.didMoveMouse(mousePosition)
                appState = .overlayActive(window, mousePosition)
            }
        case (.monitoringWindow, .leftMouseUp):
            appState = .readyForWindow
        case (.monitoringWindow(let window, let initialPosition), .shiftInactive):
            appState = .windowSelected(window, initialPosition)
        case (.monitoringWindow, _):
            break

        // cases from .windowDraggable
        case (.windowDraggable, .leftMouseUp):
            appState = .noAction
        case (.windowDraggable(let window, let mousePosition), .shiftActive):
            appState = .overlayActive(window, mousePosition)
        case (.windowDraggable(let window, _), .mouseDrag(let mousePosition, _)):
            delegate?.didMoveMouse(mousePosition)
            appState = .windowDraggable(window, mousePosition)
        case (.windowDraggable, _):
            break

        // cases from .overlayActive
        case (.overlayActive(let window, _), .leftMouseUp):
            snapWindowToZone(window)
            appState = .readyForWindow
        case (.overlayActive(let window, let mousePosition), .shiftInactive):
            appState = .windowDraggable(window, mousePosition)
        case (.overlayActive(let window, _), .mouseDrag(let mousePosition, _)):
            delegate?.didMoveMouse(mousePosition)
            appState = .overlayActive(window, mousePosition)
        case (.overlayActive, _):
            break
        }
    }
    
    deinit {
        stop()
    }
}

enum AppState {
    case noAction
    case windowSelected(_ window: AXUIElement, _ initialPosition: CGPoint)
    case readyForWindow
    case monitoringWindow(_ window: AXUIElement, _ initialPosition: CGPoint)
    case windowDraggable(_ window: AXUIElement, _ mousePosition: CGPoint)
    case overlayActive(_ window: AXUIElement, _ mousePosition: CGPoint)
    
    var caseIdentifier: String {
        switch self {
        case .noAction: return "noAction"
        case .windowSelected: return "windowSelected"
        case .readyForWindow: return "readyForWindow"
        case .monitoringWindow: return "monitoringWindow"
        case .windowDraggable: return "windowDraggable"
        case .overlayActive: return "overlayActive"
        }
    }
    
    var overlayShown: Bool {
        switch self {
        case .overlayActive:
            return true
        case .noAction, .windowSelected, .readyForWindow, .monitoringWindow, .windowDraggable:
            return false
        }
    }
    
    var window: AXUIElement? {
        switch self {
        case .windowSelected(let window, _), .monitoringWindow(let window, _), .windowDraggable(let window, _), .overlayActive(let window, _):
            return window
        case .noAction, .readyForWindow:
            return nil
        }
    }
    
    var windowsInitialPosition: CGPoint? {
        switch self {
        case .windowSelected(_, let initialPosition), .monitoringWindow(_, let initialPosition):
            return initialPosition
        case .noAction, .readyForWindow, .windowDraggable, .overlayActive:
            return nil
        }
    }
}

enum UserInput {
    case leftMouseDown(_ window: AXUIElement, _ initialPosition: CGPoint)
    case leftMouseUp
    case mouseDrag(_ mousePosition: CGPoint, _ windowMoved: Bool)
    case shiftActive
    case shiftInactive
}
