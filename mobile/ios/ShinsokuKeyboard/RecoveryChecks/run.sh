#!/bin/sh
# Compiles the keyboard's RecoveryJournal.swift with its checks and runs them on the Mac (kb-inline-01 K4, KB3).
# Seeds: 200 by default; SHINSOKU_RECOVERY_SEEDS=<n> for more.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -O -o "$out/checks" "$here/main.swift" "$kb/RecoveryJournal.swift" "$kb/../Runner/ProfileGroup.swift"
"$out/checks"
