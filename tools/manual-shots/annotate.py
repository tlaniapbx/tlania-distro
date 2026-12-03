# SPDX-FileCopyrightText: 2026 Evert Daniel Romero Garrido <tlaniapbx@gmail.com>
# SPDX-License-Identifier: GPL-3.0-or-later
"""Image side of tools/manual-shots: numbered red boxes, masks, metadata-free PNG, sidecar record.

Pure Pillow, no browser. A box is (x, y, width, height) in pixels of the final picture.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RED = (220, 30, 30)
WHITE = (255, 255, 255)
MASK_GRAY = (90, 90, 90)
FRAME_WIDTH = 3
BADGE_MIN = 24
MOSAIC_BLOCK = 12


def _font(size=16):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:  # Pillow older than 10.1 has a fixed bitmap font only
        return ImageFont.load_default()


def draw_boxes(img, boxes):
    """Return a copy of img with a red frame per box and a numbered badge (1, 2, ...) at its top-left corner:
    as high above the box as the picture allows (inside it only when the box touches the top)."""
    out = img.convert("RGB").copy()
    draw = ImageDraw.Draw(out)
    font = _font(16)
    for number, (x, y, w, h) in enumerate(boxes, start=1):
        x, y, w, h = int(round(x)), int(round(y)), int(round(w)), int(round(h))
        w, h = max(w, 1), max(h, 1)
        # a tiny element (a checkbox, an icon) still gets a visible frame: grow the box around its center
        min_side = 2 * FRAME_WIDTH + 2
        if w < min_side:
            x, w = x - (min_side - w) // 2, min_side
        if h < min_side:
            y, h = y - (min_side - h) // 2, min_side
        for i in range(FRAME_WIDTH):
            # a box thinner than twice the frame (a radio button, a 1 px control) gets a thinner frame, never an error
            if w - 1 - i < i or h - 1 - i < i:
                break
            draw.rectangle([x + i, y + i, x + w - 1 - i, y + h - 1 - i], outline=RED)
        text = str(number)
        left, top, right, bottom = draw.textbbox((0, 0), text, font=font)
        tw, th = right - left, bottom - top
        bw = max(BADGE_MIN, tw + 12)
        bh = BADGE_MIN
        # as high above the top-left corner as the picture allows, so the content under the box stays readable
        by = max(0, y - bh)
        draw.rounded_rectangle([x, by, x + bw - 1, by + bh - 1], radius=5, fill=RED)
        draw.text((x + (bw - tw) / 2 - left, by + (bh - th) / 2 - top), text, font=font, fill=WHITE)
    return out


def apply_mask(img, box, mode="fill"):
    """Return a copy of img with box hidden: "fill" is one solid color, "blur" is a coarse mosaic."""
    out = img.convert("RGB").copy()
    x, y, w, h = (int(round(v)) for v in box)
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(out.width, x + w), min(out.height, y + h)
    if x1 <= x0 or y1 <= y0:
        return out
    if mode == "fill":
        ImageDraw.Draw(out).rectangle([x0, y0, x1 - 1, y1 - 1], fill=MASK_GRAY)
    elif mode == "blur":
        region = out.crop((x0, y0, x1, y1))
        small = region.resize((max(1, (x1 - x0) // MOSAIC_BLOCK), max(1, (y1 - y0) // MOSAIC_BLOCK)), Image.BOX)
        out.paste(small.resize(region.size, Image.NEAREST), (x0, y0))
    else:
        raise ValueError(f"unknown mask mode {mode!r} (fill or blur)")
    return out


def save_clean(img, path):
    """Save img as PNG holding pixels only: no text chunks, EXIF, time, color profile or resolution."""
    rgb = img.convert("RGB")
    clean = Image.frombytes("RGB", rgb.size, rgb.tobytes())
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    clean.save(path, format="PNG", optimize=True)


def sidecar(page_id, area, title, boxes, redactions, size):
    """The JSON record next to a picture: what each number means, so the manual text can be checked against it."""
    return {
        "id": page_id,
        "area": area,
        "title": title,
        "image": f"{area}/{page_id}.png",
        "size": [int(size[0]), int(size[1])],
        "redactions": int(redactions),
        "boxes": [
            {"number": n, "selector": b["selector"], "label": b.get("label", ""),
             "box": [int(round(v)) for v in b["box"]]}
            for n, b in enumerate(boxes, start=1)
        ],
    }
