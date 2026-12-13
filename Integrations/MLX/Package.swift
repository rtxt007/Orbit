// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "OrbitMLX",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "OrbitMLX", targets: ["OrbitMLX"])],
    dependencies: [
        .package(name: "OrbitCore", path: "../.."),
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", revision: "191bdfa76336a5103bc5e8d8687f03ba57cc4532", traits: []),
        .package(url: "https://github.com/ml-explore/mlx-swift", exact: "0.33.1"),
        .package(url: "https://github.com/huggingface/swift-transformers", revision: "bd29696aa427a913812c7ef5cb03874633b04bfa")
    ],
    targets: [.target(name: "OrbitMLX", dependencies: [
        .product(name: "OrbitCore", package: "OrbitCore"),
        .product(name: "MLX", package: "mlx-swift"),
        .product(name: "MLXVLM", package: "mlx-swift-lm"),
        .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
        .product(name: "MLXHuggingFace", package: "mlx-swift-lm"),
        .product(name: "Tokenizers", package: "swift-transformers")
    ])],
    swiftLanguageModes: [.v5]
)
