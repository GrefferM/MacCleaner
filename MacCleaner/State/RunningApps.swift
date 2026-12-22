import Core

protocol RunningApps {
    func names(of owner: Owner?) -> [String]
}
