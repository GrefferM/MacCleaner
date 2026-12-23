import Cleanup
import Core
import Foundation
import Observation

@Observable
final class ServiceStore {
    private(set) var busy: Finding.ID?
    private(set) var failures: [Finding.ID: String] = [:]

    @ObservationIgnored private let scans: ScanStore
    @ObservationIgnored private let cleaner: any Cleaning
    @ObservationIgnored private let apps: any RunningApps

    init(scans: ScanStore, cleaner: any Cleaning, apps: any RunningApps) {
        self.scans = scans
        self.cleaner = cleaner
        self.apps = apps
    }

    func toggle(_ finding: Finding) async {
        guard busy == nil else { return }

        busy = finding.id
        failures[finding.id] = nil

        switch finding.service {
        case let .agent(service): await toggle(service, of: finding)
        case let .app(bundleID): await quit(bundleID, of: finding)
        case .daemon, .loginItem, nil: break
        }

        await scans.refresh(finding.scanner)

        busy = nil
    }

    private func quit(_ bundleID: String, of finding: Finding) async {
        guard await !apps.quit(bundleID) else { return }

        failures[finding.id] = String(localized: .serviceQuitRemains)
    }

    private func toggle(_ service: LaunchService, of finding: Finding) async {
        do {
            if finding.state == .disabled {
                try await cleaner.enable(service)
            } else if case let .failed(obstacle) = try await cleaner.disable(finding).state {
                throw obstacle
            }
        } catch let obstacle as CleanupObstacle {
            failures[finding.id] = String(localized: obstacle.text)
        } catch {
            failures[finding.id] = error.localizedDescription
        }
    }
}
