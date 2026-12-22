import Core

extension Sequence<Finding> {
    var bulkMarkable: [Finding] {
        let markable = leaves.filter { $0.markObstacle == nil }
        let ordinary = markable.filter { $0.safety != .risky }

        return ordinary.isEmpty ? markable : ordinary
    }
}
