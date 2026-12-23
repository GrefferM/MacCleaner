import Core

protocol RunningApps {
    func names(of owner: Owner?) -> [String]
    func quit(_ bundleID: String) async -> Bool
}
