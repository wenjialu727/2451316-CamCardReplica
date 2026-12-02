// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CardCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "CardCore", targets: ["CardCore"]),
        .library(name: "CardVision", targets: ["CardVision"]),
        .executable(name: "CardDatasetEvaluator", targets: ["CardDatasetEvaluator"])
    ],
    targets: [
        .target(
            name: "CardCore",
            path: "Sources/CardCore"
        ),
        .target(
            name: "CardVision",
            dependencies: ["CardCore"],
            path: "Sources/CardVision"
        ),
        .executableTarget(
            name: "CardDatasetEvaluator",
            dependencies: ["CardCore", "CardVision"],
            path: "Sources/CardDatasetEvaluator"
        ),
        .testTarget(
            name: "CardCoreTests",
            dependencies: ["CardCore"],
            path: "Tests/CardCoreTests"
        ),
        .testTarget(
            name: "CardVisionTests",
            dependencies: ["CardVision", "CardCore"],
            path: "Tests/CardVisionTests"
        )
    ]
)
