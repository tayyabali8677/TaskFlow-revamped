#!/usr/bin/env python3
"""
Lay the PNGs rendered by apps/taskflow/test/screenshots/p17_ui_audit_test.dart
out as labelled contact sheets for review.

  python3 tool/make_audit_sheets.py RUN_DIR OUT_DIR [--cols N] [--rows N] [--scale S]

RUN_DIR holds `NNN-<screen>.png` files (one run folder). OUT_DIR gets
`<run>-NN.png` sheets, each `cols` x `rows` screens with the screen name
above every shot. Defaults suit a phone run (4 x 2 at 0.9); use
`--cols 2 --rows 3 --scale 0.5` for desktop.
"""

import argparse
import os

from PIL import Image, ImageDraw


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("run")
    ap.add_argument("out")
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--rows", type=int, default=2)
    ap.add_argument("--scale", type=float, default=0.9)
    ap.add_argument("--inset", type=int, default=0,
                    help="paint a red system bar of this height on every shot")
    a = ap.parse_args()
    names = sorted(n for n in os.listdir(a.run) if n.endswith(".png"))
    os.makedirs(a.out, exist_ok=True)
    per = a.cols * a.rows
    label_h, gap = 18, 6
    base = os.path.basename(os.path.normpath(a.run))
    for page in range((len(names) + per - 1) // per):
        chunk = names[page * per:(page + 1) * per]
        shots = [Image.open(os.path.join(a.run, n)).convert("RGB") for n in chunk]
        if a.inset:
            for s in shots:
                ImageDraw.Draw(s, "RGBA").rectangle(
                    [0, s.height - a.inset, s.width, s.height],
                    fill=(255, 0, 0, 150))
        shots = [s.resize((int(s.width * a.scale), int(s.height * a.scale)),
                          Image.LANCZOS) for s in shots]
        w = max(s.width for s in shots)
        h = max(s.height for s in shots)
        canvas = Image.new("RGB", (a.cols * (w + gap) + gap,
                                   a.rows * (h + label_h + gap) + gap),
                           (110, 110, 110))
        d = ImageDraw.Draw(canvas)
        for i, (n, s) in enumerate(zip(chunk, shots)):
            x = gap + (i % a.cols) * (w + gap)
            y = gap + (i // a.cols) * (h + label_h + gap)
            d.text((x, y + 3), n[:-4], fill=(255, 255, 255))
            canvas.paste(s, (x, y + label_h))
        target = os.path.join(a.out, "%s-%02d.png" % (base, page + 1))
        canvas.save(target)
        print(target)


if __name__ == "__main__":
    main()
