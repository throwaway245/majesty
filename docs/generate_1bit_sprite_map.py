#!/usr/bin/env python3
"""Regenerate the coordinate-stable visual catalog for the Kenney 1-Bit atlas.

Names here are visual descriptions, not claimed official asset filenames.
Run from the repository root: python3 docs/generate_1bit_sprite_map.py
"""
import base64
import csv
import html
import io
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
CSV_PATH = ROOT / 'docs/1-bit-pack-sprite-map.csv'
HTML_PATH = ROOT / 'docs/1-bit-pack-sprite-map.html'
ASCII_PATH = ROOT / 'docs/1-bit-pack-ascii-map.txt'
ATLAS_PATH = ROOT / 'app/assets/kenney-1bit-pack/Tilesheet/colored-transparent.png'

# Palette maps the four visible atlas colors to compact ASCII symbols.
PALETTE = {
    (0, 0, 0, 0): '.', (0, 0, 0): '.', (10, 10, 10): '.',
    (255, 255, 255): '#', (255, 248, 220): '#', (237, 237, 218): '#',
    (179, 104, 79): '+', (177, 104, 78): '+', (191, 110, 78): '+',
    (239, 58, 45): '!', (255, 58, 45): '!', (0, 184, 229): '~',
    (0, 184, 230): '~', (46, 220, 105): '*', (52, 220, 104): '*',
    (255, 193, 0): '$', (255, 198, 0): '$',
}

def family(r, c, old_group):
    """Broad visual families inferred from the reviewed atlas, not semantics beyond evidence."""
    if r == 0 and 1 <= c <= 3:
        return 'Ground texture', 'Scattered soil/rock pixel texture tile'
    if r == 0 and 4 <= c <= 7:
        return 'Ground cover', 'Green grass/ground-cover texture tile'
    if r <= 2 and c == 0:
        return 'Vegetation', 'Tree or leafy plant silhouette tile'
    if r in (1, 2) and 1 <= c <= 7:
        return 'Vegetation', 'Plant, grass, or tree silhouette tile'
    if r <= 2 and 8 <= c <= 20:
        return 'Masonry and wall tiles', 'Mauve masonry/wall pattern tile'
    if r <= 2 and 21 <= c <= 22:
        return 'Architectural trim', 'Small architectural edge or trim piece'
    if r <= 2 and c == 23:
        return 'Status and action icons', 'Framed status/action glyph'
    if r <= 6 and 23 <= c <= 31:
        return 'Humanoid characters', 'Small humanoid character sprite or pose variant'
    if r <= 1 and 32 <= c <= 48:
        if c <= 36: return 'Character equipment', 'Headwear/armor-shaped equipment icon'
        if c <= 41: return 'Character equipment', 'Bodywear/armor-shaped equipment icon'
        return 'Inventory items', 'Small inventory object icon'
    if 2 <= r <= 4 and 32 <= c <= 36:
        return 'Blades and pole-like weapons', 'Narrow blade or long-handled weapon icon'
    if 2 <= r <= 4 and 37 <= c <= 41:
        return 'Shields', 'Shield-shaped equipment icon'
    if 2 <= r <= 4 and 42 <= c <= 48:
        return 'Inventory items', 'Small equipment or inventory object icon'
    if 5 <= r <= 9 and 32 <= c <= 36:
        return 'Bladed weapons', 'Diagonal blade/weapon icon, angle or design variant'
    if 5 <= r <= 9 and 37 <= c <= 41:
        return 'Ranged weapons and tools', 'Ranged-weapon or tool-shaped icon'
    if 5 <= r <= 9 and 42 <= c <= 48:
        return 'Equipment and items', 'Small equipment/tool-shaped icon'
    if 3 <= r <= 5 and c <= 7:
        return 'Fences', 'Wooden fence/palisade segment or junction'
    if 3 <= r <= 5 and 8 <= c <= 12:
        return 'Water tiles', 'Blue water or shoreline tile'
    if 5 <= r <= 8 and 18 <= c <= 20:
        return 'Vegetation', 'Tree/foliage silhouette tile'
    if 3 <= r <= 5 and 13 <= c <= 20:
        return 'Architectural tiles', 'Wall, opening, or structural edge tile'
    if 6 <= r <= 9 and c <= 7:
        return 'Furniture and storage', 'Furniture, container, or storage furnishing piece'
    if 6 <= r <= 10 and 8 <= c <= 20:
        return 'Interior and architectural tiles', 'Interior wall, door, window, or furnishing tile'
    if 7 <= r <= 9 and 23 <= c <= 33:
        return 'Creatures', 'Small creature-like sprite or pose variant'
    if 10 <= r <= 12 and c <= 20:
        return 'Building details', 'Interior/architectural detail tile'
    if 10 <= r <= 12 and c >= 21:
        return 'Status and inventory icons', 'Small interface/item glyph'
    if 13 <= r <= 15 and c <= 20:
        return 'Architectural details', 'Wall, opening, or building-detail tile'
    if 13 <= r <= 15 and c >= 21:
        return 'Interface tiles and icons', 'Interface frame, control, or icon tile'
    if 16 <= r <= 18 and c <= 20:
        return 'Wall and floor tiles', 'Architectural surface, border, or corner tile'
    if 16 <= r <= 19 and 21 <= c <= 32:
        return 'Numbered/lettered badges', 'Framed badge with a character or number'
    if 16 <= r <= 19 and 33 <= c <= 34:
        return 'Interface symbols', 'Small standalone interface glyph'
    if r == 17 and 35 <= c <= 44:
        return 'Numerals', 'Pixel-font numeral glyph'
    if r == 17 and 45 <= c <= 47:
        return 'Punctuation', 'Pixel-font punctuation glyph'
    if r in (18, 19) and c >= 35:
        return 'Pixel alphabet', 'Uppercase pixel-font letter glyph'
    if 19 <= r <= 21 and c <= 20:
        return 'Building and house tiles', 'House/building silhouette or facade component'
    if r >= 20 and 21 <= c <= 34:
        return 'Direction and control icons', 'Arrow/control-shaped interface glyph'
    if r >= 20 and c >= 35:
        return 'Interface symbols', 'Standalone interface or mathematical glyph'
    return old_group or 'Unclassified atlas tile', 'Small 1-bit atlas tile; visual category uncertain'


