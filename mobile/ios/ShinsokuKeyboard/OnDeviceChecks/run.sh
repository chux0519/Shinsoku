#!/bin/sh
# K8 host checks: the on-device rules and routes, then (if this Mac has the en-US model) a real recognition of a
# `say` clip at 16 kHz PCM16 through OnDeviceDictationBackend, fed in real time like the keyboard.
# Usage: run.sh            (rules + real en-US check when possible)
#        run.sh --rules    (rules only)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
kb=$(cd "$here/.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "${out:?}"' EXIT
xcrun swiftc -swift-version 5 -target arm64-apple-macos26.0 -o "$out/checks" "$here/main.swift" \
  "$kb/OnDeviceRecognizer.swift" "$kb/OnDeviceDictationBackend.swift" "$kb/KeyboardBackendFactory.swift" \
  "$kb/KeyboardProviderConfig.swift" "$kb/KeychainKeys.swift" "$kb/KeyboardDictationBackend.swift" \
  "$kb/KeyboardRecordGate.swift" "$kb/KeyboardMemory.swift" "$kb/ProviderWire.swift" "$kb/ProviderClients.swift" \
  "$kb/ZhScriptConverter.swift"
if [ "${1:-}" = "--rules" ]; then
  "$out/checks"
  exit
fi
# clip <voice> <locale> <sentence> <expected words or characters>
clip() {
  say -v "$1" -o "$out/clip.aiff" "$3"
  # A voice that is listed but not downloaded writes ~0.01 s of silence: fail loudly instead of "no words".
  [ "$(afinfo "$out/clip.aiff" | awk '/duration/ {print ($3 > 1)}')" = 1 ] || { echo "FAIL voice $1 produced no audio"; exit 1; }
  afconvert -f WAVE -d LEI16@16000 -c 1 "$out/clip.aiff" "$out/clip.wav"
  # The data chunk of the WAV is the PCM16.
  python3 -I - "$out/clip.wav" "$out/clip.pcm" <<'PY'
import struct, sys
b = open(sys.argv[1], 'rb').read()
i = 12
while i + 8 <= len(b):
    cid, size = b[i:i+4], struct.unpack('<I', b[i+4:i+8])[0]
    if cid == b'data':
        open(sys.argv[2], 'wb').write(b[i+8:i+8+size]); break
    i += 8 + size + (size & 1)
PY
  "$out/checks" "$out/clip.pcm" "$2" "$4"
}
clip Samantha en-US "Please send the quarterly report to the design team before Friday afternoon." \
  "please send the quarterly report to the design team before friday afternoon"
clip Tingting zh-CN "我们明天下午三点在会议室讨论新的设计方案。" "我们明天下午三点在会议室讨论新的设计方案"
