#!/usr/bin/env python3
"""Merge the two model-generated Kenney 1-Bit labels into app data.

Run from the repository root:
    python3 docs/merge_1bit_sprite_labels.py

The raw source is preserved in docs/1-bit-pack-model-labels-source.txt.
"""
import csv
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs/1-bit-pack-model-labels-source.txt"
VISUAL_MAP = ROOT / "docs/1-bit-pack-sprite-map.csv"
OUTPUT = ROOT / "app/data/kenney_1bit_sprite_labels.csv"

M1_RECORD = re.compile(
    r"^#(\d{4}) \((\d{2}),(\d{2})\) \[([^]]+)\] (.*?)(?: \[(blank|best guess)\])?$",
    re.MULTILINE,
)
M2_RECORD = re.compile(
    r"^#(\d{4}) \| r(\d+),c(\d+) \| (.*?) \| (.*?) \| (tile_\d+\.png)$",
    re.MULTILINE,
)

STOP_WORDS = {
    "a", "an", "and", "as", "at", "by", "for", "from", "in", "of", "on",
    "or", "the", "to", "with", "view", "tile", "icon", "sprite", "pixel",
    "outlined", "outline", "filled", "small", "large", "pair", "set", "variant",
}
TOKEN_RE = re.compile(r"[a-z0-9]+")


def tokens(label: str) -> set[str]:
    return {word for word in TOKEN_RE.findall(label.lower()) if word not in STOP_WORDS}


def similarity(left: str, right: str) -> float:
    a, b = tokens(left), tokens(right)
    if not a or not b:
        return 0.0
    return len(a & b) / len(a | b)


def read_models() -> tuple[dict[int, dict[str, str]], dict[int, dict[str, str]]]:
    text = SOURCE.read_text(encoding="utf-8")
    if "from model 2:" not in text:
        raise ValueError("Could not find the Model 2 section in the supplied source file")
    model_1_text, model_2_text = text.split("from model 2:", 1)
    model_1: dict[int, dict[str, str]] = {}
    for match in M1_RECORD.finditer(model_1_text):
        sprite_id = int(match.group(1))
        column, row = int(match.group(2)), int(match.group(3))
        model_1[sprite_id] = {
            "row": str(row),
            "column": str(column),
            "category": match.group(4).strip(),
            "label": match.group(5).strip(),
            "flag": match.group(6) or "",
        }
    model_2: dict[int, dict[str, str]] = {}
    for match in M2_RECORD.finditer(model_2_text):
        sprite_id = int(match.group(1))
        row, column = int(match.group(2)), int(match.group(3))
        category_path = match.group(5).strip()
        category_parts = category_path.split(" > ", 1)
        model_2[sprite_id] = {
            "row": str(row),
            "column": str(column),
            "label": match.group(4).strip(),
            "category": category_parts[0],
            "subcategory": category_parts[1] if len(category_parts) > 1 else "",
            "filename_claim": match.group(6).strip(),
        }
    expected = set(range(1078))
    if set(model_1) != expected or set(model_2) != expected:
        raise ValueError(
            f"Expected both models to label IDs 0000–1077; "
            f"got {len(model_1)} and {len(model_2)} unique records"
        )
    for sprite_id in expected:
        if (model_1[sprite_id]["row"], model_1[sprite_id]["column"]) != (
            model_2[sprite_id]["row"], model_2[sprite_id]["column"]
        ):
            raise ValueError(f"Coordinate mismatch between models for ID {sprite_id:04d}")
        if int(model_1[sprite_id]["row"]) * 49 + int(model_1[sprite_id]["column"]) != sprite_id:
            raise ValueError(f"Row/column do not match row-major ID {sprite_id:04d}")
    return model_1, model_2


def read_visual_reference() -> dict[int, dict[str, str]]:
    with VISUAL_MAP.open(newline="", encoding="utf-8") as stream:
        rows = list(csv.DictReader(stream))
    if len(rows) != 1078:
        raise ValueError(f"Expected 1,078 visual reference rows, got {len(rows)}")
    return {int(row["id"]): row for row in rows}


def model_1_family(category: str) -> str:
    return {
        "terrain": "terrain",
        "structure": "structure",
        "character": "character",
        "armor": "armor",
        "weapon": "weapon",
        "vehicle": "vehicle",
        "item": "item",
        "nature": "nature",
        "ui": "ui",
        "creature": "creature",
        "text": "text",
        "furniture": "furniture",
        "effect": "effect",
        "game": "game",
        "empty": "empty",
    }.get(category.lower(), "")