def exact_literal(old_name, old_desc, r, c):
    """Use literal glyph/object names only at clearly matching reviewed atlas positions."""
    if r == 17 and 35 <= c <= 44:
        digit = c - 35
        return f'Digit {digit}', f'Pixel-font numeral {digit}.'
    if r in (18, 19) and 35 <= c <= 48:
        alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
        idx = (c - 35) + (14 if r == 19 else 0)
        if idx < len(alphabet):
            letter = alphabet[idx]
            return f'Uppercase letter {letter}', f'Pixel-font uppercase letter {letter}.'
    if (r, c) == (0, 23):
        return 'Framed medical cross', 'A medical cross centered inside a square outline.'
    if r == 2 and c in (42, 43):
        return 'Crown icon', 'Crown silhouette; this cell shows a color/design variant.'
    if r == 10 and 39 <= c <= 42:
        return 'Heart health icon', 'Heart-shaped health glyph; this cell shows a fill/state variant.'
    if r == 11 and 39 <= c <= 42:
        return 'Potion bottle icon', 'Bottle-shaped potion glyph; this cell shows a fill/state variant.'
    if r == 12 and 39 <= c <= 42:
        return 'Hourglass icon', 'Hourglass silhouette; this cell shows a fill/state variant.'
    if r == 12 and 43 <= c <= 47:
        return 'Circular timer/progress icon', 'Circular progress/timer glyph; visual state varies by cell.'
    return None


def confidence_for(group, exact, empty):
    if empty or exact:
        return 'high'
    if group in {'Humanoid characters', 'Creatures', 'Inventory items', 'Equipment and items',
                 'Status and inventory icons', 'Interface tiles and icons', 'Interface symbols',
                 'Direction and control icons', 'Furniture and storage'}:
        return 'low'  # appearance is visible, exact identity is not reliably established
    return 'medium'


