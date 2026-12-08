#!/bin/sh
# zh-hant-01 Z2: compiles ZhScriptConverter.swift (optimised, like the keyboard's Release build) with the checks and
# runs them on the Mac against mobile/assets/zh_hant and the shared fixtures in mobile/test/fixtures/zh_hant:
# parity with OpenCC, the reference pipeline, and the keyboard budget (load ≤ 20 ms, footprint +≤ 2 MB).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
mobile=$(cd "$kb/../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -O -o "$out/checks" "$here/main.swift" "$kb/ZhScriptConverter.swift" "$kb/KeyboardDictationBackend.swift"
"$out/checks" "$mobile/assets/zh_hant" "$mobile/test/fixtures/zh_hant"
