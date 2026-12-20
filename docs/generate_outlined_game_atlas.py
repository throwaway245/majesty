#!/usr/bin/env python3
"""Generate 18x18, dark-outlined game sprites from the 16px Kenney atlas.

The source sprite pixels retain their original color and are centered in each
18x18 slot with a one-pixel 8-connected outline. Empty slots remain transparent.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "app/assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
OUTPUT = ROOT / "app/assets/kenney-1bit-pack/Tilesheet/colored-outlined-18.png"

TILE_SIZE = 16
ATLAS_COLUMNS = 49
ATLAS_ROWS = 22
SOURCE_PITCH = 17  # 16px sprite plus 1px spacing in the original atlas
SLOT_SIZE = 18
OUTLINE = (8, 10, 14, 255)
TRANSPARENT = (0, 0, 0, 0)


def main() -> None:
    source = Image.open(SOURCE).convert("RGBA")
    expected = ((ATLAS_COLUMNS - 1) * SOURCE_PITCH + TILE_SIZE,
                (ATLAS_ROWS - 1) * SOURCE_PITCH + TILE_SIZE)
    if source.size != expected:
        raise ValueError(f"Expected source size {expected}, got {source.size}")

    atlas = Image.new(
        "RGBA", (ATLAS_COLUMNS * SLOT_SIZE, ATLAS_ROWS * SLOT_SIZE), TRANSPARENT
    )
    sprite_count = 0
    for row in range(ATLAS_ROWS):
        for column in range(ATLAS_COLUMNS):
            src_x, src_y = column * SOURCE_PITCH, row * SOURCE_PITCH
            tile = source.crop((src_x, src_y, src_x + TILE_SIZE, src_y + TILE_SIZE))
            if tile.getchannel("A").getbbox() is None:
                continue
            sprite_count += 1
            slot_x, slot_y = column * SLOT_SIZE, row * SLOT_SIZE
            mask = {
                (x, y)
                for y in range(TILE_SIZE)
                for x in range(TILE_SIZE)
                if tile.getpixel((x, y))[3] > 0
            }

            # Put the unscaled 16x16 art in the center of the 18x18 slot.
            for x, y in mask:
                atlas.putpixel(
                    (slot_x + x + 1, slot_y + y + 1), tile.getpixel((x, y))
                )

            # Add a one-pixel outline around the filled shape, not the cell box.
            for x, y in mask:
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if (nx, ny) in mask or not (-1 <= nx <= TILE_SIZE
                                                   and -1 <= ny <= TILE_SIZE):
                            continue
                        atlas.putpixel((slot_x + nx + 1, slot_y + ny + 1), OUTLINE)

    atlas.save(OUTPUT, optimize=True)
    print(f"Wrote {OUTPUT} ({atlas.width}x{atlas.height}); outlined {sprite_count} sprites.")


if __name__ == "__main__":
    main()
