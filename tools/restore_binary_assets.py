#!/usr/bin/env python3
"""Restore binary assets (font + sounds) from their base64 copies.

The GitHub snapshot push used for this project carries UTF-8 text only,
so the binary assets are also stored encoded under assets_encoded/.
Run this once after cloning if the .ttf/.wav files are missing:

    python3 tools/restore_binary_assets.py
"""

import base64
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ENCODED = ROOT / "assets_encoded"


def main() -> int:
    if not ENCODED.is_dir():
        print("assets_encoded/ not found; nothing to restore.")
        return 1
    restored = 0
    for encoded in sorted(ENCODED.rglob("*.b64")):
        relative = encoded.relative_to(ENCODED)
        target = ROOT / str(relative)[: -len(".b64")]
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(base64.b64decode(encoded.read_text()))
        print(f"restored {target.relative_to(ROOT)}")
        restored += 1
    print(f"done: {restored} file(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
