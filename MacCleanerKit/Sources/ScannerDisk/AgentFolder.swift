import Core
import Foundation

struct AgentFolder: Sendable {
    let url: URL
    let name: String

    var key: String { name.lowercased().filter { $0.isLetter || $0.isNumber } }

    init(url: URL) {
        self.url = url
        name = String(url.lastPathComponent.drop { $0 == "." })
    }

    static func tokens(_ name: String) -> Set<String> {
        var words: [String] = []
        var previous: Character?

        for character in name {
            let isWord = character.isLetter || character.isNumber
            let startsWord = previous.map { !$0.isLetter && !$0.isNumber || $0.isLowercase && character.isUppercase }

            if isWord, startsWord ?? true {
                words.append("")
            }

            if isWord {
                words[words.count - 1].append(character)
            }

            previous = character
        }

        return Set(words.map { $0.lowercased() })
    }
}
