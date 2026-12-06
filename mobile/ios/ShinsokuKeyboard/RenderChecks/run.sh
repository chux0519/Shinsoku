#!/bin/sh
# Renders the K5a + K5b keyboard scenes on the Mac (Mac Catalyst, real KeyboardViewController; kb-inline-01 K5a).
# Usage: RenderChecks/run.sh [out dir]   (default build/ui-review/kb-inline-01/round-01/k5b-host)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
root=$(cd "$kb/../../.." && pwd)
dest=${1:-$root/build/ui-review/kb-inline-01/round-01/k5b-host}
bin=$(mktemp -d)
trap 'rm -rf "${bin:?}"' EXIT
sdk=$(xcrun --show-sdk-path --sdk macosx)
# Every keyboard source except the host-only check folders, plus the shared ProfileGroup.
xcrun swiftc -target arm64-apple-ios15.0-macabi -sdk "$sdk" -F "$sdk/System/iOSSupport/System/Library/Frameworks" \
  -D SHINSOKU_HOST_RENDER -swift-version 5 -o "$bin/render" "$here/main.swift" \
  $(ls "$kb"/*.swift) "$kb/../Runner/ProfileGroup.swift"
"$bin/render" "$dest"
