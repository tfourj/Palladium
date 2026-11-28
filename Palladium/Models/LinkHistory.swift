import Foundation

struct LinkHistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let url: String
    let presetRawValue: String
    let title: String?
    let timestamp: Date

    var preset: DownloadPreset {
        DownloadPreset(rawValue: presetRawValue) ?? .autoVideo
    }
}

extension Notification.Name {
    /// Posted when link history was saved outside the app UI, so the open app reloads it.
    static let linkHistoryDidChange = Notification.Name("palladium.linkHistoryDidChange")
}

/// Builds and orders link history entries, shared by the app UI and downloads that run without it.
enum LinkHistory {
    /// Puts `entry` first, replacing an older entry for the same link and preset, and keeps at most `limit` entries.
    static func inserting(
        _ entry: LinkHistoryEntry,
        into entries: [LinkHistoryEntry],
        limit: Int
    ) -> [LinkHistoryEntry] {
        var updated = entries.filter { $0.url != entry.url || $0.presetRawValue != entry.presetRawValue }
        updated.insert(entry, at: 0)
        return Array(updated.prefix(max(0, limit)))
    }

    /// A title for a download, from the playlist name, the yt-dlp destination line, or a downloaded file name.
    static func title(
        playlistTitle: String? = nil,
        downloadedPaths: [String],
        primaryDownloadedPath: String?,
        outputText: String
    ) -> String? {
        if let playlistTitle = playlistTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
           !playlistTitle.isEmpty {
            return playlistTitle
        }

        if let playlistTitle = outputText.components(separatedBy: .newlines)
            .compactMap({ line -> String? in
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                if trimmed.hasPrefix("[download] Downloading playlist: ") {
                    return trimmed.replacingOccurrences(of: "[download] Downloading playlist: ", with: "")
                }
                if trimmed.hasPrefix("[youtube:tab] Downloading playlist ") {
                    return trimmed.replacingOccurrences(of: "[youtube:tab] Downloading playlist ", with: "")
                }
                return nil
            })
            .last?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !playlistTitle.isEmpty {
            return playlistTitle
        }

        if let destinationMatch = outputText.components(separatedBy: .newlines)
            .reversed()
            .first(where: { $0.hasPrefix("[download] Destination: ") }) {
            let pathText = destinationMatch.replacingOccurrences(of: "[download] Destination: ", with: "")
            if let parsed = title(fromPath: pathText) {
                return parsed
            }
        }

        if let primaryDownloadedPath,
           let title = title(fromPath: primaryDownloadedPath) {
            return title
        }

        return downloadedPaths.lazy.compactMap(title(fromPath:)).first
    }

    private static func title(fromPath path: String) -> String? {
        let fileName = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        guard !fileName.isEmpty else { return nil }
        let cleaned = fileName.replacingOccurrences(
            of: #"\s\[[^\]]+\]$"#,
            with: "",
            options: .regularExpression
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }
}
