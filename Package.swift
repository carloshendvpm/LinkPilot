// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LinkPilot",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "LinkPilot", targets: ["LinkPilot"])],
    targets: [
        .target(name: "LinkPilotCore"),
        .executableTarget(name: "LinkPilot", dependencies: ["LinkPilotCore"]),
        .executableTarget(name: "LinkPilotChecks", dependencies: ["LinkPilotCore"], path: "Tests/LinkPilotCoreTests")
    ],
    swiftLanguageModes: [.v5]
)
