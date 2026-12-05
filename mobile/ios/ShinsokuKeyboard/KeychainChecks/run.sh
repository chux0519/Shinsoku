#!/bin/sh
# Compiles KeychainKeys.swift with the checks and runs them on the Mac (no keychain access).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -o "$out/checks" "$here/main.swift" "$here/../KeychainKeys.swift"
"$out/checks"
