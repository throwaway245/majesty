# HIS HUNGRY MAJESTY
### Just one more kingdom. — a cozy wall-defense auto-battler where all industry feeds one very picky, very hungry king. MASTER DESIGN (final)
**FINAL NAME: HIS HUNGRY MAJESTY** — tagline: *"Just one more kingdom."* · the prestige button: **"One More Kingdom"** · the world: **the Hungry Kingdom** *(the trio holds: title = the king himself, tagline + button = the loop's siren song, world = the setting.)*
*solo-dev project · PC/Steam + Deck · $9.99 · supersedes the round-5 draft in this folder*
*Built directly on your round-6 blueprint: the Heart that consumes everything · left=auto-battle / wall / right=industry · endless horde then boss-gated prestige · static heroes, buildable wall · procedural tile maps that grow per prestige · the Clicky Islands ultimate-goal structure.*

---

## PART 0 — YOUR BLUEPRINT, HONORED (every element, and the calls you asked me to make)

| Your words | The design (section) |
|---|---|
| "A heart/core where every resource must feed into" | **The Heart**: the single intake for all resources (3.2). Carts visibly converge on it — the game's signature image |
| "When you prestige, everything is consumed by the heart, you get your prestige upgrades, then the heart appears at the next level" | **"Moving Day"** prestige sequence (6): the king eats the entire kingdom → converts the stock to **Embers** (royal essence) → you spend the Ember Tree → he arrives, grumbling, in a grander valley |
| "Left is the auto battle: heroes + defense towers on the wall vs waves; gold from every kill; at the end — or whenever you choose — summon the boss; survive → allowed to prestige" | **Zone A — The Field** (4.1). Endless horde, invulnerable defenders, kill-gold, player-timed **Summon the Boss**, boss gate on prestige. (Pitch 1 chosen; Pitch 2 absorbed as the optional **Victory Expedition** — see 0.2) |
| "Right side: the level's resources; gather and bring back to the core; extraction buildings + transportation; refine into new resources; both processed and unprocessed are useful" | **Zone B — The Wilds** (4.2): procedural tile map, extractors → roads/carts → refineries → the Heart. Resource catalog & chains in 5 |
| "Once a resource is in the core you cannot get it back out to process it" | **The Intake Rule** (3.2) — the run's central strategy: *process before the Heart* |
| "Only sell it to the far away kingdom for a small amount of gold, or use it to purchase buildings that require that specific resource" | Heart stock spends on resource-priced purchases; **The Faraway Market** (5.3) buys stock at poor rates |
| "You may purchase resources from the far away kingdom for gold — expensive, not the intended way; trading could take some time before resources arrive" | Market buy prices ~3× sell value + a **caravan delay** (60–120s) — an emergency valve, never the strategy |
| "The heart sits right on the wall, in the middle of both sides" | The Wall (4.3): vertical fortification, **the Heart glows at its center**; towers fill its slots |
| "Heroes do not change during a run; you only exchange them for stronger heroes during prestige" | Heroes (7.3): roster locked per Realm; **recruitment/exchange happens in the Ember screen**; mid-run equipment allowed (same hero, better gear) |
| "Wall starts empty; build defense buildings just like the extraction pipeline" | Towers are built/repurposed during the run with gold + resources (7.4). The first minutes are a naked wall — by the boss it bristles |
| "Before the boss you are not meant to lose; heroes and defense buildings invulnerable" | **No HP, no repair, no pre-boss fail state** (8.1). Leakers die at the Heart's glow |
| "Not sure if defense buildings should have HP or just shoot while enemies try to get through" | **CALL: towers are invulnerable structures; enemies ignore them and push to the Heart** — rationale in 8.1 |
| "Summon the boss after some amount of waves; the endless horde pauses; 3 hearts, 3 enemies through = fail; beat the boss → horde stops → prestige or continue a bit (not much more progress)" | Boss flow (4.1): horde pauses, **3 Heart Points**, fail = boss retreats & horde resumes (retry freely); win = Victory Lap with sharply diminishing returns |
| "The right-side map is randomly generated, grid/tile based; further levels larger (right) and a little taller (along the wall)" | Procedural Realms (4.2.1): width ×1.15 per depth, wall +1 tower slot per depth, new resource tiers and factions per depth |
| "Core always starts at level 1 each level; upgrade it to unlock more buildings; there is a max core level reached only after many prestiges — that max is the ultimate goal (look at Clicky Islands)" | **Heart Levels 1→10** (3.3): a run-local tree that unlocks buildings; the *reachable cap* and cost curve are bent by the Ember Tree; **reaching Heart Level 10 = "The Perfect Palace" = the game's ultimate goal** — Clicky Islands' "camp → Kingdom" structure, mirrored exactly (1.1) |
| Round-5 standing asks: skill tree + random collectible artifacts + two views + no downtime | **Ember Tree** (7.2) + Heart Levels = two trees · **Relics** (7.5) = random artifact gacha + codex (Clicky Islands' fossils→artifacts parallel) · two views = literally the screen split · doctrine in 2.3 |

### 0.2 Your open questions, closed
1. **Pitch 1 vs Pitch 2?** → **Pitch 1 is the game** (it matches the wall layout and the "not meant to lose" fantasy). Pitch 2 lives as the **Victory Expedition**: after the boss, your heroes march off the left edge on a 45-second auto-journey across a little illustrated map and return with gold and a *chance of a Relic* — this is also the "continue to play a bit but not much more progress" slot. Cheap to build (one screen + a timer), charming, and it feeds the gacha.
2. **Tower HP?** → **No HP.** See 8.1 for the full rationale (zero repair micro, honors "invulnerable before boss", keeps the low-brain promise). The boss gets *disable* abilities (a tower freezes for 8s) for spice — tactics without upkeep.
3. **3 hearts?** → Yes, exactly: 3 Heart Points during the **boss wave only**. Pre-boss leakers are flavor ("dissolve at the Heart's glow", −5 gold each). Fail the boss → it retreats, the horde resumes, rebuild and summon again later. Beating the boss is the *only* key to prestige — your rule, kept.
4. **What is the ultimate goal?** → Clicky Islands' page states theirs: *"upgrade your village through multiple stages until it becomes a Kingdom"* — 10 island stages. Ours: **Heart Level 1–10, from "Kindled Ember" to "The Perfect Palace."** Reaching 10 for the first time (possible only after deep prestige) triggers the finale: the Final Feast, the verdict *"...fine. This is home."*, credits + endless **Royal Tours** + codex chase continue.

---

## PART 1 — ROUND 6 RESEARCH

### 1.1 Clicky Islands anatomy (your touchstone — the template we mirror)

[Clicky Islands](https://store.steampowered.com/app/4178790/Clicky_Islands/) (Karrot Games, 2 people, Nov 16 2026, $9.99, Pocketpair Publishing):
- **20,000 copies in 3 weeks**, Very Positive 89% (~370 reviews), demo at 98% ([Markan estimate](https://markan.games/games/4178790-clicky-islands/), [dev post](https://steamcommunity.com/app/4178790/))
- **10 island stages "from a camp to a Kingdom, each bringing new buildings, mechanics and production chains"** = the ultimate-goal shape you pointed at
- **140+ meta perks** (reputation tree) · **45 collectible artifacts** from breaking fossils found in ruins — random, permanent, run-shaping · ~50 resources · 65+ buildings · procedural islands seeded by your meta unlocks · "ship goods for gold" trade loop
- Player complaints to design against: *"hurry-up-and-wait balance is atrocious"* (ship timers!), visual ambiguity, weak tutorial. → Our doctrine already forbids waiting (2.3); readability is an art directive (9); the demo teaches by doing.

**The mapping:** island stages → **Heart Levels** · reputation tree → **Ember Tree** · fossils→artifacts → **Relic caches in the Wilds** · one island per run → **the king moves to a new valley** · ship-goods trade → **the Faraway Market** (but ours is a side valve, not the loop).

### 1.2 The neighborhood (every lane checked)

| Lane | Who | What it proves / what it lacks |
|---|---|---|
| Incremental auto-battler | **Here Comes the Horde** (Nov 2026: 24K copies/24h, ~190K owners, $6.99) | The slay-farm + talent-tree loop sells. Lacks: industry, prestige ladder, artifact collection, endgame |
| Wall defense / build-by-day | **Thronefall** (96%/23.5K reviews), **Kingdom Two Crowns** (90%/40K), **Becastled** (82%/5.6K), Nordhold, Kingdom's Deck | The wall fantasy is beloved. All are *active RTS/micro*, none has the Heart-industry, auto-battle, or prestige ladder |
| Logistics/industry | **Mindustry** ("break a supply chain and the line collapses" — but hardcore), **Factory Town** (cozy, no war), The Riftbreaker (ARPG-micro) | "Industry feeds the defense" is proven — never cozy, never prestige-gated |
| Incremental TD 2026 | **Sir, We Have an Orc Problem** ($9.99, 86%/2.7K — the lane's biggest), Outhold, Exponent (in dev, "Core Index" meta) | Incremental+TD+meta-tree is a hot 2026 genre. All geometric/dark, no logistics, no artifact gacha, no cozy kingdom |
| Your taste list | Tiny Kingdom, When Chests Rain, Dwarves GDL, Castillon, Clicky Islands, Slotbound… | Every one of them maps onto a system in this document (Appendix B) |

**The hole, final form:** *cozy wall-defense auto-battler + logistics-to-the-Heart + boss-gated prestige ladder + artifact gacha + a 10-stage ultimate goal.* No game in any of the five lanes combines even three of these.

---

## PART 2 — GAME OVERVIEW

### 2.1 The pitch
> **All wealth flows to one Heart — and the Heart must travel on.**
>
> On the left, your heroes and towers hold the wall against an endless horde, and gold rains with every kill. On the right, the Wilds wait: forests, ore, ancient caches — yours to harvest, refine, and cart home to the glowing Heart set into the wall. But the king is a hungry thing: everything that enters his pantry can never leave to be processed, and when the valley is finally pacified, His Hungry Majesty *eats your entire kingdom*… and demands a better one.

**Tags:** Auto Battler · Tower Defense · Incremental · Base Building · Roguelite · Resource Management · Cozy · Pixel Graphics · Singleplayer · Medieval · Replay Value · Strategy.

### 2.2 The lore — "Moving Day" (why the king eats his kingdom and moves)

**His Hungry Majesty** is an ancient, enormous, extremely opinionated heart-crystal who styles himself the last true king of the Hungry Kingdom. He is mostly appetite with a crown. He cannot build, mine, or swing a sword — that is your job, Keeper — but he *can* eat, and he has *views*.

You raise him a kingdom: walls against the locals (every valley comes with wildlife, and the wildlife is heavily armed), an industry that keeps the royal pantry full (everything flows into the Heart — the royal stomach admits no returns), and a palace worthy of the Crown.

But the king is picky. When the valley is pacified and the pantry has been emptied into him, His Hungry Majesty surveys your life's work and renders his verdict — *"The morning light is wrong. The pie situation is unacceptable. Pack everything."* — and he eats the entire kingdom on the way out. Nothing is wasted: it becomes the fuel and the luggage of the move. (The Chronicle is his travel diary of starred reviews: *"Location #4 — ★★★½: excellent larder, too many wolves."*)

Why keep moving? **The king is fed up — literally and repeatedly — and seeks a better one.** Each valley is grander than the last (His Majesty only upgrades); your Keeper's wisdom grows (the Ember Tree); the palace he demands grows more ambitious with every move — until, at last, you build **Heart Level 10 — The Perfect Palace** — the final core level — for the first time: the Final Feast is spread, and for the first time in a thousand reigns His Hungry Majesty says: *"…fine. This will do. This is home."*

The loop, in his words: **build it · feed him · pacify the valley · hear the verdict · watch him eat it · move · one more kingdom.** The horde are not evil. They are neighbors.

**Pitch line: "Feed His Hungry Majesty. Hold the Wall. Just one more kingdom."**

**Lore→mechanic map:** Intake Rule = the royal pantry (no returns) · the devouring = **Moving Day** (the kingdom becomes fuel and luggage; stock → Embers = royal essence) · endless horde = the locals objecting to their new landlord · boss gate = pacify the valley / clear the roads for the royal caravan — only then will he deign to move · maps grow = "His Majesty only upgrades" · 3 Heart Points = three royal tempers · ruin-cache Relics = "the previous owners' things" · Faraway Market = the Royal Grocer (delivery: whenever) · Heart 10 = **The Perfect Palace** → the Final Feast → the ending ("This is home.") · core resets to 1 = each new location deserves a new palace.

**Design directive from the lore** (the Wandering Village lesson: *never leave the reason to move invisible*): the king's grumble-feed is always on screen (bubbles like *"hmm. drafty."* / *"is that a wolf?"*), the world map previews the next valley as visibly grander (bigger, taller wall, richer nodes), and a Royal Discontent meter fills as the kingdom nears completion — so the reason to leave is visible *and* funny at once. Optional mythic garnish (one line, not the plot): old texts call the Heart "the Everhearth", a fallen star-ember. The king does not read old texts.

### 2.2b The fantasy (play-feel)
You are the **Keeper of His Hungry Majesty** — a very large, very picky royal appetite set into the wall. Realm by realm you raise industry and walls around him, hold the line, and when the time comes, you watch him eat the whole kingdom and demand a better one. Kingdoms are temporary. The appetite is not. (The loss is the loop; the loop is the story — the Chronicle keeps every realm's starred review.)

### 2.3 The doctrine — "flow, never wait"
1. **No wall-clock waits.** No timers forcing idleness (Clicky Islands' fatal complaint). Caravans from the Faraway are the ONLY delayed good — deliberately bad, deliberately optional.
2. **Pre-boss is a playground, not a threat.** You literally cannot lose before you choose to summon the boss. The horde is a gold faucet and a light show.
3. **Every input moves something:** carts roll, coins fly, towers rise, the Heart pulses. Spectacle is the feedback (Gnorp's law).
4. **Defeat ≠ punishment.** Boss repelled = keep everything, try again. Even a quit mid-Realm keeps the Realm's stock as a saved snapshot (mid-run saves — Clicky Islands learned this the hard way).
5. **Low brain, real choices:** one central rule (the Intake) generates all the strategy; everything else is soft nudges.

### 2.4 The screen — one world, three zones
```
   ENEMIES →→→                                                FARAWAY MARKET (tab)
┌──────────────────────┬───────────────────┬─────────────────────────────┐
│   ZONE A: THE FIELD  │   THE WALL        │   ZONE B: THE WILDS         │
│   (auto-battle)      │   ╔═══HEART═══╗   │   (industry, tile grid)     │
│   endless horde ←    │   ║ glowing   ║   │   forest · quarry · mine    │
│   heroes at the wall │   ║  center   ║   │   extractor → road → cart   │
│   towers shoot left  │   ╚═══════════╝   │   → refinery → HEART        │
│   gold per kill      │   tower slots ↑↓  │   ruin caches (Relics!)     │
└──────────────────────┴───────────────────┴─────────────────────────────┘
        ← left (battle)      wall runs tall       right (grows per depth) →
```
Camera pans freely across the whole scene (or split view on ultrawide/Deck). One continuous diorama — the Wall is the seam between war and work, and the Heart is the seam's glowing knot.

---

## PART 3 — THE HEART (the core system)

### 3.1 What it is
A colossal ember-crystal set into the wall's midpoint. It is: the **treasury** (all resource stock lives in it), the **prestige engine**, the **narrative object**, and the **thing enemies want** (boss waves drive at it). Its glow scales with its stock — a full Heart is visibly, satisfyingly radiant.

### 3.2 The Intake Rule (your central invention — the game's one big rule)
- **Everything must flow in.** Extractors and refineries output only toward the Heart; carts visibly haul goods along roads and vanish into the glow with a *ching*.
- **Irreversible.** Once inside, a resource can never leave as material. From the Heart stock you can only:
  1. **Pay for purchases** priced in that resource (buildings, towers, Heart Levels, hero gear) — the Heart spends down;
  2. **Sell to the Faraway Market** for a trickle of gold (see 5.3);
  3. **Wait for Moving Day** at prestige (stock → Embers).
- **The strategy this generates (all "some strategy", zero puzzles):** route raw ore *through* the smelter before it reaches the Heart if you want bars later… but the Heart-4 upgrade costs raw ore, so do you send some straight in? Sell overflow now, or let it become Embers later? Process everything (slower, pricier) or ship raw (fast, less value)? Every question is answerable in five seconds and none is fatal.

### 3.3 Heart Levels 1→10 (the run tree — and the ultimate goal)
Each new Realm reignites the Heart at **Level 1**. Spending resources (via the Heart panel) raises its level; each level unlocks buildings/defenses and visibly grows the crystal (Clicky Islands' "stage" feel):

| Heart Level | Name | Unlocks (examples) |
|---|---|---|
| 1 | Kindled Ember | Hut, Lumber Camp, Quarry, Cart, Archer Post |
| 2 | Hearthfire | Farm, Sawmill (planks), Ballista, Hero Gear I |
| 3 | Emberheart | Mine, Smelter (iron bars), Mage Spire, Wall +2 slots |
| 4 | Roaring Hearth | Coal Works, Brickworks, Catapult, Hero Gear II |
| 5 | Golden Hearth | Crystal Vein, Shards Cutter, Bell Tower (aura), Second Hero slot |
| 6 | Royal Hearth | Great Market (better Faraway rates), Fire Basket, Expedition unlocks |
| 7 | Ancient Hearth | Ruin Delver (cache reveals), Storm Tower, Hero Gear III |
| 8 | Worldhearth | Master Refinery (fine goods), Golem Foundry, Third Hero slot |
| 9 | Eternal Coals | All buildings maxed; "Crown Realm" modifiers appear |
| 10 | **The Perfect Palace** | **THE ULTIMATE GOAL** — the Final Feast: *"…fine. This will do. This is home."* → credits, endless Royal Tours, full codex chase |

**The cap trick (your "only after many prestiges"):** Heart Level costs curve steeply, and the Ember Tree's *Heart Mastery* nodes raise the **reachable cap** (first Realms hard-cap at 3–4; +1 cap per mastery tier; only deep into the prestige ladder does 10 become reachable). Exactly Clicky Islands' "10 island stages unlocked over many runs."

### 3.4 Moving Day (prestige — see Part 6)

---

## PART 4 — THE THREE ZONES

### 4.1 Zone A — The Field (your Pitch 1, in full)
- **The endless horde** streams from the left from minute one. Enemies: faction-flavored (Ashen Wolves → Orcish Clans → Umbral Hosts per Realm depth). They crash against the wall, your **heroes** hold the line with auto-attacks and personality (named veterans, cheerable lines, tumbling ragdolls), your **towers** volley. **Everything is invulnerable.** Leakers dissolve at the Heart's glow (−5 gold, pure flavor).
- **Gold per kill** (1–3, scaling): the war's economy feeds building on both sides.
- **Hero abilities** (2–3 taps, cooldown-lit — the Gnorp dynamite slot): War Horn, Rally, Volley. Auto-cast toggle for pure watching.
- **Summon the Boss** lights up after wave 12 or 2,500 kills. You press it **whenever you choose** (or never — farming forever is valid, with soft diminishing gold). The horde **pauses**.
- **The Boss Wave:** the boss marches with its elite guard; minions aim for the Heart. **3 Heart Points** — each enemy that reaches the Heart costs one. Zero = fail → the boss roars and retreats, the horde resumes, you rebuild and re-summon later (no other penalty; everything is kept). Win → the horde scatters, and:
  - **Victory Lap (optional, diminishing returns):** 0–3 extra "forage waves" (weak hordes, tiny gold) — your "continue to play a bit";
  - **Victory Expedition (Pitch 2, absorbed):** your heroes march off-screen on a 45s illustrated journey and return with gold + **a chance at a Relic**;
  - **THE "ONE MORE KINGDOM"** button glows (Part 6).

### 4.2 Zone B — The Wilds (industry)
- **Procedural tile map** (grid-based, your rule): resource nodes (forest, stone outcrop, iron vein, coal seam, clay pit, crystal geode — tiered by Realm depth), terrain (meadow, river, rock), buildable plots, and **ruin caches** (excavate = random Relic — the Clicky fossil!).
- **Extraction → transport → refinement → intake:** place extractors on nodes; **roads** with visible **carts** haul to refineries or straight to the Heart; refineries (Sawmill, Smelter, Brickworks, Bakery, Shard Cutter) convert raw→processed (2-step max). Carts queue cutely at junctions; upgrades = speed/capacity (Ember Tree).
- **Soft adjacency nudges:** *refinery beside its node: +20% speed · road straight from mine to smelter: carts faster · nothing is gated by placement.*
- The map is **larger per Realm depth** (width ×1.15) and the wall **taller** (+1 tower slot per depth) — your scaling rule, felt immediately.

### 4.3 The Wall
Vertical fortification running the height of the screen; the Heart embedded at its center. **Starts empty.** Tower slots (4 at depth 1, +1/depth, more via Heart Levels) buildable mid-run with gold + resources; towers can be sold (50%) and replaced ("may change during a level"). Heroes occupy fixed wall posts (1–3 slots by Heart Level). Enemies physically press against the wall in waves — the wall's stone gets chipped, banners burn and re-hang (damage is *cosmetic* — no repair loop, ever).

---

## PART 5 — RESOURCES & TRADE

### 5.1 Catalog (12 goods — tight on purpose; Clicky's 50 is a warning, not a target)
| Raw (by tier) | Refined (2-step max) | Used for |
|---|---|---|
| Wood · Stone · Food (Tier A — all Realms) | Planks · Bricks · Bread | Basic buildings, towers, gear |
| Iron Ore · Coal (Tier B — depth ≥3) | Iron Bars | Advanced towers, Heart 5–7 |
| Clay · Crystal (Tier C — depth ≥6) | Pottery · Shards | End towers, Golems, Heart 8–10 |

### 5.2 Who consumes what
- **Gold (from kills):** towers, roads/carts, hero gear, market trades, some Heart Levels.
- **Resource stock (in the Heart):** buildings, refineries, most Heart Levels, Expedition supplies. *Priced per-resource* — this is what makes the Intake Rule matter.
- **Embers (prestige):** Ember Tree, hero exchange, Relic Dust crafting boosts.

### 5.3 The Faraway Market (your "bad deal, with travel time")
- **Sell:** 100 units of anything → 8 gold (vs ~40+ gold of buying power if used in builds). Instant, sad, useful for overflow.
- **Buy:** 25 units → 60 gold + **caravan arrives after 60–120s** (the ONLY timer in the game, and it's on the *wrong side* of the deal — by design).
- **Mystery Relic offer** (rare, expensive): the gacha's emergency tap.
- Heart Level 6 (Great Market) softens rates ~30% — still never the strategy.

---

## PART 6 — PRESTIGE: "MOVING DAY" (your exact sequence)

1. **Valley pacified** → the Heart glows white-hot, the king grumbles his verdict. The button reads *"One More Kingdom."*
2. **Moving Day (the prestige moment — the game's trailer shot):** every cart, stockpile, and building dissolves into light-streams that spiral into the Heart; the crystal swells; the screen goes warm-white. **Everything built is consumed** — mechanically and beautifully.
3. **Embers settle:** stock converts to Embers (value-based; refined goods ≈ 2× raw; boss kill × depth multiplier; ruin caches & Expedition relics **survive as always**). The Chronicle paints the Realm's page ("The Age of the Wolf-Winter: the Heart held. It travels on.") — loss framed as heritage (round-5 doctrine, kept).
4. **The Ember Tree screen** (7.2): spend Embers; **exchange heroes** for stronger tiers here (your rule — the only place rosters change).
5. **The Heart re-ignites on the next Realm:** a fresh procedural Wilds (bigger, taller wall, new faction, next resource tier if due), Heart back to Level 1 (your rule), with all permanent power intact. **The next Realm is visibly easier AND richer** — Era Grace from the Ember Tree + your unlocked Relics + your skill.

*Optional "keep playing" (Victory Lap/Expedition) exists BEFORE Moving Day, with sharply diminishing returns — your "won't make much more progress" rule, tuned to make moving on feel right.*

---

## PART 7 — PROGRESSION SYSTEMS (trees + relics — the standing asks)

### 7.1 The two trees
1. **Heart Levels (run tree, 1→10)** — Part 3.3. Resets each Realm. The ultimate goal lives at its top.
2. **The Ember Tree (permanent)** — below.

### 7.2 The Ember Tree (~28 nodes, 4 branches — the prestige upgrades you asked for)
| Branch | Example nodes |
|---|---|
| **Mastery** (the Heart) | *Heart Mastery I–V* (cap +1 each — the ultimate-goal ladder) · *Kindling* (start each Realm with Heart-2) · *Deep Stores* (starting stock) |
| **War** | *Veteran's Blood* (heroes +10%) · *Tower Craft* (towers −15% cost) · *Hero Exchange* unlocks (Knight→Cavalier→Paladin, Ranger→Warden, Mage→Archmage) · *Banner Slots* (+1 hero slot earlier) |
| **Industry** | *Cart Roads* (+25% cart speed) · *Long Shifts* (extractors +15%) · *Fine Tools* (refineries +1 tier unlocked) · *Delver's Eye* (caches reveal their type) |
| **Fate** | *Reliquarian* (+relic odds) · *Appraisal* (caches: pick 1 of 2) · *Market Grace* (better Faraway rates) · *Expedition Luck* (Expedition relic chance +) |

Node rules (from meta-progression canon, 1.2): **options over raw stats** — half the nodes unlock things; numbers stay modest; free respec always.

### 7.3 Heroes (your static-hero rule)
- **Roster per Realm is locked at selection** (1–3 slots by Heart Level). Roster *changes* only at the Ember screen ("exchange them for stronger heroes during prestige") — hero tiers I→IV per class, unlocked via Ember Tree.
- **Mid-run growth = equipment** (the same hero, better sword/armor at the Smithy — gold + resources): allowed because it isn't an exchange. Plus in-battle level-ups from kill streaks (visual: stars on their helms).
- Personalities & names (Gnorp's rule): Hilda the Bold plants her banner; Old Fenrick grumbles between volleys.

### 7.4 Towers (wall defenses — built during the run)
Archer Post · Ballista · Mage Spire · Catapult · Fire Basket (slow) · Bell Tower (aura: nearby towers +15%) · Storm Tower (Heart 7) · Golem Foundry (Heart 8, spawns a wall golem). All **invulnerable** (8.1). Costs: gold + Heart stock per-resource.

### 7.5 THE RELIQUARY — collectible artifacts, random, permanent (round-5 ask + Clicky fossil parallel)
- **Sources (all "you know you get one, not which"):** ruin caches in the Wilds (excavate!) · boss kill (guaranteed) · Victory Expedition (chance) · Faraway mystery offer.
- **45 Relics at 1.0** (25 common / 15 rare / 5 legendary), one clean effect each, **permanently active once owned**, duplicates → **Relic Dust** → craft any missing one (pity). Codex pages with lore + completion tiers (+1–3% all output).
- Examples: *The Silver Chalice* (farms +20%) · *Cartographer's Lens* (see the boss's composition before summoning) · *War Drum* (heroes frenzy at low wall pressure) · *Ghost Lantern* (first leaker each wave returns as a friendly shade) · *Ember Stone* (Mage Spire leaves burning ground) · *Thunder Keg* (abilities −20% cooldown) · *The Unbent Crown* (+15% Embers).
- **Run variance:** the relics you find mid-Realm nudge priorities ("Ember Stone dropped — lean Mage Spire"), while the collection guarantees long-run growth → *the next Realm easier*, again.

---

## PART 8 — DESIGN CALLS (rationale for the judgment calls)

1. **Towers: no HP (your question).** Reasons: (a) your own rule — "before the boss you are not meant to lose… invulnerable"; (b) repair micro is the exact "brain power" you banned; (c) HCTH's towers work this way and players love it; (d) the *wall* can show cosmetic damage (chips, burnt banners) for stakes without upkeep. The boss's *disable* abilities (freeze a tower 8s, silence an ability) carry the tactics. If playtests crave tower HP later, it becomes a **Crown Realm modifier** (endgame optional rule), not the base game.
2. **Pre-boss leakers:** dissolve at the Heart with a small gold tax. Pure theater. Confirms "you cannot lose" while making the 3-Heart boss rule feel *sharp* by contrast.
3. **Boss fail = retry, never reset.** You said prestige is *earned* by beating the boss — so failing must not be a wall. The horde resumes; the boss waits. (If testers stall >3 failed summons, the game offers the Faraway "Mercenary Captain" — a one-time boss-weekener sold for gold. A pressure valve, not a design pillar.)
4. **Pitch 1 over Pitch 2** (0.2): the wall layout *is* Pitch 1. Pitch 2's "journey" survives as the Victory Expedition — it gives the heroes a life beyond the wall and feeds the relic gacha, at ~1 day of build cost.
5. **12 resources, 2-step chains:** Clicky Islands' top review complains about waiting and ambiguity; Factorio-grade chains would violate "without much brain power." 12 goods make the Intake Rule legible: *every player can hold the whole economy in their head.*
6. **Gold flows free; resources flow one-way.** Two currencies with different physics = the whole strategy. (War earns gold; land earns goods; the Heart decides their fate.)
7. **The Faraway Market is intentionally bad + slow.** Your words, tuned so it's a *relief valve* (fix a stuck build) and a *meme* ("the faraway kingdom scam"), never the plan.
8. **Mid-run saves at every cart arrival.** Clicky Islands shipped this in patch 1.2 and called it "should have been there from the beginning." Ours has it from day one — a session must always be interruptible.

---

## PART 9 — ART & AUDIO
- **2D painted-pixel diorama**, one continuous scene (wall as seam). Kingdom Two Crowns' mood × Tiny Kingdom's readability. The Heart's glow is the palette anchor: warm amber core, teal shadows, seasonal biome tints per Realm.
- **Gnorp's spectacle law everywhere:** cart convoys converging into the king's glow, kill-gold arcing to the treasury, builder sparks, ragdoll tumbling, the Moving Day light-stream. The Heart *pulses* with its stock.
- Readability directives (9 Kings' sin): strong unit silhouettes, hurt-only HP bars, damage numbers on big hits, morale banner, story ticker ("Fenrick's volley broke the charge!").
- Audio: soft war-drums & fiddle; satisfying *chings* at intake; the horn's braam; the Moving Day chord; quiet-hours mode. Deck speakers tested.

## PART 10 — SCOPE, TECH, ROADMAP (solo — honest)
- **Tech:** Godot 4, 2D. Battle = tick sim + sprite choreography (physics-lite ragdolls = stretch). Wilds = tilemap + dumb cart agents (no traffic sim — carts politely phase at junctions). Procedural Realms = noise + node scatter + tier tables (content-cheap by design). No networking; cloud saves; **full controller support from day one** (Deck verified target).
- **Content budget (1.0):** 10 Heart Levels · 12 goods · 8 towers · 3 hero classes × 4 tiers · 45 Relics · 28 Ember nodes · 3 enemy factions + 3 bosses · Expedition screen · Chronicle · Crown Realms (endless).
- **Phasing (the honest part — this is the biggest design yet; procedural Realms keep it tractable):**

| Weeks | Milestone |
|---|---|
| 1–3 | Wilds core: tiles, extractors, roads/carts, Intake Rule, Heart stock panel |
| 4–7 | Field core: horde sim, heroes, towers, gold/kill, readability layer |
| 8–10 | Boss gate: Summon button, 3 Heart Points, fail/retry, Victory Lap |
| 11–13 | **MOVING DAY** + Embers + Ember Tree + Heart Levels 1–5 |
| 14 | **VERTICAL SLICE = DEMO** (two Realms deep: full loop + first Moving Day) + Steam page |
| 15–17 | Relics (caches + boss + dust/codex), Expedition, Faraway Market |
| 18–20 | Heart Levels 6–10, factions 2–3, hero exchange, scaling passes → **EARLY ACCESS** |
| 21–24 | Balance (Intake pacing, boss difficulty curves), Chronicle, achievements |
| 25–27 | Crown Realms endgame, localization EN/DE/ZH, Deck polish |
| 28–30 | QA, demo-vs-Next-Fest tune, **1.0** |

- **Kill criteria:** (a) if carts+Intake isn't *satisfying to watch* by week 3 (blind testers don't smile at the convoy), simplify to auto-flows with visible counters — the rule stays, the theater flexes; (b) if the boss gate loop isn't "one more Realm" by the vertical slice, cut Expedition & Faraway first, never the Heart sequence; (c) hard content ceiling — if 30 weeks slips, ship EA at week 20 and let Realms 8–10 ride the ladder's own scaling.

## PART 11 — MARKET & GTM
- **Anchors:** Clicky Islands = **20K copies / 3 weeks at $9.99, 2 devs** (our exact price & complexity band); Here Comes the Horde = 190K owners at $6.99 on a 4-hour game (our loop, shallow); Sir We Have an Orc Problem = 2.7K reviews on incremental TD; Thronefall/Becastled = the wall fantasy's pull. **Price $9.99** (Clicky parity), EA→1.0 with a demo at Next Fest.
- **The GIFs:** (1) carts convoying into the pulsing Heart while the horde breaks on the wall; (2) Moving Day — the whole kingdom dissolving into the king as he grumbles; (3) a Relic popping from a ruin cache. Store copy: *"Feed His Hungry Majesty. Just one more kingdom."*
- **Audience bridges:** Clicky Islands & incremental-TD players (the meta/artifact crowd), HCTH & Dwarves players (the auto-battle crowd), Kingdom/Thronefall players (the wall crowd) — three warm audiences, one game each has half of.
- Localization EN/DE/ZH at EA (cheap wins, per every case study). Outcomes: Clicky-tier floor (20–30K) is a strong solo debut; HCTH showed the upside lane for readable auto-battlers is six figures of copies.

## PART 12 — RISKS
| Risk | Mitigation |
|---|---|
| Scope (logistics + TD + autobattler + roguelite) | Procedural Realms = content-cheap; phasing & kill criteria (10); EA path |
| The Intake Rule confuses newcomers | Demo teaches by one guided build (wood→planks→Heart) ≤5 min; every panel shows flows with arrows |
| Pre-boss boredom ("why watch an unwinnable fight?") | It's a gold faucet + spectacle + build time; Summon button always visible; foragers who want stakes can summon early (skill expression!) |
| Boss difficulty spikes | Retry-friendly by design; Mercenary valve (8.3); difficulty per Realm depth is data |
| "Another castle defense" perception | Every asset leads with the king + Moving Day — no competitor has the image |

---

## APPENDIX A — RESEARCH LINKS (round 6)
- Clicky Islands: [Steam](https://store.steampowered.com/app/4178790/Clicky_Islands/) · [itch page (goals, fossils→artifacts, meta tree)](https://karrot-fang.itch.io/clicky-islands) · [Markan sales estimate](https://markan.games/games/4178790-clicky-islands/) · [Steam community (pacing complaints)](https://steamcommunity.com/app/4178790/) · [launch coverage (20K copies, 45 artifacts, 140 perks)](https://www.gameindustry.com/news-industry-happenings/clicky-islands-brings-city-building-and-palworld-pals-to-steam/)
- Auto-battler lane: [Here Comes the Horde — cixgaming first look](https://cixgaming.com/articles/here-comes-the-horde-first-look/) · [SteamDB](https://steamdb.info/app/5066010/charts/) · [Dwarves: GDL](https://store.steampowered.com/app/2205850/Dwarves_Glory_Death_and_Loot/)
- Wall-defense lane: [Nodal — games like Kingdom Two Crowns](https://nodal.gg/game/kingdom-two-crowns-701160) · [Becastled](https://store.steampowered.com/app/…) via Nodal compendium · [Champions of Gods — base-building TD 2026 roundup](https://championsofgods.com/base-building-tower-defense-games/) · [PCGamesN best TD 2026](https://www.pcgamesn.com/best-tower-defense-games)
- Logistics lane: [Mindustry (itch)](https://anuke.itch.io/mindustry) · [Eneba — games like Factorio](https://www.eneba.com/hub/games/games-like-factorio/) · [Game Foundry — factory games where watching is the point](https://gamefoundry.games/blog/factory-games-most-satisfying-automation) · [vgtimes — 100 best building games (Riftbreaker/Mindustry notes)](https://vgtimes.com/top-and-the-best/170960-best-building-games.html)
- Incremental TD lane: [incrementalgames.org best-of-2026 (Orc Problem, Outhold ecosystem)](https://incrementalgames.org/guides/best-incremental-games-2026) · [Exponent press kit (Core Index meta)](https://retromagine.itch.io/exponent-the-scaling-tower-defense) · [Zombie Tower Survivor devlog (328-node tree)](https://alexsloth.itch.io/zombie-tower-survivor/devlog/1666824/incremental-mode-massive-skill-tree)
- Prestige/meta canon (round 5, kept): [Against the Storm devlog](https://www.moddb.com/news/devlog-4-meta-progression-new-biome-and-more) · [Heroic Labs meta progression](https://heroiclabs.com/blog/what-is-meta-progression-in-games/index.html) · [r/roguelites meta done right](https://www.reddit.com/r/roguelites/comments/16s2tvf/how_to_do_meta_progression_the_right_way/)

## APPENDIX B — YOUR TASTE LIST → SYSTEM MAP
Tiny Kingdom/Combolands → the Wilds' placement nudges · 9 Kings → build-then-autobattle (ours readable) · When Chests Rain/Slotbound/Unfair Flips → Relic gacha + Expedition · Clicky Islands → Heart Levels + Ember Tree + Relic fossils · Dwarves GDL/Idle Battles → hero auto-battle with personality · Castillon → build/defend split (ours stress-free) · Thronefall/K2C/Bad North → the wall · Forager/Gnorp → spectacle + incremental comfort · Beyond The Blight/Deeplands/Sword & Banner → escalating runs · Northgard/Arclands/Wanderburg → medieval cozy building · Die in the Dungeon/Glückslegion → run variance.

*First move after this doc: weeks 1–3. When the first cart convoy rolls into a pulsing Heart while the horde breaks on the wall — record that 10 seconds. It is the game.*
