#!/bin/sh
# Renders the K5a + K5b keyboard scenes on the Mac (Mac Catalyst, real KeyboardViewController; kb-inline-01 K5a).
# Usage: [SHINSOKU_RENDER_LANGS="en de ja …"] RenderChecks/run.sh [out dir]
#   (default build/ui-review/kb-inline-01/round-01/k5b-host; every one-line label that would truncate is printed)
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
# Localized strings for the render binary (Bundle.main = the binary's folder): <lang>.lproj/Localizable.strings.
python3 - "$kb/Localizable.xcstrings" "$bin" <<'PY'
import json, sys, pathlib
doc = json.load(open(sys.argv[1]))
langs = {l for e in doc['strings'].values() for l in e.get('localizations', {})}
def esc(t): return t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
for lang in langs:
    d = pathlib.Path(sys.argv[2]) / f'{lang}.lproj'
    d.mkdir(parents=True, exist_ok=True)
    lines = [f'"{esc(k)}" = "{esc(e["localizations"][lang]["stringUnit"]["value"])}";'
             for k, e in sorted(doc['strings'].items()) if lang in e.get('localizations', {})]
    (d / 'Localizable.strings').write_text('\n'.join(lines) + '\n', encoding='utf-8')
PY
# SHINSOKU_RENDER_LANGS="en de ja" renders each language (non-English into <dest>-<lang>); default English only.
for lang in ${SHINSOKU_RENDER_LANGS:-en}; do
  out=$dest
  [ "$lang" = en ] || out=$dest-$lang
  SHINSOKU_RENDER_LANG=$lang "$bin/render" "$out"
done
