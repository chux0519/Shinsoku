#!/bin/sh
# Compiles the keyboard's provider clients with the checks and runs them on the Mac against the shared fixtures
# in mobile/test/fixtures/{providers,streaming} (no network, no keychain).
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
fixtures=$(cd "$kb/../../test/fixtures" && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -o "$out/checks" "$here/main.swift" "$kb/ProviderWire.swift" "$kb/ProviderClients.swift" \
  "$kb/KeyboardProviderConfig.swift" "$kb/KeychainKeys.swift" "$kb/KeyboardDictationBackend.swift" \
  "$kb/KeyboardRecordGate.swift" "$kb/KeyboardMemory.swift" "$kb/ZhScriptConverter.swift"
"$out/checks" "$fixtures"
