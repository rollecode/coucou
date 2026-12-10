#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/coucou-full-screen.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT
swiftc NotchBuddy/Sources/App/FullScreenCheck.swift tests/FullScreenCheckTests.swift -o "$TEST_DIR/full-screen-tests"
"$TEST_DIR/full-screen-tests"
