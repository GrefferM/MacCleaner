import ServiceManagement

enum LoginLaunch {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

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
}
