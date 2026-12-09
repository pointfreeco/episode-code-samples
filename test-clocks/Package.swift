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
  targets: [
    .target(
      name: "ControllingTime",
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
