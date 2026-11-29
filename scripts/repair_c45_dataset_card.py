#!/usr/bin/env python
"""Rebuild dataset/cards/C45.png from its accidentally transposed render.

Diagnosis (CI run 46256131778): C45 orientation confidences were the Vision
floor (0.30) in all four directions; mirroring the PNG horizontally makes every
field readable, so the card was generated as a transpose (90 deg rotation +
horizontal flip), not a 90 deg rotation. Orientation voting can never undo a
mirror, so this is a dataset defect, not a pipeline defect.

The original PNG is kept untouched under docs/evidence/ and serves both as the
source of truth and as the repair input, making this script idempotent: every
run rebuilds from the backup, never from an already repaired file.

Pipeline:
    backup (transposed) -> horizontal mirror -> white-card bbox (+8px)
    -> crop -> rotate -90 (clockwise) -> fit height <= 416 -> center on the
    720x440 canvas painted with the backup's desk colour at (4, 4).

Usage: python scripts/repair_c45_dataset_card.py
"""

import sys
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
CARD = ROOT / "dataset" / "cards" / "C45.png"
EVIDENCE_DIR = ROOT / "docs" / "evidence"
BACKUP = EVIDENCE_DIR / "C45-original-transposed.png"

WHITE_MIN = 235
PADDING = 8
MAX_CARD_HEIGHT = 416
CANVAS_SIZE = (720, 440)


def white_card_bbox(image):
    """Bounding box of pixels whose R, G and B are all >= 235."""
    mask = Image.new("L", image.size, 0)
    source = image.load()
    target = mask.load()
    width, height = image.size
    for y in range(height):
        for x in range(width):
            r, g, b = source[x, y][:3]
            if r >= WHITE_MIN and g >= WHITE_MIN and b >= WHITE_MIN:
                target[x, y] = 255
    box = mask.getbbox()
    if box is None:
        raise SystemExit(f"C45 repair failed: no white card region (>= {WHITE_MIN}) found")
    return box


def main():
    if not CARD.exists():
        raise SystemExit(f"missing {CARD}")

    EVIDENCE_DIR.mkdir(parents=True, exist_ok=True)
    if not BACKUP.exists():
        BACKUP.write_bytes(CARD.read_bytes())
        print(f"backup created: {BACKUP.relative_to(ROOT)}")
    else:
        print(f"backup reused: {BACKUP.relative_to(ROOT)}")

    with Image.open(BACKUP) as original:
        transposed = original.convert("RGB")
    background = transposed.getpixel((4, 4))

    upright = ImageOps.mirror(transposed)
    left, top, right, bottom = white_card_bbox(upright)
    box = (
        max(0, left - PADDING),
        max(0, top - PADDING),
        min(upright.width, right + PADDING),
        min(upright.height, bottom + PADDING),
    )
    card = upright.crop(box)

    rotated = card.rotate(-90, expand=True)  # clockwise: pipeline must undo it
    if rotated.height > MAX_CARD_HEIGHT:
        scale = MAX_CARD_HEIGHT / rotated.height
        rotated = rotated.resize(
            (max(1, round(rotated.width * scale)), MAX_CARD_HEIGHT),
            Image.LANCZOS,
        )
    if rotated.width > CANVAS_SIZE[0]:
        scale = CANVAS_SIZE[0] / rotated.width
        rotated = rotated.resize(
            (CANVAS_SIZE[0], max(1, round(rotated.height * scale))),
            Image.LANCZOS,
        )

    canvas = Image.new("RGB", CANVAS_SIZE, background)
    offset = (
        (CANVAS_SIZE[0] - rotated.width) // 2,
        (CANVAS_SIZE[1] - rotated.height) // 2,
    )
    canvas.paste(rotated, offset)
    canvas.save(CARD, format="PNG")

    print(f"rebuilt {CARD.relative_to(ROOT)}: card box={box} rotated={rotated.size} canvas={CANVAS_SIZE}")


if __name__ == "__main__":
    sys.exit(main())
