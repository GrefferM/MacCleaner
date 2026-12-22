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

    init(scans: ScanStore, cleaner: any Cleaning) {
        self.scans = scans
        self.cleaner = cleaner
    }

    func toggle(_ finding: Finding) async {
        guard case let .agent(service) = finding.service, busy == nil else { return }

        busy = finding.id
        failures[finding.id] = nil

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

        await scans.refresh(finding.scanner)

        busy = nil
    }
}
