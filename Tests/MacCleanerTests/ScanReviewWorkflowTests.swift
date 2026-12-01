import Foundation
import XCTest
@testable import MacCleaner

@MainActor
final class ScanReviewWorkflowTests: XCTestCase {
    func testCancelledScanKeepsPreviousReview() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = try makeModel(in: folder, scanner: WorkflowScanner(items: []))

        model.startScan(at: folder, kind: .duplicates)
        try await waitForScan(model)
        let previousDate = try XCTUnwrap(model.currentResult?.finishedAt)

        model.startScan(at: folder, kind: .junk)
        XCTAssertEqual(model.activeScanSection, .junk)
        model.cancelScan()
        try await waitForScan(model)

        XCTAssertNil(model.activeScanSection)
        XCTAssertEqual(model.progress.stage, "Scan cancelled")
        XCTAssertEqual(model.currentResult?.kind, .duplicates)
        XCTAssertEqual(model.currentResult?.finishedAt, previousDate)
        XCTAssertTrue(model.selectedPaths.isEmpty)
    }

    func testBulkSelectionUsesCurrentSafetyChecks() async throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let eligible = try makeItem("eligible.log", in: folder)
        let changed = try makeItem("changed.log", in: folder)
        let cloud = try makeItem("cloud.log", in: folder, cloudManaged: true)
        let model = try makeModel(in: folder, scanner: WorkflowScanner(items: [eligible, changed, cloud]))

        model.startScan(at: folder, kind: .junk)
        try await waitForScan(model)
        try Data(repeating: 1, count: 1000).write(to: changed.url)
        model.selectAllEligible(from: [eligible, changed, cloud])

        XCTAssertEqual(model.selectedPaths, [eligible.path])
        XCTAssertEqual(try Data(contentsOf: eligible.url), Data([17]))
        XCTAssertEqual(try Data(contentsOf: cloud.url), Data([17]))
    }

    func testFirstScanRequestsSetupForTheSelectedTool() throws {
        let folder = try makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = try makeModel(in: folder, scanner: WorkflowScanner(items: []))

        model.scanDisk(for: .duplicates)
        XCTAssertFalse(model.isScanning)
        XCTAssertEqual(model.scanSetupKind, .duplicates)
        model.clearScanSetupRequest()
        XCTAssertNil(model.scanSetupKind)
    }

    private func makeModel(in folder: URL, scanner: WorkflowScanner) throws -> ScanViewModel {
        let suite = "MacCleanerTests.ReviewWorkflow.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(false, forKey: ActivityStore.recordingPreferenceKey)
        return ScanViewModel(
            scanNoticeStore: ScanAccessAcknowledgementStore(defaults: defaults),
            scanExclusionStore: ScanExclusionStore(defaults: defaults),
            savedScanFolderStore: SavedScanFolderStore(defaults: defaults),
            scanResultStore: ScanResultStore(directoryURL: folder),
            activity: ActivityStore(defaults: defaults),
            scanner: scanner
        )
    }

    private func makeFolder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacCleanerWorkflow-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.resolvingSymlinksInPath()
    }

    private func makeItem(_ name: String, in folder: URL, cloudManaged: Bool = false) throws -> ScanItem {
        let file = folder.appendingPathComponent(name)
        try Data([17]).write(to: file)
        let identity = try XCTUnwrap(SafeFileAccess.identity(at: file.path))
        return ScanItem(
            path: file.path, identity: identity, lastAccessedAt: nil,
            isCloudManaged: cloudManaged, categories: [.cacheCandidate], reasons: [],
            safetyNote: "", confidence: 1, duplicateGroupID: nil, duplicateGroupCount: 0,
            suggestedKeepPath: nil, cacheReviewDetails: nil
        )
    }

    private func waitForScan(_ model: ScanViewModel) async throws {
        for _ in 0..<100 where model.isScanning {
            try await Task.sleep(for: .milliseconds(20))
        }
        XCTAssertFalse(model.isScanning)
    }
}

private struct WorkflowScanner: ScanServicing {
    let items: [ScanItem]

    func scan(
        _ request: ScanRequest,
        progress: @escaping @Sendable (ScanProgress) -> Void
    ) async throws -> ScanResult {
        try Task.checkCancellation()
        return ScanResult(
            kind: request.kind, rootPath: request.root.path, filesVisited: items.count,
            entriesVisited: items.count, entryLimit: 100, bytesVisited: items.reduce(0) { $0 + $1.size },
            skippedItems: 0, skippedLocations: [], cloudFilesNotLocallyAvailable: nil,
            cloudFilesLocallyAvailable: nil, cloudDesktopAccessUnavailable: nil, excludedLocations: [],
            items: items, finishedAt: .now, wasTruncated: false, space: nil,
            duplicateKeepPreference: .oldest
        )
    }
}
