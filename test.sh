#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$ROOT/.build"
xcrun swiftc -parse-as-library \
    "$ROOT/Sources/Repli/AppSettings.swift" \
    "$ROOT/Sources/Repli/MenuBarState.swift" \
    "$ROOT/Tests/CoreTests.swift" \
    -o "$ROOT/.build/repli-core-tests"
"$ROOT/.build/repli-core-tests"
