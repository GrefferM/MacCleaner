import Observation
import SwiftUI

@Observable
final class RowCascade {
    private(set) var visible: [String: Int] = [:]

    @ObservationIgnored private var tasks: [String: Task<Void, Never>] = [:]

    private static let waveLimit = 12

    func run(_ id: String, from: Int, to target: Int, isInstant: Bool) {
        tasks[id]?.cancel()

        guard !isInstant else {
            visible[id] = nil

            return
        }

        visible[id] = from
        tasks[id] = Task { await reveal(id, from: from, to: target) }
    }

    private func reveal(_ id: String, from: Int, to target: Int) async {
        let step = target > from ? 1 : -1
        let interval = step > 0 ? Motion.stagger : Motion.staggerOut
        var count = step < 0 ? min(from, Self.waveLimit) : from

        visible[id] = count

        while count != target {
            try? await Task.sleep(for: interval)

            guard !Task.isCancelled else { return }

            count = step > 0 && count + 1 >= Self.waveLimit ? target : count + step

            withAnimation(Motion.quick) {
                visible[id] = count
            }
        }

        visible[id] = nil
        tasks[id] = nil
    }
}
