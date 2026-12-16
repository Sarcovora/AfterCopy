// swift-tools-version: 5.10
import PackageDescription
let package = Package(name: "AfterCopy", platforms: [.macOS(.v14)], targets: [
    .target(name: "Verification"),
    .executableTarget(name: "AfterCopy", dependencies: ["Verification"]),
    .executableTarget(name: "Checks", dependencies: ["Verification"])
])
