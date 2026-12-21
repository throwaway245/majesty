# 👑 HIS HUNGRY MAJESTY

> *"Just one more kingdom."*
>
> Feed His Hungry Majesty. Hold the Wall. Watch him eat everything you built. Reign again.

A cozy wall-defense auto-battler where **all industry feeds one very picky, very hungry king** — an ancient, enormous, extremely opinionated heart-crystal set into your wall. You raise him a kingdom, he eats it, he demands a better one, and one day — if you can build the **final core level** for the first time — he finally says *"…fine. This will do. This is home."*

![Key art](key-art.png)

| | |
|---|---|
| **Genre** | Auto Battler · Tower Defense · Incremental · Base Building · Roguelite · Cozy |
| **Engine** | Godot 4.8 (typed GDScript, code-only workflow) |
| **Platforms** | Windows · Linux · macOS · Steam Deck (Linux build) |
| **Status** | 🟡 Pre-production — design complete, first code not yet written |
| **Players** | Single-player · Price target $9.99 |

---

## 🎮 The game, in three zones

```
   ENEMIES →→→                                          THE ROYAL GROCER (tab)
┌──────────────────────┬───────────────────┬─────────────────────────────┐
│   THE FIELD          │   THE WALL        │   THE WILDS                 │
│   (auto-battle)      │   ╔═══HEART═══╗   │   (industry, tile grid)     │
│   endless horde ←    │   ║ His       ║   │   forest · quarry · mine    │
│   heroes at the wall │   ║ Hungry    ║   │   extractor → road → cart   │
│   towers shoot left  │   ║ Majesty   ║   │   → refinery → HEART        │
│   gold per kill      │   ╚═══════════╝   │   ruin caches (Relics!)     │
└──────────────────────┴───────────────────┴─────────────────────────────┘
```

- **Left — The Field:** your heroes and wall-towers hold against an endless horde (invulnerable, no repair micro, pure spectacle + gold per kill). When you're ready — or whenever you dare — summon the boss. Three Heart Points stand between the valley and a royal tantrum.
- **Right — The Wilds:** a procedurally generated, grid-based valley. Extract, refine, and cart resources home — but mind the **Intake Rule**: *once a resource enters the royal pantry, it never comes out to be processed.* The king's stomach admits no returns.
- **Center — The Wall:** starts empty, bristles by the boss. Everything you build feeds the glow at its middle.

## 🔄 The loop (in the king's words)

> **build it · feed him · pacify the valley · hear the verdict · watch him eat it · move · one more kingdom.**

Every cycle ends in **Moving Day**: the king renders his verdict — *"The morning light is wrong. The pie situation is unacceptable. Pack everything."* — and eats the entire kingdom on the way out. It becomes fuel and luggage for the move. The Chronicle records his starred reviews (*"Location #4 — ★★★½: excellent larder, too many wolves."*). The horde are not evil. They are neighbors.

## ✨ Features

