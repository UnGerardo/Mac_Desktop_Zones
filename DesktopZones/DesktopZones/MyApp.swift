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
    let inputMonitor: InputMonitor = InputMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        inputMonitor.start()
    }
}

class InputMonitor {
    private var eventMonitorToken: Any?
    var zoneState: ZoneState = .idle {
        didSet(prevZoneState) {
            if prevZoneState != zoneState {
                print("Changed zone state from \(prevZoneState) to \(zoneState)")
            }
        }
    }
    
    func start() {
        if eventMonitorToken != nil {
            return
        }

        self.eventMonitorToken = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp, .flagsChanged]) { [unowned self] event in
            
            // before handling input events, check for perms, if revoked, don't continue
            // return instead of stop(), so we prevent the menu from needing to call start()
            if !AXIsProcessTrusted() {
                zoneState = .idle
                return
            }
            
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
    
    func stop() {
        if let eventMonitorToken {
            NSEvent.removeMonitor(eventMonitorToken)
        }
        eventMonitorToken = nil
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
        stop()
    }
}

enum ZoneState {
    case idle, ready, active, prevented
}

enum UserInput {
    case leftMouseDown, leftMouseUp, shiftActive, shiftInactive
}
