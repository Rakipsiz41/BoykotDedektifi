#!/usr/bin/env python3
"""Generate the Boykot Dedektifi app icon set.

Requires Pillow. Run from the repository root:

    python tools/generate_icon.py

The icon is intentionally simple: a white magnifying glass over a Palestinian
flag, on a deep red background. It is rendered at 4x and downsampled for clean
edges at every required iOS size.
"""

from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ICON_SET = ROOT / "BoykotDedektifi" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset"

MASTER_SIZE = 1024
SUPERSAMPLE = 4
CANVAS = MASTER_SIZE * SUPERSAMPLE

BACKGROUND = (183, 28, 28)
WHITE = (255, 255, 255)
BLACK = (0, 0, 0)
GREEN = (0, 122, 61)
FLAG_RED = (206, 17, 38)
INNER_BORDER = (110, 14, 14)


def px(value: float) -> int:
    return int(round(value * SUPERSAMPLE))


def build_master() -> Image.Image:
    image = Image.new("RGB", (CANVAS, CANVAS), BACKGROUND)
    draw = ImageDraw.Draw(image)

    cx, cy, radius = px(440), px(440), px(235)

    flag = Image.new("RGB", (CANVAS, CANVAS), WHITE)
    flag_draw = ImageDraw.Draw(flag)
    x0, y0, x1, y1 = px(205), px(205), px(675), px(675)
    stripe = (y1 - y0) // 3
    flag_draw.rectangle([x0, y0, x1, y0 + stripe], fill=BLACK)
    flag_draw.rectangle([x0, y0 + stripe, x1, y0 + 2 * stripe], fill=WHITE)
    flag_draw.rectangle([x0, y0 + 2 * stripe, x1, y1], fill=GREEN)
    flag_draw.polygon(
        [(x0, y0), (x0, y1), (x0 + (x1 - x0) // 2, (y0 + y1) // 2)],
        fill=FLAG_RED,
    )

    mask = Image.new("L", (CANVAS, CANVAS), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], fill=255)
    image.paste(flag, (0, 0), mask)

    # Thin dark separator so the flag's white stripe does not blend into the
    # white magnifier ring.
    draw.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        outline=INNER_BORDER,
        width=px(6),
    )

    # Magnifier ring.
    draw.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        outline=WHITE,
        width=px(58),
    )

    # Handle with rounded ends.
    start = (px(605), px(605))
    end = (px(800), px(800))
    draw.line([start, end], fill=WHITE, width=px(82))
    cap = px(41)
    for point in (start, end):
        draw.ellipse(
            [point[0] - cap, point[1] - cap, point[0] + cap, point[1] + cap],
            fill=WHITE,
        )

    return image.resize((MASTER_SIZE, MASTER_SIZE), Image.LANCZOS)


def main() -> None:
    ICON_SET.mkdir(parents=True, exist_ok=True)
    # Remove icons written by older versions of this script. The comparison is
    # case-sensitive on purpose: valid files start with "AppIcon-".
    for stale in ICON_SET.iterdir():
        if stale.is_file() and stale.name.startswith("icon-"):
            stale.unlink()
    master = build_master()
    master.save(ICON_SET / "AppIcon-1024.png", format="PNG", optimize=True)

    images = [
        ("AppIcon-20@2x.png", 40, "iphone", "20x20", "2x"),
        ("AppIcon-20@3x.png", 60, "iphone", "20x20", "3x"),
        ("AppIcon-29@2x.png", 58, "iphone", "29x29", "2x"),
        ("AppIcon-29@3x.png", 87, "iphone", "29x29", "3x"),
        ("AppIcon-40@2x.png", 80, "iphone", "40x40", "2x"),
        ("AppIcon-40@3x.png", 120, "iphone", "40x40", "3x"),
        ("AppIcon-60@2x.png", 120, "iphone", "60x60", "2x"),
        ("AppIcon-60@3x.png", 180, "iphone", "60x60", "3x"),
    ]

    for filename, size, idiom, point_size, scale in images:
        master.resize((size, size), Image.LANCZOS).save(
            ICON_SET / filename, format="PNG", optimize=True
        )

    contents = {
        "images": [
            {
                "filename": filename,
                "idiom": idiom,
                "size": point_size,
                "scale": scale,
            }
            for filename, _size, idiom, point_size, scale in images
        ]
        + [
            {
                "filename": "AppIcon-1024.png",
                "idiom": "ios-marketing",
                "size": "1024x1024",
                "scale": "1x",
            }
        ],
        "info": {"author": "xcode", "version": 1},
    }
    (ICON_SET / "Contents.json").write_text(
        json.dumps(contents, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Wrote {len(images) + 1} icon files to {ICON_SET}")


if __name__ == "__main__":
    main()
