// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "BakiCore",
  platforms: [.macOS(.v13), .iOS(.v16)],
  products: [.library(name: "BakiCore", targets: ["BakiCore"])],
  targets: [
    .target(name: "BakiCore"),
    .testTarget(name: "BakiCoreTests", dependencies: ["BakiCore"]),
  ]
)
