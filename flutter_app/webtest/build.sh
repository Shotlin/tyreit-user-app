#!/bin/sh
# Quick web build for tests; prints only problems.
export PATH="/c/Tools/flutter/bin:$PATH"; cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-tree-shake-icons --dart-define=DEMO=true 2>&1 | grep -E "Error|error|lib/|√" | head -30
