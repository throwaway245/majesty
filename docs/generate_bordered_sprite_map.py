#!/usr/bin/env python3
"""Build a 3-state, padded version of the Kenney 1-Bit sprite atlas.

Each 16x16 source atlas cell is placed in the center of an 18x18 slot.
Opaque source pixels become white (sprite); transparent pixels immediately
around the sprite silhouette become magenta (one-pixel border); remaining
pixels stay transparent. Empty atlas cells stay completely transparent.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "app/assets/kenney-1bit-pack/Tilesheet/colored-transparent.png"
OUTPUT = ROOT / "docs/1-bit-pack-sprite-map-bordered.png"

TILE_SIZE = 16
ATLAS_COLUMNS = 49
ATLAS_ROWS = 22
SOURCE_PITCH = 17  # 16px tile plus the original 1px atlas gap
SLOT_SIZE = TILE_SIZE + 2
TRANSPARENT = (0, 0, 0, 0)
SPRITE = (255, 255, 255, 255)
BORDER = (255, 0, 255, 255)


def main() -> None:
    source = Image.open(SOURCE).convert("RGBA")
    expected_size = ((ATLAS_COLUMNS - 1) * SOURCE_PITCH + TILE_SIZE,
                     (ATLAS_ROWS - 1) * SOURCE_PITCH + TILE_SIZE)
    if source.size != expected_size:
        raise ValueError(f"Expected source size {expected_size}, got {source.size}")

    result = Image.new(
        "RGBA", (ATLAS_COLUMNS * SLOT_SIZE, ATLAS_ROWS * SLOT_SIZE), TRANSPARENT
    )
    active_tiles = 0
    for row in range(ATLAS_ROWS):
        for column in range(ATLAS_COLUMNS):
            source_x = column * SOURCE_PITCH
            source_y = row * SOURCE_PITCH
            tile = source.crop((source_x, source_y,
                                source_x + TILE_SIZE, source_y + TILE_SIZE))
            if tile.getchannel("A").getbbox() is None:
                continue

            active_tiles += 1
            slot_x = column * SLOT_SIZE
            slot_y = row * SLOT_SIZE

            # Preserve the source's binary silhouette; ignore original colors.
            # Place it one pixel in from the slot edge to leave room for outline pixels.
            for y in range(TILE_SIZE):
                for x in range(TILE_SIZE):
                    if tile.getpixel((x, y))[3] > 0:
                        result.putpixel((slot_x + x + 1, slot_y + y + 1), SPRITE)

            # Outline the actual filled shape, including contours around holes.
            # Eight-neighbour adjacency yields a continuous pixel-art border.
            for y in range(TILE_SIZE):
                for x in range(TILE_SIZE):
                    if tile.getpixel((x, y))[3] == 0:
                        continue
                    sprite_x = slot_x + x + 1
                    sprite_y = slot_y + y + 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            border_x = sprite_x + dx
                            border_y = sprite_y + dy
                            if not (slot_x <= border_x < slot_x + SLOT_SIZE
                                    and slot_y <= border_y < slot_y + SLOT_SIZE):
                                continue
                            if result.getpixel((border_x, border_y))[3] == 0:
                                result.putpixel((border_x, border_y), BORDER)

    result.save(OUTPUT, optimize=True)
    print(f"Wrote {OUTPUT} ({result.width}x{result.height}); outlined {active_tiles} non-empty sprites.")


if __name__ == "__main__":
    main()
