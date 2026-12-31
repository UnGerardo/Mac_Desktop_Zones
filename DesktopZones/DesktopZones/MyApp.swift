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
    var appState = AppState(windowStatus: .noWindow, shiftDown: false, cmdDown: false) {
        didSet(prevAppState) {
            if appState.windowStatus.caseIdentifier == "windowDraggable", appState.shiftDown {
                delegate?.didActivateOverlay()
            } else {
                delegate?.didDeactivateOverlay()
            }
            
            if prevAppState.overlayMultiSelect && !appState.overlayMultiSelect {
                delegate?.didDeactivateOverlayMultiSelect()
            }
        }
    }
    
    func start() {
        guard eventMonitorToken == nil else { return }

        self.eventMonitorToken = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .leftMouseDragged, .flagsChanged]) { [unowned self] event in
            
            switch event.type {
            case .leftMouseDown:
                if !AXIsProcessTrusted() {
                    appState.windowStatus = .noWindow
                    return
                }
                
                let window: AXUIElement? = getWindowAtMouseDown(event.cgEvent?.location)
                if let window, let initialPosition = getWindowPosition(window) {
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

                let window = appState.windowStatus.window
                let windowsInitialPosition = appState.windowStatus.initialPosition
                var windowMoved = false
                
                if let window, let windowsInitialPosition {
                    if let windowsCurrentPosition = getWindowPosition(window), windowsCurrentPosition != windowsInitialPosition {
                        windowMoved = true
                    }
                }
                
                updateState(.mouseDrag(mousePosition, windowMoved))
            case .flagsChanged:
                appState.shiftDown = event.modifierFlags.contains(.shift)
                appState.cmdDown = event.modifierFlags.contains(.command)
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
        guard let activeZone = delegate?.activeZoneFrame() else {
            print("Selected zone not retrieved during snap")
            return
        }
        var zoneOrigin = activeZone.origin
        var zoneSize = activeZone.size
        
        guard let positionValue = AXValueCreate(.cgPoint, &zoneOrigin), let sizeValue = AXValueCreate(.cgSize, &zoneSize) else {
            print("AXValue wrap for zone attributes failed")
            return
        }
        
        // check if the app has AXEnhancedUserInterface attribute enabled, if so, temporarily disable it to prevent movement and resize animation which could interrupt the movement and resizing
        var pid: pid_t = 0
        let pidGetResult = AXUIElementGetPid(window, &pid)
        if pidGetResult != .success {
            print("Process ID retrieval failed: \(pidGetResult) \(pidGetResult.rawValue)")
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
        
        // bring window to the front
        AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
        if let app = NSRunningApplication(processIdentifier: pid) {
            app.activate()
        }
    }
    
    func updateState(_ userInput: UserInput) {
        switch (appState.windowStatus, userInput) {
        case (.noWindow, .leftMouseDown(let window, let initialPosition)):
            appState.windowStatus = .windowSelected(window, initialPosition)
        case (.noWindow, _):
            break
            
        case (.windowSelected(let window, _), .mouseDrag(let mousePosition, let windowMoved)):
            if windowMoved {
                delegate?.didMoveMouse(mousePosition, appState.overlayMultiSelect)
                appState.windowStatus = .windowDraggable(window)
            }
        case (.windowSelected, .leftMouseUp):
            appState.windowStatus = .noWindow
        case (.windowSelected, _):
            break
            
        case (.windowDraggable, .mouseDrag(let mousePosition, _)):
            delegate?.didMoveMouse(mousePosition, appState.overlayMultiSelect)
        case (.windowDraggable(let window), .leftMouseUp):
            if appState.shiftDown {
                snapWindowToZone(window)
            }
            appState.windowStatus = .noWindow
        case (.windowDraggable, _):
            break
        }
    }
    
    deinit {
        stop()
    }
}

enum WindowStatus {
    case noWindow
    case windowSelected(_ window: AXUIElement, _ initialPosition: CGPoint)
    case windowDraggable(_ window: AXUIElement)
    
    var caseIdentifier: String {
        switch self {
        case .noWindow: return "noWindow"
        case .windowSelected: return "windowSelected"
        case .windowDraggable: return "windowDraggable"
        }
    }
    
    var window: AXUIElement? {
        switch self {
        case .windowSelected(let window, _), .windowDraggable(let window):
            return window
        case _:
            return nil
        }
    }
    
    var initialPosition: CGPoint? {
        switch self {
        case .windowSelected(_, let initialPosition):
            return initialPosition
        case _:
            return nil
        }
    }
}

struct AppState {
    var windowStatus: WindowStatus
    var shiftDown: Bool
    var cmdDown: Bool
    
    var overlayMultiSelect: Bool {
        return shiftDown && cmdDown
    }
}

enum UserInput {
    case leftMouseDown(_ window: AXUIElement, _ initialPosition: CGPoint)
    case leftMouseUp
    case mouseDrag(_ mousePosition: CGPoint, _ windowMoved: Bool)
}