def model_2_family(category: str, subcategory: str) -> str:
    if category == "Terrain, Water & Paths":
        return "terrain"
    if category == "Nature & Foliage":
        return "nature"
    if category == "Characters & NPCs":
        return "character"
    if category == "Monsters & Animals":
        return "creature"
    if category == "Weapons & Combat":
        return "weapon"
    if category == "Armor, Shields & Gear":
        return "armor"
    if category == "Buildings & Vehicles":
        return "structure" if "Overworld Buildings" in subcategory else "vehicle"
    if category in {"Doors, Locks & Mechanisms", "Walls, Roofs & Architecture"}:
        return "structure"
    if category == "Furniture & Props":
        return "furniture"
    if category == "Potions, Food & Loot":
        return "item"
    if category == "Playing Cards, Dice & Chess":
        return "game"
    if category == "VFX & Magic":
        return "effect"
    if category == "UI, Cursors & Controls":
        return "ui"
    if category == "Font, Symbols & Signs":
        return "text" if "Font" in subcategory else "ui"
    return ""


def merge_status(
    id_: int,
    name_1: str,
    name_2: str,
    category_1: str,
    category_2: str,
    subcategory_2: str,
) -> tuple[str, float]:
    if id_ == 0:
        return "blank", 1.0
    score = similarity(name_1, name_2)
    if score >= 0.55:
        return "agreement", score
    if score >= 0.22:
        return "compatible", score
    family_1 = model_1_family(category_1)
    family_2 = model_2_family(category_2, subcategory_2)
    if family_1 and family_1 == family_2:
        return "category_aligned", score
    return "conflict", score


def main() -> None:
    model_1, model_2 = read_models()
    visual = read_visual_reference()
    fields = [
        "id", "row", "column", "merged_category", "merged_label", "merge_status",
        "merge_confidence", "name_similarity", "model_1_category", "model_1_label",
        "model_1_flag", "model_2_category", "model_2_subcategory", "model_2_label",
        "model_2_filename_claim", "visual_reference_group", "visual_reference_label",
        "merge_note",
    ]
    counts: Counter[str] = Counter()
    with OUTPUT.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        for sprite_id in range(1078):
            first, second, reference = model_1[sprite_id], model_2[sprite_id], visual[sprite_id]
            row, column = int(first["row"]), int(first["column"])
            status, score = merge_status(
                sprite_id,
                first["label"],
                second["label"],
                first["category"],
                second["category"],
                second["subcategory"],
            )
            if status == "blank":
                merged_label = "Blank / transparent atlas cell"
                confidence = "high"
                note = "Both model outputs identify the empty slot."
            elif status == "agreement":
                # Model 2's phrasing is retained as the primary name; both sources remain below.
                merged_label = second["label"]
                confidence = "medium" if first["flag"] == "best guess" else "high"
                note = "Model labels substantially overlap; source names are preserved for traceability."
            elif status == "compatible":
                # Prefer a non-guessed, shorter label to avoid accumulating speculative detail.
                if first["flag"] == "best guess":
                    merged_label = second["label"]
                    confidence = "medium" if score >= 0.35 else "low"
                else:
                    merged_label = (
                        first["label"]
                        if len(first["label"]) <= len(second["label"])
                        else second["label"]
                    )
                    confidence = "medium"
                note = "Labels are lexically compatible but differ in specificity; both are retained."
            elif status == "category_aligned":
                merged_label = reference["descriptive_name"]
                confidence = "low"
                note = "Broad categories match but identities differ; use the visual reference, review both candidates."
            else:
                # A broad atlas-grounded label avoids choosing between incompatible identities.
                merged_label = reference["descriptive_name"]
                confidence = "low"
                note = "Model categories and identities differ; use the visual reference until reviewed."
            counts[status] += 1
            writer.writerow(
                {
                    "id": f"{sprite_id:04d}",
                    "row": f"{row:02d}",
                    "column": f"{column:02d}",
                    "merged_category": reference["object_group"],
                    "merged_label": merged_label,
                    "merge_status": status,
                    "merge_confidence": confidence,
                    "name_similarity": f"{score:.3f}",
                    "model_1_category": first["category"],
                    "model_1_label": first["label"],
                    "model_1_flag": first["flag"],
                    "model_2_category": second["category"],
                    "model_2_subcategory": second["subcategory"],
                    "model_2_label": second["label"],
                    "model_2_filename_claim": second["filename_claim"],
                    "visual_reference_group": reference["object_group"],
                    "visual_reference_label": reference["descriptive_name"],
                    "merge_note": note,
                }
            )
    print(f"Saved {sum(counts.values())} rows to {OUTPUT.relative_to(ROOT)}")
    print("Merge statuses:", dict(counts))


if __name__ == "__main__":
    main()
