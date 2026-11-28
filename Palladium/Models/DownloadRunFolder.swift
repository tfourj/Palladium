import CryptoKit
import Foundation

enum DownloadRunFolder {
    static let namePrefix = "run-"

    /// Folder name derived from the link, so stopping and restarting the same link reuses its partial files.
    static func name(for url: String) -> String {
        let seed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        var bytes = Array(SHA256.hash(data: Data(seed.utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x80
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        let uuid = UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
        return namePrefix + uuid.uuidString
    }

    /// Folder name for a new run, either reused for the link or fresh so nothing from an earlier run is kept.
    static func name(for url: String, startsFresh: Bool) -> String {
        startsFresh ? namePrefix + UUID().uuidString : name(for: url)
    }

    /// Removes every entry in the folder except the one named `keptName`.
    static func removeItems(in directoryURL: URL, except keptName: String?) throws -> Int {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let contents = try fileManager.contentsOfDirectory(at: directoryURL, includingPropertiesForKeys: nil)

        var removed = 0
        for item in contents where item.lastPathComponent != keptName {
            try fileManager.removeItem(at: item)
            removed += 1
        }
        return removed
    }
}
