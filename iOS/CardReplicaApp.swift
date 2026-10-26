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

/// Small composition root for the skeleton. The in-memory repository is
/// replaced by a persistent implementation in W5 behind the same protocol.
enum AppDependencies {
    nonisolated static let repository: any CardRepository = {
        let seeded = ProcessInfo.processInfo.arguments.contains("-uiTestSeededCards")
        return InMemoryCardRepository(seed: seeded ? MockCardFactory.previewCards() : [])
    }()

    @MainActor
    static func makeHolderModel() -> CardHolderViewModel {
        CardHolderViewModel(repository: repository)
    }
}
