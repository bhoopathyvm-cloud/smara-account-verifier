#!/usr/bin/env bash
# Runs a freshly built binary on the samples in example/ and checks the
# three exit codes (0 passed, 1 failed, 2 unreadable).
#
#   tool/smoke_test_binary.sh dist/smara-verify-v0.1.0-linux-x64
set -uo pipefail

dir="${1:?usage: tool/smoke_test_binary.sh <unpacked build dir>}"
bin="$dir/smara-verify"
[ -f "$bin.exe" ] && bin="$bin.exe"

expect() {
  local want="$1"; shift
  "$bin" "$@" >/dev/null 2>&1
  local got=$?
  if [ "$got" -ne "$want" ]; then
    echo "smoke test: '$*' exited $got, expected $want" >&2
    exit 1
  fi
}

expect 0 example/sample-books.smara-chain.json
expect 0 example/sample-accountant-export.zip
expect 1 example/sample-books-changed.smara-chain.json
expect 2 README.md
expect 0 --version
"$bin" example/sample-books.smara-chain.json
echo "smoke test passed: $bin"
