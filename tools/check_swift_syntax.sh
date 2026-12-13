#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift --version
find App Integrations/MLX/Sources -name '*.swift' -print0 | xargs -0 swiftc -frontend -parse
swift package --package-path Integrations/MLX --scratch-path /tmp/orbit-mlx-manifest dump-package > /tmp/orbit-mlx-package.json
printf 'Swift grammar and MLX package manifest checked. Apple SDK type checking/MLX compilation were not performed.\n'
