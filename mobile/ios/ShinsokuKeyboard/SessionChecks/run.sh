#!/bin/sh
# Compiles the pure in-keyboard dictation files with the checks and runs them on the Mac (kb-inline-01 K1).
# Seeds: 1 / 7 / 42 by default; SHINSOKU_MODEL_SEEDS=3,5 to pick others.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -O -o "$out/checks" "$here/main.swift" "$kb/KeyboardDictationSession.swift" \
  "$kb/KeyboardRecordGate.swift" "$kb/KeyboardMemory.swift" "$kb/PCMResampler.swift" \
  "$kb/KeyboardInsertFlow.swift" "$kb/KeyboardDictationPlan.swift" "$kb/KeyboardDictationBackend.swift" "$kb/KeyboardProviderConfig.swift" "$kb/KeychainKeys.swift" \
  "$kb/KeyboardGlobeRule.swift"
"$out/checks"
