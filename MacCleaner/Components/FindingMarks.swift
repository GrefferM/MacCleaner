import Core

struct FindingMarks {
    var marked: Set<Finding.ID> = []
    var runningApps: (Finding) -> [String] = { _ in [] }
    var toggle: (Finding) -> Void = { _ in }
}
