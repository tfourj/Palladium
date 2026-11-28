import XCTest
@testable import Palladium

final class LinkHistoryTests: XCTestCase {
    private func entry(_ url: String, preset: String = "auto_video") -> LinkHistoryEntry {
        LinkHistoryEntry(id: UUID(), url: url, presetRawValue: preset, title: nil, timestamp: Date())
    }

    func testInsertingPutsNewEntryFirstAndReplacesSameLinkAndPreset() {
        let old = entry("https://example.com/a")
        let other = entry("https://example.com/b")
        let new = entry("https://example.com/a")

        let result = LinkHistory.inserting(new, into: [other, old], limit: 10)

        XCTAssertEqual(result.map(\.id), [new.id, other.id])
    }

    func testInsertingKeepsSameLinkWithDifferentPreset() {
        let video = entry("https://example.com/a")
        let audio = entry("https://example.com/a", preset: "audio")

        let result = LinkHistory.inserting(audio, into: [video], limit: 10)

        XCTAssertEqual(result.map(\.id), [audio.id, video.id])
    }

    func testInsertingTrimsToLimit() {
        let entries = (0..<3).map { entry("https://example.com/\($0)") }
        let new = entry("https://example.com/new")

        XCTAssertEqual(LinkHistory.inserting(new, into: entries, limit: 2).map(\.id), [new.id, entries[0].id])
        XCTAssertTrue(LinkHistory.inserting(new, into: entries, limit: 0).isEmpty)
    }

    func testTitlePrefersPlaylistTitle() {
        let title = LinkHistory.title(
            playlistTitle: "  Mix  ",
            downloadedPaths: ["/tmp/Song.mp4"],
            primaryDownloadedPath: nil,
            outputText: "[download] Destination: /tmp/Other.mp4"
        )

        XCTAssertEqual(title, "Mix")
    }

    func testTitleUsesDestinationLineWithoutVideoID() {
        let title = LinkHistory.title(
            downloadedPaths: [],
            primaryDownloadedPath: nil,
            outputText: "[info] x\n[download] Destination: /tmp/run/My Video [abc123].mp4\n"
        )

        XCTAssertEqual(title, "My Video")
    }

    func testTitleFallsBackToDownloadedFile() {
        let title = LinkHistory.title(
            downloadedPaths: ["/tmp/run/clip.mp4"],
            primaryDownloadedPath: nil,
            outputText: ""
        )

        XCTAssertEqual(title, "clip")
    }
}
