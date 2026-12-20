#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p bin
swiftc -O -parse-as-library \
  -lsqlite3 \
  -framework AppKit \
  -framework Carbon \
  -framework QuartzCore \
  -framework CoreGraphics \
  -framework ImageIO \
  src/*.swift \
  -o bin/ContextParade
# 兼容旧启动入口（旧自启动项/脚本仍指向 bin/ContextSledHUD）
ln -sfn ContextParade bin/ContextSledHUD
echo "Built: $(pwd)/bin/ContextParade ($(du -h bin/ContextParade | awk '{print $1}'))"
