import SwiftUI

@main
struct CardReplicaApp: App {
    @StateObject private var holderModel: CardHolderViewModel

    init() {
        let dependencies = AppDependencies.makeDefault()
        _holderModel = StateObject(wrappedValue: dependencies.makeHolderModel())
    }

    var body: some Scene {
        WindowGroup {
            CardListView(model: holderModel)
        }
    }
}

/// Composition root. Dependencies are constructed explicitly and injected into
/// view models; no singletons or global mutable state are introduced.
struct AppDependencies {
    let repository: any CardRepository
    let imageStore: CardImageStore
    let clock: any Clock
    let identifier: any Identifier

    @MainActor
    func makeHolderModel() -> CardHolderViewModel {
        CardHolderViewModel(repository: repository)
    }

    static func makeDefault() -> AppDependencies {
        let directory = resolvedStoreDirectory()
        let imageStore = CardImageStore(
            directory: directory.appendingPathComponent("images", isDirectory: true)
        )
        let repository: any CardRepository
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uiTestSeededCards") {
            repository = InMemoryCardRepository(seed: MockCardFactory.previewCards())
        } else {
            repository = JSONCardRepository(
                fileURL: directory.appendingPathComponent("cards.json"),
                imageStore: imageStore
            )
        }
        return AppDependencies(
            repository: repository,
            imageStore: imageStore,
            clock: SystemClock(),
            identifier: UUIDIdentifier()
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
