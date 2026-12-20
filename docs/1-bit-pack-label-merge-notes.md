# Kenney 1-Bit Pack label merge

The merged mapping lives at [`app/data/kenney_1bit_sprite_labels.csv`](../app/data/kenney_1bit_sprite_labels.csv). It has one row per atlas cell (IDs `0000`–`1077`, row-major over 49 columns × 22 rows) and preserves both supplied model outputs alongside the merged label.

## Sources and provenance

- [`1-bit-pack-model-labels-source.txt`](1-bit-pack-model-labels-source.txt) — supplied text containing both model catalogs.
- The first catalog uses IDs plus `(column,row)`, a category, and an optional `[best guess]` flag.
- The second catalog uses IDs plus `(row,column)`, a category path, and a suggested `tile_NNNN.png` name. The latter is retained as a **source claim**, not verified as a file in the project.
- [`1-bit-pack-sprite-map.csv`](1-bit-pack-sprite-map.csv) is used only as a conservative, broad visual reference when the two source names cannot be reconciled. It is not treated as an authoritative filename list.

## Merge policy

- IDs and coordinates are validated across both catalogs before output.
- `agreement`: label words substantially overlap; the second model's label is the primary merged name.
- `compatible`: labels partially overlap; a shorter, less speculative source label is used, while both originals remain in separate columns.
- `category_aligned`: model categories match but the specific identities do not; the broad visual-reference label is used and confidence is low.
- `conflict`: categories and names do not reconcile; the broad visual-reference label is used and both source candidates remain available for review.
- The empty cell is retained as `blank`.

`merge_confidence` describes the reconciliation, not objective certainty about the artwork. In particular, model-2 filename claims are not verified against local files.

Regenerate the CSV after updating the source with:

```sh
python3 docs/merge_1bit_sprite_labels.py
```
