import SwiftUI
import AppKit

@main struct MyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        MenuBarExtra("DesktopZones", systemImage: "hammer") {
            StatusMenu()
        }.menuBarExtraStyle(.window)
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var inputMonitor: InputMonitor?

    func applicationDidFinishLaunching(_ notification: Notification) {
        inputMonitor = InputMonitor()
    }
}

class InputMonitor {
    var eventMonitorToken: Any?
    var zoneState: ZoneState = .idle {
        didSet(prevZoneState) {
            print("Changed zone state from \(prevZoneState) to \(zoneState)")
        }
    }
    
    init() {
        self.eventMonitorToken = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .flagsChanged]) { [unowned self] event in
            switch event.type {
            case .leftMouseDown:
                updateState(.leftMouseDown)
            case .leftMouseUp:
                updateState(.leftMouseUp)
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
    
    func updateState(_ userInput: UserInput) {
        switch (zoneState, userInput) {
        case (.idle, .leftMouseDown):
            zoneState = .ready
        case (.idle, .shiftActive):
            zoneState = .prevented
        case (.idle, _):
            break
        case (.ready, .shiftActive):
            zoneState = .active
        case (.ready, .leftMouseUp):
            zoneState = .idle
        case (.ready, _):
            break
        case (.active, .shiftInactive):
            zoneState = .ready
        case (.active, .leftMouseUp):
            zoneState = .prevented
        case (.active, _):
            break
        case (.prevented, .shiftInactive):
            zoneState = .idle
        case (.prevented, _):
            break
        }
    }
    
    deinit {
        if let eventMonitorToken {
            NSEvent.removeMonitor(eventMonitorToken)
        }
    }
}

enum ZoneState {
    case idle, ready, active, prevented
}

enum UserInput {
    case leftMouseDown, leftMouseUp, shiftActive, shiftInactive
}
