#!/bin/bash
# App Store screenshots, step 1 (release-01 R3): host-render the store scenes for each locale.
#   tool/store_shots.sh [locale,…] [theme,…]     # default: all 10 store locales, light
# One flutter test process per locale (the UI font is loaded once per process). Output:
# build/store/raw/<locale>/NN-<scene>-<theme>.png (+ .json). Then: tool/store_frames.py.
# Scenes and order: CAPTION_SCENES in tool/store_metadata.py (SHINSOKU_STORE_SCENES=a,b overrides).
# Keyboard scenes (store-110 S1): the host render leaves a slot; RenderChecks renders the real keyboard in the
# locale's language (Mac Catalyst, keyboard/NN-<scene>-<theme>.png) and tool/store_keyboard.py pastes it in.
# Needs build/venv-store (Pillow), like tool/store_frames.py.
set -euo pipefail
cd "$(dirname "$0")/.."
ALL="en-US zh-Hans zh-Hant ja ko de-DE fr-FR es-ES pt-BR it"
LOCALES=${1:-}
LOCALES=${LOCALES//,/ }
LOCALES=${LOCALES:-$ALL}
THEMES=${2:-light}
OUT="$PWD/build/store/raw"
mkdir -p "$OUT"
SCENES=${SHINSOKU_STORE_SCENES:-$(python3 -c 'import sys; sys.path.insert(0, "tool"); import store_metadata as m; print(",".join(m.CAPTION_SCENES))')}
PY="$PWD/build/venv-store/bin/python"
KB_BIN="$PWD/build/store/render-bin"
start=$(date +%s)
case ",$SCENES," in
  *,keyboard-*)
    [ -x "$PY" ] || { echo "Pillow venv missing: python3 -m venv build/venv-store && build/venv-store/bin/pip install pillow" >&2; exit 2; }
    nice -n 10 mobile/ios/ShinsokuKeyboard/RenderChecks/run.sh --build "$KB_BIN" >"$OUT/render-build.log" 2>&1 \
      || { echo "RenderChecks build FAILED (see $OUT/render-build.log)" >&2; tail -5 "$OUT/render-build.log" >&2; exit 1; }
    ;;
esac
status=0
for loc in $LOCALES; do
  case " $ALL " in *" $loc "*) ;; *) echo "unknown store locale: $loc" >&2; exit 2 ;; esac
  D="$OUT/$loc"
  if [ -d "$D" ]; then find "$D" -name '*.png' -delete; find "$D" -name '*.json' -delete; fi
  mkdir -p "$D"
  if (cd mobile && SHINSOKU_STORE_SHOTS=1 SHINSOKU_STORE_OUT="$OUT" SHINSOKU_STORE_LOCALE="$loc" \
      SHINSOKU_STORE_THEMES="$THEMES" SHINSOKU_STORE_SCENES="$SCENES" \
      nice -n 10 flutter test --no-pub test/host_review/store_test.dart) \
      >"$D/run.log" 2>&1; then
    if [ -f "$D/keyboard-spec.json" ]; then
      case $loc in en-US) lang=en ;; de-DE|fr-FR|es-ES) lang=${loc%-*} ;; *) lang=$loc ;; esac
      if ! SHINSOKU_RENDER_LANG=$lang SHINSOKU_RENDER_STORE="$D/keyboard-spec.json" nice -n 10 "$KB_BIN/render" \
          >>"$D/run.log" 2>&1 || ! "$PY" tool/store_keyboard.py "$D" >>"$D/run.log" 2>&1; then
        status=1
        echo "$loc: keyboard FAILED (see $D/run.log)" >&2
        grep -E "TRUNCATED|FAIL" "$D/run.log" | sed 's/^/  /' >&2 || true
      fi
    fi
    echo "$loc: $(find "$D" -maxdepth 1 -name '*.png' | wc -l | tr -d ' ') images"
  else
    status=1
    echo "$loc: FAILED (see $D/run.log)" >&2
    tail -5 "$D/run.log" >&2
  fi
  grep "CLIPPED" "$D/run.log" | sed 's/^/  /' || true
done
echo "store renders in $(( $(date +%s) - start ))s -> $OUT"
exit $status
