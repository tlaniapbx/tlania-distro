# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Numbered red boxes on text-console screens (Debian installer, first boot dialogs).

    console_boxes.py IN.png OUT.png

The installer and the first boot dialogs draw the active element (the chosen option, the button that
Enter presses) as a solid block of one color, and the dialog as a gray panel. Box 1 is the dialog;
then each active element (a highlighted option, an input field), at most four. Prints the boxes as JSON. Pure Pillow, no browser.
"""
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import annotate  # noqa: E402

PANEL = (170, 170, 170)
ACTIVE = [(170, 0, 0), (0, 0, 0)]   # d-i highlight (red) and whiptail/dialog highlight (black)
MIN_RUN = 40                          # a highlight row is a run at least this long; text never is


def bbox_of(img, color, region=None):
    w, h = img.size
    px = img.load()
    x0s, y0s, x1s, y1s = w, h, -1, -1
    rx0, ry0, rx1, ry1 = region or (0, 0, w, h)
    for y in range(ry0, ry1):
        for x in range(rx0, rx1):
            if px[x, y] == color:
                x0s, y0s, x1s, y1s = min(x0s, x), min(y0s, y), max(x1s, x), max(y1s, y)
    return None if x1s < 0 else (x0s, y0s, x1s - x0s + 1, y1s - y0s + 1)


def bands(img, colors, region, min_h=8):
    """Solid bands of any of `colors` inside region: rows holding a run of MIN_RUN pixels or more,
    grouped into contiguous bands at least min_h rows high. Returns boxes, top to bottom."""
    px = img.load()
    rx0, ry0, rx1, ry1 = region
    found = []
    cur = None
    for y in range(ry0, ry1):
        best = (0, 0)
        for color in colors:
            run = 0
            for x in range(rx0, rx1):
                if px[x, y] == color:
                    run += 1
                    if run > best[1] - best[0]:
                        best = (x - run + 1, x + 1)
                else:
                    run = 0
        if best[1] - best[0] >= MIN_RUN:
            if cur and y - cur[3] <= 1:
                cur = [min(cur[0], best[0]), cur[1], max(cur[2], best[1]), y]
            else:
                if cur:
                    found.append(cur)
                cur = [best[0], y, best[1], y]
        elif cur and y - cur[3] > 1:
            found.append(cur)
            cur = None
    if cur:
        found.append(cur)
    return [(x0, y0, x1 - x0, y1 - y0 + 1) for x0, y0, x1, y1 in found if y1 - y0 + 1 >= min_h]


def boxes_for(img):
    panel = bbox_of(img, PANEL)
    if not panel or panel[2] < 100 or panel[3] < 60:
        return []
    x, y, w, h = panel
    inner = (x + 4, y + 4, x + w - 4, y + h - 4)
    out = [panel]
    for b in bands(img, [(170, 0, 0), (0, 0, 170), (0, 0, 0)], inner)[:4]:
        if b[3] < h * 0.5:
            out.append((b[0] - 3, b[1] - 3, b[2] + 6, b[3] + 6))
    return out


def main(argv):
    src, dst = argv[1], argv[2]
    img = Image.open(src).convert("RGB")
    boxes = boxes_for(img)
    annotate.save_clean(annotate.draw_boxes(img, boxes) if boxes else img, dst)
    print(json.dumps({"image": Path(dst).name, "boxes": [list(map(int, b)) for b in boxes]}))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
