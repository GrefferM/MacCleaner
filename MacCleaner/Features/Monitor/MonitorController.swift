import AppKit
import Observation

@Observable
final class MonitorController {
    private(set) var isShown: Bool

    @ObservationIgnored private let load: LoadStore
    @ObservationIgnored private var panel: MonitorPanel?
    @ObservationIgnored private var measuring: Task<Void, Never>?
    @ObservationIgnored private var watching: Task<Void, Never>?
    @ObservationIgnored private var screens: Task<Void, Never>?

    private static let hiddenKey = "monitorIsHidden"

    init(load: LoadStore) {
        self.load = load
        isShown = !UserDefaults.standard.bool(forKey: Self.hiddenKey)
    }

    func start() {
        guard isShown, panel == nil else { return }

        let panel = MonitorPanel(load: load)

        self.panel = panel

        watching = Task { [weak self] in
            let changes = NotificationCenter.default.notifications(
                named: NSWindow.didChangeOcclusionStateNotification,
                object: panel
            )

            for await _ in changes.map({ _ in }) {
                self?.measureWhileVisible()
            }
        }

        screens = Task { [weak self] in
            let changes = NotificationCenter.default.notifications(
                named: NSApplication.didChangeScreenParametersNotification
            )

            for await _ in changes.map({ _ in }) {
                self?.panel?.place()
            }
        }

        panel.orderFrontRegardless()
        measureWhileVisible()
    }

    func toggle() {
        isShown.toggle()
        UserDefaults.standard.set(!isShown, forKey: Self.hiddenKey)

        if isShown {
            start()
        } else {
            stop()
        }
    }

    private func stop() {
        watching?.cancel()
        screens?.cancel()
        measuring?.cancel()
        panel?.close()
        watching = nil
        screens = nil
        measuring = nil
        panel = nil
    }

    private func measureWhileVisible() {
        guard panel?.occlusionState.contains(.visible) == true else {
            measuring?.cancel()
            measuring = nil

            return
        }

        guard measuring == nil else { return }

        measuring = Task { [load] in await load.run() }
    }
}
