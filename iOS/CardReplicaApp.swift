import SwiftUI

@main
struct CardReplicaApp: App {
    @StateObject private var holderModel: CardHolderViewModel
    private let scanFlow: ScanFlowDependencies

    init() {
        let dependencies = AppDependencies.makeDefault()
        _holderModel = StateObject(wrappedValue: dependencies.makeHolderModel())
        scanFlow = dependencies.scanFlow
    }

    var body: some Scene {
        WindowGroup {
            CardListView(model: holderModel, scanFlow: scanFlow)
        }
    }
}

/// Composition root. Dependencies are constructed explicitly and injected into
/// views; no singletons or global mutable state are introduced.
struct AppDependencies {
    let repository: any CardRepository
    let imageStore: CardImageStore
    let clock: any Clock
    let identifier: any Identifier
    let scanFlow: ScanFlowDependencies

    @MainActor
    func makeHolderModel() -> CardHolderViewModel {
        CardHolderViewModel(repository: repository)
    }

    @MainActor
    static func makeDefault() -> AppDependencies {
        let directory = resolvedStoreDirectory()
        let imageStore = CardImageStore(
            directory: directory.appendingPathComponent("images", isDirectory: true)
        )
        let args = ProcessInfo.processInfo.arguments
        let repository: any CardRepository
        if args.contains("-uiTestEmptyStore") {
            repository = InMemoryCardRepository()
        } else if args.contains("-uiTestSeededCards") {
            repository = InMemoryCardRepository(seed: MockCardFactory.previewCards())
        } else {
            repository = JSONCardRepository(
                fileURL: directory.appendingPathComponent("cards.json"),
                imageStore: imageStore
            )
        }
        let clock: any Clock = SystemClock()
        let identifier: any Identifier = UUIDIdentifier()
        return AppDependencies(
            repository: repository,
            imageStore: imageStore,
            clock: clock,
            identifier: identifier,
            scanFlow: makeScanFlow(
                args: args,
                repository: repository,
                imageStore: imageStore,
                clock: clock,
                identifier: identifier
            )
        )
    }

    /// Launch arguments are parsed here and only here; views and view models
    /// never read `ProcessInfo.arguments`.
    @MainActor
    private static func makeScanFlow(
        args: [String],
        repository: any CardRepository,
        imageStore: CardImageStore,
        clock: any Clock,
        identifier: any Identifier
    ) -> ScanFlowDependencies {
        let camera: any CameraGateway
        if args.contains("-uiTestFakeCamera") {
            camera = StubCameraGateway(access: .authorized, isAvailable: true)
        } else if args.contains("-uiTestCameraDenied") {
            camera = StubCameraGateway(access: .denied, isAvailable: true)
        } else {
            camera = AVFoundationCameraGateway()
        }
        let isImportStubbed = args.contains("-uiTestStubImport")
        let importer: any PhotoImporting = isImportStubbed
            ? StubPhotoImporter()
            : PhotosPickerImporter()

        let detectionStubbed = args.contains("-uiTestDetectedQuad") || args.contains("-uiTestDetectionMiss")
        let detector: any CardDetecting
        if args.contains("-uiTestDetectionMiss") {
            detector = StubCardDetector(quad: nil)
        } else if args.contains("-uiTestDetectedQuad") {
            detector = StubCardDetector(quad: .stubTilted)
        } else {
            detector = VisionCardDetector()
        }
        let corrector: any CardCorrecting = detectionStubbed
            ? StubCardCorrector()
            : VisionCardCorrector()

        let recognizer: any TextRecognizing = detectionStubbed
            ? StubTextRecognizer()
            : VisionTextRecognizer()

        let orientationDetector: any OrientationDetecting
        if args.contains("-uiTestOrientationRotated") {
            orientationDetector = StubOrientationDetector(degrees: 90)
        } else if detectionStubbed {
            orientationDetector = StubOrientationDetector()
        } else {
            orientationDetector = VisionOrientationDetector()
        }

        return ScanFlowDependencies(
            cameraGateway: camera,
            photoImporter: importer,
            isImportStubbed: isImportStubbed,
            detector: detector,
            corrector: corrector,
            recognizer: recognizer,
            orientationDetector: orientationDetector,
            extractor: CardFieldExtractor(),
            repository: repository,
            imageStore: imageStore,
            clock: clock,
            identifier: identifier
        )
    }

    private static func resolvedStoreDirectory() -> URL {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uiTestPersistentStore"),
           let custom = ProcessInfo.processInfo.environment["UITEST_STORE_DIR"] {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("CardReplica", isDirectory: true)
    }
}
