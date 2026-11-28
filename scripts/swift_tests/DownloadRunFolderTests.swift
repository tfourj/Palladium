import XCTest
@testable import Palladium

final class DownloadRunFolderTests: XCTestCase {
    private var rootURL: URL!

    override func setUpWithError() throws {
        rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("DownloadRunFolderTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: rootURL)
    }

    func testSameLinkGivesSameName() {
        let link = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"

        XCTAssertEqual(DownloadRunFolder.name(for: link), DownloadRunFolder.name(for: link))
        XCTAssertEqual(DownloadRunFolder.name(for: link), DownloadRunFolder.name(for: "  \(link)\n"))
    }

    func testDifferentLinksGiveDifferentNames() {
        XCTAssertNotEqual(
            DownloadRunFolder.name(for: "https://example.com/a"),
            DownloadRunFolder.name(for: "https://example.com/b")
        )
    }

    func testNameIsPrefixedUUID() throws {
        let name = DownloadRunFolder.name(for: "https://example.com/video")

        XCTAssertTrue(name.hasPrefix(DownloadRunFolder.namePrefix))
        let uuid = try XCTUnwrap(UUID(uuidString: String(name.dropFirst(DownloadRunFolder.namePrefix.count))))
        XCTAssertEqual(uuid.uuidString.count, 36)
    }

    func testReusedRunKeepsLinkName() {
        let link = "https://example.com/video"

        XCTAssertEqual(DownloadRunFolder.name(for: link, startsFresh: false), DownloadRunFolder.name(for: link))
    }

    func testFreshRunGetsNewNameEachTime() {
        let link = "https://example.com/video"
        let first = DownloadRunFolder.name(for: link, startsFresh: true)
        let second = DownloadRunFolder.name(for: link, startsFresh: true)

        XCTAssertTrue(first.hasPrefix(DownloadRunFolder.namePrefix))
        XCTAssertNotEqual(first, second)
        XCTAssertNotEqual(first, DownloadRunFolder.name(for: link))
    }

    func testRemoveItemsKeepsOnlyNamedFolder() throws {
        let kept = rootURL.appendingPathComponent("run-kept", isDirectory: true)
        let other = rootURL.appendingPathComponent("run-other", isDirectory: true)
        try FileManager.default.createDirectory(at: kept, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        try Data().write(to: kept.appendingPathComponent("video.mp4.part"))
        try Data().write(to: rootURL.appendingPathComponent("loose.txt"))

        let removed = try DownloadRunFolder.removeItems(in: rootURL, except: "run-kept")

        XCTAssertEqual(removed, 2)
        let remaining = try FileManager.default.contentsOfDirectory(atPath: rootURL.path)
        XCTAssertEqual(remaining, ["run-kept"])
        XCTAssertTrue(FileManager.default.fileExists(atPath: kept.appendingPathComponent("video.mp4.part").path))
    }

    func testRemoveItemsWithoutKeptNameClearsEverything() throws {
        try FileManager.default.createDirectory(
            at: rootURL.appendingPathComponent("run-a", isDirectory: true),
            withIntermediateDirectories: true
        )

        XCTAssertEqual(try DownloadRunFolder.removeItems(in: rootURL, except: nil), 1)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: rootURL.path), [])
    }
}
