import AppKit

enum AccessActions {
    private static let privacySettings = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    )

    static func openPrivacySettings() {
        guard let url = privacySettings else { return }

        NSWorkspace.shared.open(url)
    }

    static func relaunch() async {
        let configuration = NSWorkspace.OpenConfiguration()

        configuration.createsNewApplicationInstance = true
        _ = try? await NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
        NSApp.terminate(nil)
    }
}
