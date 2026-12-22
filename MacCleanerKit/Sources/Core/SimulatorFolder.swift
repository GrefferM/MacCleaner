import Foundation

public enum SimulatorFolder {
    public static func devices(home: URL) -> URL {
        home.appending(path: "Library/Developer/CoreSimulator/Devices")
    }
}
