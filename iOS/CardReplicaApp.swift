import SwiftUI

@main
struct CardReplicaApp: App {
    @StateObject private var holderModel = AppDependencies.makeHolderModel()

    var body: some Scene {
        WindowGroup {
            CardHolderView(model: holderModel)
        }
    }
}

/// Composition root. W5: the default repository is file-backed; UI tests can
/// inject an in-memory seeded store or a persistent store on a temp directory.
enum AppDependencies {
    private static func resolvedStoreDirectory() -> URL {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uiTestPersistentStore"),
           let custom = ProcessInfo.processInfo.environment["UITEST_STORE_DIR"] {
            return URL(fileURLWithPath: custom, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("CardReplica", isDirectory: true)
    }

    static let imageStore = CardImageStore(
        directory: resolvedStoreDirectory().appendingPathComponent("images", isDirectory: true)
    )

    nonisolated static let repository: any CardRepository = {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uiTestSeededCards") {
            return InMemoryCardRepository(seed: MockCardFactory.previewCards())
        }
        let directory = resolvedStoreDirectory()
        return JSONFileCardRepository(
            fileURL: directory.appendingPathComponent("cards.json"),
            imageStore: CardImageStore(directory: directory.appendingPathComponent("images", isDirectory: true))
        )
    }()

    @MainActor
    static func makeHolderModel() -> CardHolderViewModel {
        CardHolderViewModel(repository: repository)
    }
}
