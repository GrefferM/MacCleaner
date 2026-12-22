import Core

extension Owner {
    static let docker = Owner.apps([Owner.App(name: "Docker", bundleID: "com.docker.docker")])
    static let xcode = Owner.apps([Owner.App(name: "Xcode", bundleID: "com.apple.dt.Xcode")])
}