- **Two views, one world** — build in The Wilds, watch your wall fight in The Field; no downtime, no timers, no waiting.
- **The Intake Rule** — one simple rule generates all the strategy: process *before* the pantry, or don't.
- **Raiders read small** — tower-defense raiders use the outlined atlas sprite at 0.78 scale (bosses at 1.25) with health bars scaled to match, so the horde looks like a horde next to your towers.
- **Click verbs** — click a raider to strike it, click a terrain resource on the eastern side of the valley to gather it straight into the stores. One "Click Power" upgrade strengthens both.
- **Tile hover marker** — the tile under the cursor is bracketed by the four outlined corner arms of the 1-bit pack's reticle sprite (`colored-outlined-18.png`, cell col 25 / row 14, centre dot cropped out), drawn white and inset to sit right on the tile's corners; an illegal placement tints them red. `docs/tile-hover-marker.png`
- **Fog of war** — only castle and castle-bridge tiles and buildings placed on the tower-defense side (left) or the right side clear fog, each in a small radius. Roads never clear fog — not the north–south trade route, the defense road or the east–west stub — and neither do forest, ridges, deposits, terrain resources or the western enemy gate: they stay shrouded until a building is placed nearby, so the kingdom lights new ground up by building on it.
- **Hearts are sprites** — the castle's three hearts and the main-menu save card use the pack's outlined heart sprites (solid for a remaining heart, hollow for a spent one) instead of typographic ♥ glyphs.
- **Heart shadows** — each heart casts a soft black drop shadow: an exact copy of the heart sprite nudged 7.5px down, drawn beneath its heart at 42% alpha and kept in sync when a heart is lost. `docs/raiders-and-heart-shadows.png`
- **Pipe shadows & auto-connect** — every pipe segment casts the same black 42% drop shadow the hearts do (a second layer drawn 7.5px lower). Pipes plug themselves into any building they run beside and into the red intake at the castle bridge: the arm turns toward the target with no extra action, and the intake tile itself stays free of segments. `docs/pipe-shadows-autoconnect.png`
- **Pipe tiles** — the resource-pipe overlay is drawn with the project's own 16x16 pipe sheet (`app/assets/pipes/pipe_tiles.png`): cap, straight, elbow, cross and tee, registered as a dedicated atlas source in the overworld tile set and used for both the map segments and the Pipe hotbar icon. `docs/pipe-tiles.png`
- **Pipe intake** — the resource pipe's target is marked by the pack's red industrial pipe sprite (col 8 / row 12 of the outlined atlas), set into the ground at the eastern end of the castle bridge (cell 69,48). Every resource pipe must reach that tile to bank gathered resources. `docs/pipe-intake.png`
- **Castle dressing** — the stronghold is more than its 5x5 wall: outlined turrets, a gate banner, corner pennants, courtyard braziers and wall torches are placed as free-positioned sprites (not grid cells) around the keep. No bridge-deck tiles sit inside the castle courtyard.
- **Moving Day prestige** — lose everything, keep everything that matters: **Embers** (royal essence) pour into the **Ember Tree** (~28 nodes, 4 branches), and the next valley is visibly grander.
- **Heart Levels 1→10** — the run-local core progression, from *Kindled Ember* to **The Perfect Palace**. Reach level 10 for the first time and the game ends the only way it can: the Final Feast, and the verdict *"…fine. This is home."*
- **Relics** — 45 collectible artifacts, given randomly (*you know you get one, but not which one*) from ruin caches, boss kills, and the Royal Grocer. Permanent, codex-tracked, duplicate-proof.
- **Procedural valleys** — bigger maps, taller walls, richer resource tiers the further you go. His Majesty only upgrades.
- **The Faraway Market** — sell at bad rates, buy at worse rates, wait for delivery. It's a relief valve, not a strategy. (The delay *is* the journey.)
- **The Chronicle** — the king's travel diary of starred reviews of every kingdom he has eaten.

📖 The full design document lives in [game-design.md](game-design.md) — systems, numbers, roadmap, market analysis, the lot.

## 📖 Story

His Hungry Majesty is mostly appetite with a crown. He cannot build, mine, or swing a sword — that is your job, Keeper — but he *can* eat, and he has *views*. The king is **fed up** — literally and repeatedly — and seeks a better location, until you can build the final core level for the first time. Old texts call the Heart "the Everhearth", a fallen star-ember. The king does not read old texts.

## 🛠 Tech stack

| Choice | Why |
|---|---|
| **Godot 4.8** | 2D-first, free, exports to all targets incl. Steam Deck; tiny runtime footprint |
| **Typed GDScript** (strict — type hints on everything) | Agent-first dev: the whole Godot corpus is GDScript, instant edit-run loops, first-class GodotSteam tooling later |
| **Code-only workflow** | All node trees built programmatically; no `.tscn` scene files to merge — every line reviewable in diffs |
| **gdUnit4 (headless tests)** | CLI exit codes + JUnit XML; tests run with `godot --headless` for CI |
| **GodotSteam** (planned) | Steamworks integration (achievements, cloud saves) |

*Not chosen: C# — great compiler safety, but the Godot-specific tooling (Steam, test runners, addons) and the agent-idiom corpus currently favor strict typed GDScript for a project this size. Escape hatch: hot loops (procgen math) can move to GDExtension later.*

## 📂 Repository layout

