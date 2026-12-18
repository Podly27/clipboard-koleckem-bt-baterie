#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
test_binary="$(mktemp -t bt-tests)"
trap 'rm -f "$test_binary"' EXIT
swiftc -module-cache-path "${TMPDIR:-/tmp}/bt-release-cache" UpdateChecker.swift Localization.swift ClipboardHistory.swift SafetyPolicy.swift tests/main.swift -o "$test_binary"
"$test_binary"