def ascii_for(tile):
    rgba = tile.convert('RGBA')
    out=[]
    for y in range(16):
        line=[]
        for x in range(16):
            p=rgba.getpixel((x,y))
            if p[3] < 32 or max(p[:3]) < 40:
                line.append('.')
            else:
                rgb=p[:3]
                # nearest palette-color, excluding transparent/dark entries
                choices=[(k,v) for k,v in PALETTE.items() if v != '.']
                k,v=min(choices,key=lambda kv:sum((rgb[i]-kv[0][i])**2 for i in range(3)))
                line.append(v)
        out.append(''.join(line))
    return '\n'.join(out)


def main():
    atlas=Image.open(ATLAS_PATH).convert('RGBA')
    # The source atlas uses 16px cells and 1px spacing. Verify dimensions before slicing.
    if atlas.size != (832,373):
        raise ValueError(f'Unexpected atlas size {atlas.size}; expected 832×373')
    rows=[]
    with CSV_PATH.open(newline='',encoding='utf-8') as f:
        rows=list(csv.DictReader(f))
    if len(rows)!=1078:
        raise ValueError(f'Expected 1,078 atlas cells, got {len(rows)}')
    family_counts={}
    for row in rows:
        r,c=int(row['row']),int(row['column'])
        x,y=c*17,r*17
        crop=atlas.crop((x,y,x+16,y+16))
        is_empty=all(p[3] < 32 for p in crop.get_flattened_data())
        if is_empty:
            group='Empty cell'; name='Empty atlas cell'; desc='Transparent 16×16 atlas slot; no visible sprite.'; conf='high'
            row['is_empty']='true'
        else:
            group,base=family(r,c,row['object_group'])
            literal=exact_literal(row['descriptive_name'].split(' — ')[0],row['descriptive_name'],r,c)
            if literal:
                name,desc=literal
            else:
                idx=family_counts.get(group,0)+1
                family_counts[group]=idx
                # Name the visible evidence and make the atlas location explicit rather than guessing an object.
                name=f'{group} — {base} (cell {idx:03d})'
            conf=confidence_for(group,bool(literal),False)
            row['is_empty']='false'
        row['object_group']=group
        row['descriptive_name']=name
        row['confidence']=conf
        row['ascii_art']=ascii_for(crop)

    # Serialize stable coordinates and all 1,078 rows.
    with CSV_PATH.open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0].keys()),lineterminator='\n')
        w.writeheader();w.writerows(rows)

    # Build standalone searchable HTML with embedded atlas thumbnails (no network dependencies).
    enlarged=atlas.resize((atlas.width*4,atlas.height*4),Image.Resampling.NEAREST)
    buf=io.BytesIO(); enlarged.save(buf,format='PNG',optimize=True)
    png64=base64.b64encode(buf.getvalue()).decode('ascii')
    css='''
:root{color-scheme:dark;--bg:#16191e;--card:#232932;--line:#3a424d;--text:#eef1f4;--muted:#abb5c0;--accent:#8bd9a6}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:14px/1.45 system-ui,sans-serif}header{position:sticky;top:0;z-index:5;padding:17px 22px;background:#16191ef2;border-bottom:1px solid var(--line)}h1{font-size:22px;margin:0 0 5px}.note{color:var(--muted);max-width:1050px}.key{margin-top:6px;color:var(--accent);font:13px/1.6 ui-monospace,monospace}.controls{display:flex;gap:10px;flex-wrap:wrap;margin-top:11px}input{background:#20262d;border:1px solid #58616c;color:var(--text);padding:9px 11px;border-radius:7px;font:inherit;min-width:280px}#count{color:var(--accent);align-self:center}main{padding:16px 18px}.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(205px,1fr));gap:8px}.tile{min-width:0;padding:9px;border:1px solid var(--line);border-radius:8px;background:var(--card)}.thumb{width:64px;height:64px;margin:0 auto 7px;background-image:url(data:image/png;base64,ATLAS);background-size:3328px 1492px;image-rendering:pixelated;background-repeat:no-repeat;background-color:#433242;border:1px solid #56606b}.meta{display:flex;justify-content:space-between;font-variant-numeric:tabular-nums;font-size:12px}.meta span,.confidence{color:var(--muted)}.name{color:var(--accent);font-weight:650;margin-top:5px}.desc{font-size:12px;min-height:49px}.confidence{font-size:10px;text-transform:uppercase;letter-spacing:.05em}details{margin-top:6px}summary{cursor:pointer;color:var(--muted);font-size:11px}pre{overflow:auto;margin:6px 0;padding:5px;background:#121519;color:#e4e4e4;border:1px solid #414954;border-radius:4px;font:6px/6px ui-monospace,monospace;white-space:pre}footer{padding:20px;color:var(--muted)}@media(max-width:600px){header{position:static}.grid{grid-template-columns:repeat(auto-fill,minmax(170px,1fr))}}
'''.replace('ATLAS',png64)
    parts=['<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Kenney 1-Bit Pack — Cell-by-cell Visual Sprite Map</title><style>',css,'</style></head><body><header><h1>Kenney 1-Bit Pack — Cell-by-cell Visual Sprite Map</h1><div class="note">A coordinate-stable visual catalog of all 1,078 atlas cells. Names are conservative descriptions of what the pixels show, not official Kenney filenames. Multi-cell objects, animation frames, and tile pieces remain separate entries. Low confidence means the exact object identity is ambiguous; the description stays literal rather than guessing.</div><div class="key">Color key: . transparent | # ivory | + copper | ! red | ~ blue | * green | $ yellow</div><div class="controls"><input id="q" type="search" placeholder="Search name, description, ID, or coordinate…"><span id="count"></span></div></header><main><div class="grid">']
    for row in rows:
        i=int(row['id']);r=int(row['row']);c=int(row['column'])
        x=(c*17)*4;y=(r*17)*4
        key=f"{i:04d} r{r:02d} c{c:02d} {row['object_group']} {row['descriptive_name']} {row['descriptive_name']}"
        art=html.escape(row['ascii_art'])
        parts.append(f'<article class="tile" data-key="{html.escape(key.lower(),quote=True)}"><div class="thumb" style="background-position:-{x}px -{y}px"></div><div class="meta"><b>#{i:04d}</b><span>r{r:02d} c{c:02d}</span></div><div class="name">{html.escape(row["descriptive_name"])}</div><div class="desc">{html.escape(row["object_group"])}. {html.escape(row["descriptive_name"])}. {html.escape("Transparent atlas slot." if row["is_empty"]=="true" else "Visual description; see coordinate and crop.")}</div><div class="confidence">{row["confidence"]} confidence</div><details><summary>ASCII pixel view</summary><pre>{art}</pre></details></article>')
    parts.append('''</div></main><footer>Source image: local Kenney 1-Bit Pack colored-transparent tilesheet. Atlas coordinates and IDs are retained. Visual interpretations are intentionally conservative; no official per-sprite names were found in the local assets.</footer><script>const q=document.querySelector('#q'),cards=[...document.querySelectorAll('.tile')],count=document.querySelector('#count');function filter(){const s=q.value.trim().toLowerCase();let n=0;for(const card of cards){const show=card.dataset.key.includes(s);card.hidden=!show;if(show)n++}count.textContent=`${n.toLocaleString()} of ${cards.length.toLocaleString()} cells`}q.addEventListener('input',filter);filter();</script></body></html>''')
    HTML_PATH.write_text(''.join(parts),encoding='utf-8')

    with ASCII_PATH.open('w',encoding='utf-8',newline='\n') as f:
        f.write('KENNEY 1-BIT PACK — CELL-BY-CELL VISUAL SPRITE MAP\n')
        f.write('49 columns × 22 rows; each cell is 16×16 pixels. ID = row×49+column.\n')
        f.write('Color key: . transparent | # ivory | + copper | ! red | ~ blue | * green | $ yellow\n')
        f.write('Names are conservative visual descriptions, not official asset filenames. Each atlas cell is listed separately.\n\n')
        for row in rows:
            f.write(f"ID {int(row['id']):04d} r{int(row['row']):02d}c{int(row['column']):02d} [{row['confidence'].upper()}] {row['descriptive_name']} — {row['object_group']}\n")
            f.write(row['ascii_art']+('\n\n' if int(row['id']) < len(rows)-1 else '\n'))
    print(f'Updated {len(rows)} atlas cells: {CSV_PATH.name}, {HTML_PATH.name}, {ASCII_PATH.name}')

if __name__=='__main__':
    main()
