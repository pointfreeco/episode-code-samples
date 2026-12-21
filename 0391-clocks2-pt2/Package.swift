// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ControllingTime",
  platforms: [.iOS(.v26), .macOS(.v26)],
  products: [
    .library(
      name: "ControllingTime",
      targets: ["ControllingTime"]
    )
  ],
  dependencies: [
    .package(url: "https://github.com/pointfreeco/swift-clocks", from: "1.0.0")
  ],
  targets: [
    .target(
      name: "ControllingTime",
      dependencies: [
        .product(name: "Clocks", package: "swift-clocks")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ],
    ),
    .testTarget(
      name: "ControllingTimeTests",
      dependencies: ["ControllingTime"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ],
    ),
  ]
)
