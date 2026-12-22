import Foundation

public enum DockerDisk {
    public static func url(home: URL) -> URL {
        home.appending(path: "Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw")
    }
}