```
his-hungry-majesty/
├── README.md               # you are here
├── game-design.md          # the master design document (final)
├── key-art.png             # key art
├── gameplay-mock.png       # gameplay mock (three-zone UI)
├── project.godot           # Godot 4.8 project (planned)
├── src/                    # all game code — code-only node construction
│   ├── main.gd             # gameplay scene: builds the whole game tree
│   ├── core/               # save slots, session service, events, config
│   ├── domain/             # economy, heart/intake, combat sim, relics
│   ├── world/              # procedural valley generation, tiles, carts
│   └── ui/                 # HUD, panels, the king's grumble-feed
├── tests/                  # gdUnit4 headless tests
├── assets/                 # sprites, audio, fonts (planned)
└── docs/                   # future: ADRs, balance sheets
```

## 🖥 Main menu

The boot logo hands off to the **main menu**: the promotional key art
(`promotional_material/wallpaper.png`, copied to `app/assets/branding/main_menu_wallpaper.png`)
as the one full-bleed background, with the promotional wordmark lockup
(`promotional_material/logo.png`, copied to `app/assets/branding/main_menu_logo.png`) as the menu title.
The rest of the UI is code-built in the same visual language as the in-game screens
(dark panels, gold trim, red primaries, left icon rail, right-hand save cards).

- **Continue game** — resumes the newest save on disk (auto save or manual slot); disabled with a hint until a kingdom exists.
- **New game** — starts Kingdom 1 in the next free manual slot, after a confirmation when a save would be replaced.
- **Load game** — lists every saved kingdom (auto save + slots 1–3) with kingdom, wave, hearts, play time and stamp; load or delete any of them.
- **Quit game** — leaves the game.

Saves are JSON documents under `user://saves/` (`autosave` + three rotating manual slots). The game
autosaves at the end of every wave, on boss defeat, and whenever you press **⌂ (Main menu)** in the
top-right of the HUD; saved resource stores, hearts and wave progress are restored on the way back in.

![Main menu](docs/main-menu.png)

*Empty profile (Continue/Load disabled) · a saved kingdom · the Load list · the New Game confirmation:* `docs/main-menu.png`, `docs/main-menu-save.png`, `docs/main-menu-load.png`, `docs/main-menu-confirm.png`

## 🚀 Getting started

```bash
# 1. Install Godot 4.8 (standard build — no .NET SDK needed)
#    https://godotengine.org/download

# 2. Clone and run (the Godot project root is app/)
git clone <repo-url>
cd majesty
app\run.bat               # Windows: imports assets, then runs the game
./app/run.sh              # Linux/macOS: imports assets, then runs the game
godot --headless --path app --check-only   # lint all scripts (CI)
```

Tests (once set up):

```bash
godot --headless -s addons/gdUnit4/runtest.gd -a tests/   # headless test run
```

## 🧭 Development conventions

1. **Typed GDScript everywhere** — `var x: int`, `func f(a: Node2D) -> void`. Untyped code does not merge.
2. **Code-only node construction** — no scene files; `main.gd` composes the tree. Keeps git clean and agent output reviewable.
3. **Every system ships with headless tests** — especially the economy, the Intake Rule, and combat resolution (pure logic, trivially testable).
4. **Data over code** — buildings, relics, upgrades, wave tables live in JSON/config Resources, not hardcoded.
5. **The doctrine of calm** — any feature that punishes the player for ignoring it gets cut (see game-design.md §2.3).

## 🗺 Roadmap (summary)

| Phase | Milestone |
|---|---|
| Weeks 1–3 | Wilds core: tiles, extractors, carts, the Intake Rule |
| Weeks 4–7 | Field core: horde sim, heroes, towers, gold/kill, readability layer |
| Weeks 8–10 | Boss gate: summon, 3 Heart Points, fail/retry |
| Weeks 11–13 | **Moving Day** + Embers + Ember Tree + Heart Levels 1–5 |
| Week 14 | **Vertical slice = demo** + Steam page |
| Weeks 15–24 | Relics, Faraway Market, Heart 6–10, factions, EA |
| Weeks 25–30 | Balance, localization (EN/DE/ZH), Deck polish, **1.0** |

Full detail in [game-design.md](game-design.md) §10.

## 📜 License

TBD — all rights reserved for now.

---

*Feed His Hungry Majesty. Hold the Wall. Just one more kingdom.*
