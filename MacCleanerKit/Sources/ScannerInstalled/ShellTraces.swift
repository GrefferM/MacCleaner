import Core
import Foundation

struct ShellTrace {
    let path: URL
    let file: URL
    let line: Int
}

struct ShellTraces {
    private static let names = [".zshrc", ".zprofile", ".zshenv", ".bash_profile", ".bashrc", ".profile"]
    private static let separators = Set(" \t:=\"'();")

    static func read(files: any FileReading, home: URL) -> [ShellTrace] {
        let homePath = home.path(percentEncoded: false).trimmingSuffix("/")

        return names.map { home.appending(path: $0) }.flatMap { file -> [ShellTrace] in
            let text = (try? files.data(at: file)).flatMap { String(bytes: $0, encoding: .utf8) } ?? ""

            return text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
                .enumerated()
                .flatMap { index, line in
                    paths(in: String(line), homePath: homePath, home: home)
                        .map { ShellTrace(path: $0, file: file, line: index + 1) }
                }
        }
    }

    private static func paths(in line: String, homePath: String, home: URL) -> [URL] {
        guard !line.trimmingCharacters(in: .whitespaces).hasPrefix("#") else { return [] }

        let expanded = line
            .replacing("${HOME}", with: "~")
            .replacing("$HOME", with: "~")
            .replacing(homePath, with: "~")

        return expanded.split(whereSeparator: separators.contains).compactMap { token in
            let path = String(token).trimmingSuffix("/")

            if path.hasPrefix("~/") {
                return home.appending(path: String(path.dropFirst(2)))
            }

            return path.hasPrefix("/") && path.count > 1 ? URL(filePath: path) : nil
        }
    }
}

private extension String {
    func trimmingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) && count > suffix.count ? String(dropLast(suffix.count)) : self
    }
}
