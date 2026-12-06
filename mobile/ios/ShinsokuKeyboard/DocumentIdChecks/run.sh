#!/usr/bin/env bash
# K5a crash fix: KeyboardDocumentId.read is nil-safe, and the direct read it replaces really traps (Mac Catalyst,
# UIKit's UITextDocumentProxy). Host-only; no simulator.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
bin=$(mktemp -d)
trap 'rm -rf "${bin:?}"' EXIT
sdk=$(xcrun --show-sdk-path --sdk macosx)
xcrun swiftc -target arm64-apple-ios15.0-macabi -sdk "$sdk" -F "$sdk/System/iOSSupport/System/Library/Frameworks" \
  -swift-version 5 -o "$bin/checks" "$here/main.swift" "$kb/KeyboardInsertFlow.swift" "$kb/KeyboardProviderConfig.swift" \
  "$kb/KeychainKeys.swift"
"$bin/checks" safe
status=0
"$bin/checks" direct >/dev/null 2>&1 || status=$?
if [[ $status -eq 133 ]]; then
  echo "DocumentIdChecks direct read traps (SIGTRAP, exit 133) as in the crash report: OK"
else
  echo "DocumentIdChecks: the direct read did not trap (exit $status); UIKit may have changed, re-check the reader"
fi
