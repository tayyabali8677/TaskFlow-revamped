#!/usr/bin/env python3
"""
Lay the per-screen PNGs rendered by
apps/taskflow/test/screenshots/p16_theme_sheets_test.dart out as contact
sheets, one per theme, brightness and form factor, reduced to 48 colours.

  python3 tool/make_theme_sheets.py RAW_DIR OUT_DIR

RAW_DIR holds one folder per sheet, `<theme>-<light|dark>-<phone|desktop>/`,
each with `NN-<screen>.png` files in sheet order. OUT_DIR gets
`<theme>-<light|dark>-<phone|desktop>.png`. Phone sheets are seven screens
wide, desktop sheets four.
"""

import os
import sys

from PIL import Image

COLUMNS = {"phone": 7, "desktop": 4}
GAP = 6
COLOURS = 48


def sheet(folder, columns):
    names = sorted(n for n in os.listdir(folder) if n.endswith(".png"))
    shots = [Image.open(os.path.join(folder, n)).convert("RGB") for n in names]
    w = max(s.width for s in shots)
    h = max(s.height for s in shots)
    rows = (len(shots) + columns - 1) // columns
    canvas = Image.new(
        "RGB",
        (columns * w + (columns + 1) * GAP, rows * h + (rows + 1) * GAP),
        (128, 128, 128),
    )
    for i, s in enumerate(shots):
        x = GAP + (i % columns) * (w + GAP)
        y = GAP + (i // columns) * (h + GAP)
        canvas.paste(s, (x, y))
    return canvas.quantize(colors=COLOURS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    raw, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for name in sorted(os.listdir(raw)):
        folder = os.path.join(raw, name)
        if not os.path.isdir(folder):
            continue
        form = name.rsplit("-", 1)[1]
        image = sheet(folder, COLUMNS[form])
        target = os.path.join(out, name + ".png")
        image.save(target, optimize=True)
        print(target, os.path.getsize(target))


if __name__ == "__main__":
    main()
