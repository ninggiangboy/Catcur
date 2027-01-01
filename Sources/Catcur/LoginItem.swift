import ServiceManagement

/// Launch at login. The system holds the state, and the user can change it in System Settings.
enum LoginItem {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Catcur: launch at login failed: \(error.localizedDescription)")
        }
        // The user turned it off in System Settings; only they can turn it back on.
        if on && SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
