import AppKit
import ServiceManagement

enum LoginLaunch {
    static let configuredKey = "login.configured"

    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    static var isCurrentLaunch: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent

        return event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }

    static func set(_ isOn: Bool) {
        do {
            if isOn {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            AccessActions.openLoginItems()
        }
    }

    static func turnOnOnce(bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        guard bundle.bundleURL.deletingLastPathComponent().path == "/Applications",
            !defaults.bool(forKey: configuredKey)
        else { return }

        try? SMAppService.mainApp.register()
        defaults.set(isOn, forKey: configuredKey)
    }
}
