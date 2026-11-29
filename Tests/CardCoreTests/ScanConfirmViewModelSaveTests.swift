import CoreGraphics
import Foundation
import XCTest
@testable import CardCore

/// Peer review A3: a failed image write must never leave a dangling image
/// reference on the saved card, and a failed card write must not report success.
@MainActor
final class ScanConfirmViewModelSaveTests: XCTestCase {

    private func tempDirectory(prefix: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(prefix)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func makeSUT(
        repository: any CardRepository,
        name: String = "王建国",
        company: String = "华诚科技"
    ) -> ScanConfirmViewModel {
        let card = BusinessCard(name: name, company: company)
        let extraction = FieldExtractionResult(
            fields: [],
            card: card,
            unmatchedLines: [],
            warnings: []
        )
        return ScanConfirmViewModel(extraction: extraction, ocr: OcrResult(lines: []), repository: repository)
    }

    /// An image store whose directory path is occupied by a regular file, so
    /// `save` throws before writing anything.
    private func failingImageStore(in dir: URL) throws -> CardImageStore {
        let blocked = dir.appendingPathComponent("blocked-images", isDirectory: true)
        try Data("not a directory".utf8).write(to: blocked)
        return CardImageStore(directory: blocked)
    }

    func testSuccessfulScanSaveStoresBothImageReferences() async throws {
        let dir = try tempDirectory(prefix: "ScanSaveHappy")
        let repository = InMemoryCardRepository()
        let imageStore = CardImageStore(directory: dir.appendingPathComponent("images", isDirectory: true))
        let model = makeSUT(repository: repository)
        let image = CardImageStoreTests.makeTestImage()

        let outcome = await model.saveScan(originalImage: image, correctedImage: image, imageStore: imageStore)

        XCTAssertTrue(outcome.saved)
        XCTAssertNil(outcome.imageWarning)
        let cards = try await repository.fetchAll()
        XCTAssertEqual(cards.count, 1)
        let originalName = try XCTUnwrap(cards.first?.originalImageFileName)
        let processedName = try XCTUnwrap(cards.first?.processedImageFileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: imageStore.url(for: originalName).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: imageStore.url(for: processedName).path))
    }

    func testImageFailureSavesCardWithoutDanglingReference() async throws {
        let dir = try tempDirectory(prefix: "ScanSaveImageFailure")
        let repository = InMemoryCardRepository()
        let imageStore = try failingImageStore(in: dir)
        let model = makeSUT(repository: repository)
        let image = CardImageStoreTests.makeTestImage()

        let outcome = await model.saveScan(originalImage: image, correctedImage: image, imageStore: imageStore)

        XCTAssertTrue(outcome.saved, "card JSON still succeeds when images fail")
        XCTAssertNotNil(outcome.imageWarning, "user must be told the images were dropped")
        let cards = try await repository.fetchAll()
        XCTAssertEqual(cards.count, 1)
        XCTAssertNil(cards.first?.originalImageFileName)
        XCTAssertNil(cards.first?.processedImageFileName)
    }

    func testCardWriteFailureReportsErrorAndRemovesWrittenImages() async throws {
        let dir = try tempDirectory(prefix: "ScanSaveCardFailure")
        let blockedFileURL = dir.appendingPathComponent("cards.json", isDirectory: true)
        try FileManager.default.createDirectory(at: blockedFileURL, withIntermediateDirectories: true)
        let imageStore = CardImageStore(directory: dir.appendingPathComponent("images", isDirectory: true))
        let repository = JSONFileCardRepository(fileURL: blockedFileURL, imageStore: imageStore)
        let model = makeSUT(repository: repository)
        let image = CardImageStoreTests.makeTestImage()

        let outcome = await model.saveScan(originalImage: image, correctedImage: image, imageStore: imageStore)

        XCTAssertFalse(outcome.saved)
        XCTAssertNotNil(model.errorMessage)
        let cards = try await repository.fetchAll()
        XCTAssertTrue(cards.isEmpty)
        let written = try FileManager.default.contentsOfDirectory(atPath: imageStore.directory.path)
        XCTAssertTrue(written.isEmpty, "images written before a failed card write must be cleaned up")
    }

    func testEmptyDraftDoesNotWriteImages() async throws {
        let dir = try tempDirectory(prefix: "ScanSaveEmptyDraft")
        let repository = InMemoryCardRepository()
        let imageStore = CardImageStore(directory: dir.appendingPathComponent("images", isDirectory: true))
        let model = makeSUT(repository: repository, name: "", company: "")
        let image = CardImageStoreTests.makeTestImage()

        let outcome = await model.saveScan(originalImage: image, correctedImage: nil, imageStore: imageStore)

        XCTAssertFalse(outcome.saved)
        XCTAssertNotNil(model.errorMessage)
        XCTAssertFalse(FileManager.default.fileExists(atPath: imageStore.directory.path))
    }
}
