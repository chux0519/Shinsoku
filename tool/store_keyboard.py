#!/usr/bin/env python3
"""App Store screenshots, step 1b (store-110 S1): paste the real keyboard into the keyboard scenes.

  build/venv-store/bin/python tool/store_keyboard.py build/store/raw/<locale>

tool/store_shots.sh runs it after the host render and RenderChecks. For every NN-<scene>-<theme>.json with a
`keyboardSlot` [x, y, w, h] (px), the keyboard render keyboard/NN-<scene>-<theme>.png (the real
KeyboardViewController, Mac Catalyst, 440 × 226 pt @3x) must be exactly w × h; it is pasted into
NN-<scene>-<theme>.png (1320 × 2868, RGB, no alpha). A missing or wrongly sized keyboard is an error.
"""
import json
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit('Pillow missing: python3 -m venv build/venv-store && build/venv-store/bin/pip install pillow, '
             'then run this script with build/venv-store/bin/python')


def main(folder: Path) -> int:
    status = 0
    done = 0
    for meta in sorted(folder.glob('[0-9][0-9]-*.json')):
        slot = json.loads(meta.read_text(encoding='utf-8')).get('keyboardSlot')
        if not slot:
            continue
        host = meta.with_suffix('.png')
        keyboard = folder / 'keyboard' / host.name
        if not keyboard.is_file():
            print(f'FAIL {host.name}: no keyboard render {keyboard}')
            status = 1
            continue
        x, y, w, h = slot
        kb = Image.open(keyboard).convert('RGB')
        if kb.size != (w, h):
            print(f'FAIL {host.name}: keyboard is {kb.size}, slot is {(w, h)}')
            status = 1
            continue
        img = Image.open(host).convert('RGB')
        img.paste(kb, (x, y))
        img.save(host, optimize=True)
        done += 1
    print(f'{folder.name}: keyboard pasted into {done} scene(s)')
    return status


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sys.exit(main(Path(sys.argv[1])))
