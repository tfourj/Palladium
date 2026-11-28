//
//  ContentView+History.swift
//  Palladium
//

import UIKit

extension ContentView {
    func handleHistoryEntrySelection(_ entry: LinkHistoryEntry) {
        selectedTab = .download
        urlText = entry.url
        selectedPreset = entry.preset
    }

    func removeHistoryEntry(_ entry: LinkHistoryEntry) {
        linkHistoryEntries.removeAll { $0.id == entry.id }
        persistLinkHistoryEntries()
    }

    func copyHistoryLink(_ url: String) {
        UIPasteboard.general.string = url
        appendConsoleText("[palladium] copied history link\n")
    }

    func addLinkHistoryEntry(
        url: String,
        presetRawValue: String,
        playlistTitle: String? = nil,
        downloadedPaths: [String] = [],
        primaryDownloadedPath: String? = nil,
        outputText: String = ""
    ) {
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else { return }
        let title = LinkHistory.title(
            playlistTitle: playlistTitle,
            downloadedPaths: downloadedPaths,
            primaryDownloadedPath: primaryDownloadedPath,
            outputText: outputText
        )
        let entry = LinkHistoryEntry(
            id: UUID(),
            url: trimmedURL,
            presetRawValue: presetRawValue,
            title: title,
            timestamp: Date()
        )

        linkHistoryEntries = LinkHistory.inserting(entry, into: linkHistoryEntries, limit: clampedLinkHistoryLimit)
        persistLinkHistoryEntries()
    }

    var clampedLinkHistoryLimit: Int {
        max(0, min(linkHistoryLimit, Self.maxLinkHistoryLimit))
    }

    func trimLinkHistoryEntriesIfNeeded() {
        if linkHistoryEntries.count > clampedLinkHistoryLimit {
            linkHistoryEntries = Array(linkHistoryEntries.prefix(clampedLinkHistoryLimit))
        }
    }

    func persistLinkHistoryEntries() {
        Self.saveLinkHistoryEntries(linkHistoryEntries)
    }

    static func saveLinkHistoryEntries(_ entries: [LinkHistoryEntry]) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(data, forKey: linkHistoryEntriesDefaultsKey)
    }
}
