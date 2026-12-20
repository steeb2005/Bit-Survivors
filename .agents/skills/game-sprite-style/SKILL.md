---
name: game-sprite-style
description: >-
  Enforces the exact Bit Survivors 16x16 enemy (and 32x32 boss) pixel-art
  sprite sheet style, palette, outline, shading, and Move/Attack/Hit/Death
  animation recipes. Use whenever generating, editing, or validating enemy
  or boss sprite sheets for Bit Survivors.
---

# Bit Survivors — Enemy Sprite Style Guide

> Reverse-engineered from all **34 enemy sprite sheets** in `E:\godot\Assets\SurvivorsStarterKit_v1.0\Enemies\` (plus cross-checked against `animations.json`, `Tiles/`, `Bosses/`, and Bit Survivors' `scripts/data/db.gd`). Every dimension, hex value, bounding box, blend formula, and animation delta below was measured directly from pixel data and visually confirmed at 1×–10× scale.

---

## 1. Exact Sprite Sheet Specifications

### 1.1 Standard Enemy Sheet (`16×16` Cells)

Every regular enemy in `Enemies/Enemy_<Name>.png` obeys a single rigid layout:

| Property | Exact Spec | Measured Across 34/34 Sheets |
|---|---|---|
| **File format** | PNG, 8-bit **RGBA** (`mode="RGBA"`) | 34 / 34 |
| **Alpha channel** | **Strict binary alpha** (`0` or `255` only — zero semi-transparent pixels) | 34 / 34 (0 partial-alpha sprites) |
| **Cell size** | `16 × 16` px | 34 / 34 |
| **Grid layout** | `6 columns × 3 rows` | 34 / 34 |
| **Sheet dimensions** | `96 × 48` px | 34 / 34 |
| **Unused grid cells** | Row 0 cols 4–5; Row 1 cols 2–5 — **100% transparent (`alpha=0`)** | 0 violations |
| **Filtering / scaling** | Nearest-neighbor (point), integer scaling (`2×`, `3×`, `4×`) | — |
| **Optional Strips** | `Strips/Enemy_<Name>_{Move,Hit,Death}.png` (`64×16`, `32×16`, `96×16`) | 100% bit-identical to sheet rows |

### 1.2 Row Definitions, Frame Counts & FPS

| Row Index (0-based) | Animation Name | Columns Used | Frame Count | Suggested FPS (`animations.json` & `db.gd`) | Loop |
|---|---|---|---|---|---|
| **Row 0** (`y = 0..15`) | `Move` | `0..3` | **4** | **8 FPS** | `true` |
| **Row 1** (`y = 16..31`) | `Hit` | `0..1` | **2** | **12 FPS** | `false` |
| **Row 2** (`y = 32..47`) | `Death` | `0..5` | **6** | **12 FPS** | `false` |

> **Important Note on `Attack`:** Standard `16×16` enemies in this pack do **NOT** have an `Attack` row (enemies deal contact damage while looping `Move`). Only `32×32` **Bosses** (`Boss_*.png`, `256×128`, `8 cols × 4 rows`) include an `Attack` row:
> - Row 0: `Move` (4 frames, 6 FPS, loop)
> - Row 1: `Attack` (4 frames, 8 FPS, one-shot)
> - Row 2: `Hit` (2 frames, 12 FPS, one-shot)
> - Row 3: `Death` (8 frames, 12 FPS, one-shot)
>
> Section 4.2 still provides an actionable `Attack` recipe derived from all 6 Boss sheets for any future boss or 4-row custom enemy.

### 1.3 Facing Direction, Anchoring & Margins

- **Actual Facing Convention (Critical!):** Although `animations.json` carries a generic pack note saying *"Characters face RIGHT — flip horizontally for left"* (which applies to Heroes and Projectiles), **all 34 enemies are drawn FRONT-FACING (straight-on chibi view)**.
  - **22 / 34** enemies have **100% bilaterally symmetric Move F0 silhouettes**.
  - **33 / 34** enemies have **≥ 90% silhouette symmetry**.
  - Only subtle props/features lean right (`Goblin`'s dagger on right `x=14`, `Rat`'s tail on right `x=14`, `Snowman`'s carrot nose & scarf tail pointing right, `Worm`'s head leaning 1px right).
  - *Procedural rule:* Always build the enemy facing **front-on**, centered horizontally at `x = 7.5` (columns `0..15`). Place any asymmetric handheld weapon, nose, or tail on the **right** side (`x = 9..15`) so Godot's `sprite.flip_h = dir.x < 0.0` flips it naturally.
- **Horizontal Padding & Bounds (Move F0 across 34 enemies):**
  - Width: `12–16` px (mean **15.1 px**). `21/34` touch `x=0` and `22/34` touch `x=15` (wide ears, wings, arms, legs, or claws). Compact bodies sit at `x = 1..14` or `x = 2..13`.
  - Center horizontally so `(xmin + xmax) / 2` lies in `[7.0, 8.0]`.
- **Vertical Baseline (`ymax`) & Top Headroom (`ymin`):**
  - **Top margin rule (`ymin >= 1` on Move F0 — MANDATORY):** **0 / 34** enemies touch `y = 0` on Move F0 (`ymin` is `1` on 14 sprites, `2` on 7, `3` on 7, `4` on 4, `6` on 2). **Row `y = 0` MUST stay empty on Move F0** because:
    1. `Hit F1` shifts Move F0 up by `-1 px` (`dy = -1`) — any pixel at `y = 0` would clip off the cell!
    2. Walk/bob frames (`Move F1/F3` or apex frames) frequently rise by `-1 px` into `y = 0`.
  - **Ground Baseline (`ymax` on Move F0):**
    - **Grounded mobs** (`22 / 34` sprites — humanoids, slimes, walkers, plants, mimics, golems): bottom outline sits directly on **`ymax = 15`** (the very bottom row of the cell).
    - **Low crawlers / squat critters** (`5 / 34` — `Beetle`, `Crab`, `Ghost`, `Wisp`, `Spider`): `ymax = 13` or `14`.
    - **Airborne flyers / floaters** (`7 / 34` — `Bat`, `Bee`, `Crow`, `Eyeball`, `Flame_Skull`, `Jellyfish`, `Skull`): `ymax = 11..13` (leaving **2–4 transparent rows** below the body to read as hovering/flying).

---

## 2. Concrete Palette Tables & Color Rules

### 2.1 Master Palette Discipline

- **Total unique colors across all 34 Move rows combined:** **79** (heavily shared across the pack).
- **Colors per individual enemy sprite (Move row, including `#221830` outline):**
  - **Range:** `5–13` colors (`4–13` on Frame 0).
  - **Target sweet spot:** **6–10 total colors** (median **8.0**, mean **8.53**).
  - Simple/iconic mobs (`Slime`, `Bat`, `Skeleton`, `Skull`, `Spider`): **5–6 colors** (1 outline + 1 primary ramp + 1 eye/accent).
  - Clothed/multi-material mobs (`Goblin`, `Zombie`, `Imp`, `Snowman`, `Eyeball`, `Shroom`): **10–13 colors** (1 outline + 2–3 three-stop material ramps + 1–2 eye/specular accents).

### 2.2 Universal Anchor & Accent Colors

| Role | Exact Hex | RGB | HSV (`H°, S%, V%`) | Luma `Y` | Used By |
|---|---|---|---|---|---|
| **Universal Outline** | `#221830` | `(34, 24, 48)` | `265°, 50%, 19%` | `29.7` | **34 / 34** enemies (exterior outline + interior creases/dark eyes) |
| **Dark Mouth / Blush Shadow** | `#6E223C` | `(110, 34, 60)` | `340°, 69%, 43%` | `59.7` | 14 / 34 (mouth interiors, tongue shadow, cheek dimples) |
| **Glowing Red Eye / Gem** | `#FF4660` | `(255, 70, 96)` | `352°, 73%, 100%` | `128.3` | 11 / 34 (`Bat`, `Skeleton`, `Skull`, `Mummy`, `Rat`, `Spider`, `Crow`, `Mimic`, `Grimoire`, `Eyeball`, `Snake` tongue) |
| **Glowing Gold Eye / Flame** | `#FFE25A` | `(255, 226, 90)` | `50°, 65%, 100%` | `219.2` | 8 / 34 (`Goblin`, `Zombie`, `Imp`, `Pumpkin`, `Snake`, `Cultist`, `Biter_Plant`, `Magma_Slime`) |
| **Glowing Cyan Eye / Magic** | `#82F4FF` | `(130, 244, 255)` | `185°, 49%, 100%` | `211.2` | 3 / 34 (`Crystal_Golem`, `Cultist`, `Flame_Skull`) |
| **Warm Specular / Teeth / Fangs** | `#FFF8EC` | `(255, 248, 236)` | `38°, 8%, 100%` | `248.7` | 13 / 34 (fangs, teeth, claws, glossy glints, bone glint) |
| **Pure White Specular / Sclera** | `#FFFFFF` | `(255, 255, 255)` | `0°, 0%, 100%` | `255.0` | 7 / 34 (snow, eyeballs, candle wax, pages, Hit/Death flash) |

### 2.3 Core 3-Stop Material Ramps (Exact Measured Hex Values)

Every material in the pack uses a **3-stop ramp** (`Shadow → Midtone → Highlight`), occasionally adding a 4th tiny specular glint on wet/glowing surfaces. Reuse these exact ramps whenever possible so generated enemies blend seamlessly with the starter kit:

| Material Family | Shadow (HSV) | Midtone (HSV) | Highlight (HSV) | Optional Glint | Reference Sprites |
|---|---|---|---|---|---|
| **Vibrant Green** | `#38843E` `(125°,58%,52%)` | `#64BA4A` `(106°,60%,73%)` | `#A0E26A` `(93°,53%,89%)` | `#FFF8EC` | Goblin, Cactus, Snake, Toad, Biter Plant |
| **Slime / Jelly Green** | `#3F7358` `(149°,45%,45%)` | `#60CE68` `(124°,53%,81%)` | `#92DF8D` `(116°,37%,87%)` | `#E2FFD6` | Slime (Jelly Cube uses `#349650 → #60CE68 → #96E880`) |
| **Undead Olive** | `#4A784C` `(123°,38%,47%)` | `#74AA5C` `(102°,46%,67%)` | `#A4D278` `(91°,43%,82%)` | — | Zombie |
| **Crimson / Red** | `#98263C` `(348°,75%,60%)` | `#E04044` `(358°,71%,88%)` | `#FF766A` `(5°,58%,100%)` | `#FFF8EC` | Imp, Crab, Shroom, Biter Plant, Snowman scarf |
| **Pink / Flesh** | `#BA4C7C` `(334°,59%,73%)` | `#F080A4` `(341°,47%,94%)` | `#FFB8CC` `(343°,28%,100%)` | — | Jellyfish, Worm, Rat ears/tail, Cactus flower |
| **Orange / Pumpkin** | `#B04C28` `(16°,77%,69%)` | `#EE7C2C` `(25°,82%,93%)` | `#FFB24E` `(34°,69%,100%)` | `#FFE25A` | Pumpkin, Snowman nose |
| **Magma / Fire** | `#90362E` `(5°,68%,56%)` | `#E8602C` `(17°,81%,91%)` | `#F48F61` `(19°,60%,96%)` | `#FFB07C` | Magma Slime (Flames use `#FF963C → #FFF6BE`) |
| **Gold / Amber** | `#C4882C` `(36°,78%,77%)` | `#F6C43E` `(44°,75%,96%)` | `#FFF082` `(53°,49%,100%)` | — | Bee, Mimic trim, Crow beak |
| **Wood / Leather** | `#68402E` `(19°,56%,41%)` | `#98623E` `(24°,59%,60%)` | `#C88C5C` `(27°,54%,78%)` | — | Goblin tunic, Mimic chest, Candle base, Worm dirt |
| **Bone / Ivory** | `#A08C74` `(33°,28%,63%)` | `#D6C8AA` `(41°,21%,84%)` | `#F4ECD6` `(44°,12%,96%)` | `#FFF8EC` | Skeleton, Flame Skull, Imp horns |
| **Tan / Bandage / Stem** | `#AA9276` `(32°,31%,67%)` | `#DCC8A4` `(39°,26%,86%)` | `#F6E8CC` `(40°,17%,96%)` | — | Mummy (`#BAA080` extra), Shroom stalk, Toad belly |
| **Royal Blue** | `#3658B2` `(224°,70%,70%)` | `#5492E8` `(215°,64%,91%)` | `#92CEFF` `(207°,43%,100%)` | `#FFFFFF` | Beetle, Zombie shirt, Eyeball iris, Wisp (`#3852B2`) |
| **Ice / Crystal Cyan** | `#5AA8CE` `(200°,56%,81%)` | `#96E0F4` `(193°,39%,96%)` | `#D6FAFF` `(187°,16%,100%)` | `#82F4FF` | Crystal Golem, Wisp (`#AAE8FA → #C7F1F6`) |
| **Arcane Purple** | `#4C2C78` `(265°,63%,47%)` | `#7448AA` `(267°,58%,67%)` | `#A470D6` `(271°,48%,84%)` | — | Cultist, Grimoire (`Bat` uses `#7E4CA6 → #B27CD4`) |
| **Dark Slate / Chitin** | `#2E2844` `(253°,41%,27%)` | `#463E60` `(254°,35%,38%)` | `#6C6286` `(257°,27%,53%)` | — | Spider, Crow, Bee stripes, Imp wings, Snowman hat |
| **Cool Stone / Fur** | `#686880` `(240°,19%,50%)` | `#9696AA` `(240°,12%,67%)` | `#C4C4D4` `(240°,8%,83%)` | — | Crystal Golem body, Rat fur, Goblin dagger |
| **Cool White / Spectral** | `#B8B2CC` `(254°,13%,80%)` | `#E6E4F0` `(250°,5%,94%)` | `#FFFFFF` `(0°,0%,100%)` | — | Snowman, Candle wax, Grimoire pages, Eyeball sclera (`Ghost` uses `#8D82C2 → #E2E8FF → #EFF1F9`) |

### 2.4 Hue-Shifting & Luminance Rules (For Inventing New Ramps)

When designing a brand-new material ramp not listed above, follow the pack's exact HSV progression:

1. **Shadows shift COOLER (toward violet/indigo `240°–270°`), higher saturation, lower value:**
   - Warm hues (Red/Orange/Yellow/Brown): decrease Hue by **`-7° to -12°`** per step toward crimson/purple.
   - Greens: increase Hue by **`+13° to +25°`** per step toward teal/blue-green.
   - Blues/Cyans: increase Hue by **`+7° to +10°`** per step toward indigo.
   - Value drops by **`-18% to -28%`** from Midtone; Saturation stays equal or rises **`+3% to +8%`**.
   - **Never use pure neutral gray (`S = 0%`) for shadows or stone.** Always infuse cool indigo (`H = 240°–255°, S = 8%–19%`).
2. **Highlights shift WARMER (toward sunlight yellow `50°` or sky cyan `185°`), lower saturation, higher value:**
   - Warm hues & Browns: increase Hue by **`+5° to +10°`** toward yellow.
   - Greens: decrease Hue by **`-10° to -15°`** toward yellow-lime.
   - Blues: decrease Hue by **`-7° to -10°`** toward cyan.
   - Value rises **`+12% to +22%`** (capped at `95%–100%`); Saturation drops **`-8% to -25%`** (pastel-bright, never neon-muddy).
3. **Ground Floor Contrast Law:**
   Measured mean luminances of the 4 official biome tilesets:
   - `Tiles_Dungeon_16px`: **Y = 77.9** (dark slate `#3C384C / #4E4A60 / #625E76`)
   - `Tiles_Grass_16px`: **Y = 126.5** (mid-green `#4C864C / #5C9C56 / #7CBA64`)
   - `Tiles_Sand_16px`: **Y = 198.4** (bright tan `#D6B878 / #EACE8E / #F8E4B0`)
   - `Tiles_Snow_16px`: **Y = 226.0** (very bright cool white `#C8D2EA / #E4EAF6 / #FFFFFF`)
   - **Why `#221830` (Y = 29.7) works everywhere:** Even on the darkest dungeon tile (`Y = 77.9`), the `#221830` outline creates a dark moat, while the sprite's **highlight band (`Y = 140–245`)** pops cleanly on Dungeon/Grass and the **outline + shadow band (`Y = 30–115`)** pops cleanly on Sand/Snow.
   - **Rule:** Every enemy MUST have at least **≥ 25% of its body pixels with `Y ≥ 130`** (for dark floors) AND a **continuous `#221830` exterior outline** (for bright snow/sand floors). Even dark enemies (`Spider`, `Crow`) carry bright `#6C6286` top highlights + `#FF4660`/`#F6C43E` high-contrast eyes/beaks.

---

## 3. Step-by-Step Silhouette, Outline, Shading & Detail Rules

### 3.1 Step 1 — Archetype Proportions & Silhouette Blueprint

At `16×16` pixels (minus `2px` total exterior outline = **`14×14` max interior canvas**), readability at `1×` scale depends entirely on bold, instantly recognizable silhouettes. Choose one of the pack's 5 structural archetypes:

| Archetype | Pack References | Target `W × H` (incl. outline) | `ymax` Baseline | Proportions & Signature Silhouette Cues |
|---|---|---|---|---|
| **1. Chibi Humanoid** | Goblin, Zombie, Skeleton, Mummy, Cultist, Imp, Snowman, Cactus | `14–16 × 14–15` | `15` | **1:1 Head-to-Body ratio!** Oversized head occupies **47%–55%** of height (`7–8 px` tall, `8–12 px` wide); compact torso (`3–4 px` tall); stubby **2px-core legs** (or 1px bone legs) separated by a `2–4 px` crotch gap (`y=13..15`); short **1–2 px thick arms** extending outward to `x=0..15`. Iconic head silhouette (pointy ears, hood, horns, blocky cranium). |
| **2. Tank / Construct** | Crystal Golem, Mimic, Grimoire, Candle | `15–16 × 13–15` | `15` | **Small/sunken head** (`3–4 px` tall) or **no distinct neck**; broad rectangular/trapezoidal core (`10–14 px` wide); **thick 2–3 px-core arms & legs** tucked tight into broad shoulders (Crystal Golem) or rigid geometric box outline (Mimic, Jelly Cube). Heavy interior `#221830` structural seams (`14–24 px`). |
| **3. Slime / Blob / Hop** | Slime, Magma Slime, Jelly Cube, Toad, Pumpkin, Shroom | `14–16 × 10–13` | `15` | **Flat bottom resting flush on `y=15`**; low, wide rounded dome (`W=14–16`, `H=10–12`, `ymin=3..6`). Zero limbs (or tiny stubby underside feet on Toad/Shroom). Strong upper-left specular dome reads instantly as squishy/gelatinous. |
| **4. Beast / Critter** | Rat, Spider, Beetle, Crab, Snake, Worm, Biter Plant | `14–16 × 10–15` | `13–15` | **Extreme defining appendage** dominates the silhouette: giant round ears + curling tail (`Rat`), wide raised pincers (`Crab`), 6–8 **1px outline-only spindly legs** spanning `x=0..15` (`Spider`, `Beetle`), S-coiled upright hood (`Snake`), huge toothed jaw wider than stem (`Biter Plant`). |
| **5. Flyer / Floater** | Bat, Bee, Crow, Eyeball, Ghost, Skull, Flame Skull, Jellyfish, Wisp | `12–16 × 10–14` | `11–14` | **Elevated 2–4 px above `y=15`** (clear air beneath body!). Either **wide horizontal wingspan (`W=16`)** flanking a tiny `6–8 px` central torso (`Bat`, `Bee`, `Crow`), or a **tapered/wavy dangling underside** (`Ghost` scalloped hem, `Jellyfish` tentacles, `Eyeball` optic nerves, `Wisp` teardrop flame). |

### 3.2 Step 2 — Outline & Linework Rules

1. **Exact Outline Color:** **`#221830`** — **never `#000000`** (true black looks harsh and dead against the pastel/cel palette).
2. **Continuous 1 px Exterior Outline (4-Connected / Cut Corners):**
   - Measure across all 34 sprites: **98.7%** of exterior boundary pixels are `#221830` (**100%** on 33/34 sprites).
   - **Strictly 1 px thick**, applied using **4-connected (orthogonal) dilation** of the interior body mask — **NOT** 8-connected dilation!
   - Quantitative proof: across all 34 Move F0 sprites, `1,659` outline pixels touch the body orthogonally vs only `13` diagonal-only corner pixels (`< 0.8%`).
   ```
   CORRECT (4-connected / rounded corners):     WRONG (8-connected / blocky corners):
       . # # # .                                    # # # # #
       # B B B #                                    # B B B #
       # B B B #                                    # B B B #
       . # # # .                                    # # # # #
   ```
   - **Sole sanctioned selective-outline exception (`Jellyfish`):** Ultra-thin **1 px trailing tendrils/tentacles** that would turn into solid `#221830` blobs if outlined may be drawn directly in the darkest ramp shadow (`#BA5080`) without a `#221830` wrapper. In contrast, `Spider` and `Beetle` 1 px legs ARE drawn directly in `#221830` (outline-only legs).
3. **Interior `#221830` Creases & Separation Rules:**
   - Average `8.9 px` of interior `#221830` per sprite (range `0–24 px`).
   - **Use interior `#221830` ONLY for:**
     1. **Eyes & mouths** on dark-eyed mobs (`Slime`, `Ghost`, `Candle`, `Shroom`, `Goblin` mouth, `Skeleton` eye sockets & jaw).
     2. **Hard mechanical/anatomical dividers** where two adjacent shapes share a similar value: chest lid / tooth-jaw gap (`Mimic`, 24 px), ribcage/armpit gaps (`Skeleton`, 22 px), stone shoulder/chest cracks (`Crystal Golem`, 18 px), wing-case split (`Beetle`, 16 px), head-to-body chin line (`Goblin`, `Imp`), or brow line.
   - **Do NOT outline every color band** (e.g., `Cultist` has `0` interior `#221830` pixels — hood opening uses dark `#342848` instead; `Pumpkin` has `0` — ribs use shadow `#B04C28`). Over-outlining turns a `16×16` sprite muddy!

### 3.3 Step 3 — Shading, Light Direction & Depth Rules

1. **Strict Top-Left Light Source (`(-0.9, -2.0)` measured vector):**
   - Verified quantitatively: **29/34** sprites are top-lit, **32/34** are left-lit.
   - Paint every convex volume (head, torso, dome, limb) in **3 flat cel-shaded bands**:
     - **Highlight (top & upper-left 1–2 px rim):** `~20–30%` of material area.
     - **Midtone (center & core mass):** `~45–55%` of material area.
     - **Shadow (bottom 1–2 px + right-side 1 px edge):** `~20–30%` of material area.
   - **Never pillow-shade** (do NOT put highlight in dead center surrounded by shadow on all 4 sides). Even on symmetrical sprites (`Slime`, `Pumpkin`, `Crystal Golem`), shift the brightest cluster 1–2 px **up and left** of center!
2. **Zero Dithering:**
   - Across all 34 Move F0 sprites combined, only **10** `2×2` checkerboard pairs exist (avg `0.29` per sprite). Use **clean, solid pixel clusters** — never checkerboard dithering.
3. **Far-Limb, Recessed-Area & Under-Form Darkening:**
   - Because enemies are front-facing, depth separation is achieved by darkening **recessed or rear planes** by 1 full stop (using the ramp's Shadow color instead of Midtone):
     - **Right-side (shadow-side) limb / wing / shoulder** gets Shadow on its outer & bottom edge while left-side limb gets Highlight on top-left.
     - **Recessed limbs / under-chin / behind-cape / inner thighs** drop directly to the Shadow stop (e.g., `Zombie` pants under tunic, `Goblin` neck under jaw, `Skeleton` rib shadows, `Rat` belly under head, `Crow` under-wings).
     - **Back/trailing legs during walk cycles** drop 1 stop darker or step 1 px higher (`ymax = 14` vs grounded foot at `ymax = 15`).
4. **High-Contrast Face & Specular Polish (Readability at `1×` Scale):**
   - **Eyes are the #1 focal point:** Place eyes at `y = 4..7` (humanoids/flyers) or `y = 10..12` (low slimes), spaced **`2–4 px` apart** symmetrically around center (`x = 5..6` and `x = 9..10`).
     - Dark/shadowed faces → **glowing `1×1` bright eyes** (`#FF4660`, `#FFE25A`, or `#82F4FF`), optionally framed by a `1 px` `#221830` socket (`Skeleton`, `Bat`).
     - Bright/pastel faces → **`1×1` or `1×2` `#221830` dot eyes** (`Slime`, `Ghost`, `Snowman`, `Toad`).
   - **Mouth / Blush:** Optional `2–4 px` horizontal dark mouth (`#221830` or `#6E223C`) `1–2 px` below eyes, sometimes with `1–2` single-pixel `#FFF8EC` fangs (`Bat`, `Goblin`, `Biter Plant`, `Mimic`).
   - **Specular glint:** Place `1–2` pixels of `#FFF8EC`, `#FFFFFF`, or ramp glint (`#E2FFD6`, `#D6FAFF`) at the upper-left apex of slimy, glassy, metallic, or wet surfaces.

---

## 4. Animation Recipes (Row by Row)

### 4.1 Row 0 — `Move` (4 Frames, 8 FPS, Loop)

Measured frame-to-frame pixel change is bold and readable: **40%–84%** of pixels change between consecutive frames on walkers/flyers/hoppers, and **16%–43%** on subtle crawlers/slimes. **Exactly 17 / 34** enemies use a symmetric **`A – B – A – C`** (`F0 == F2`) loop; the other **17 / 34** use a 4-frame **`A – B – C – D`** wave/cycle. Pick the recipe matching your archetype:

| Move Pattern | Pack Examples | Frame-by-Frame Recipe (`F0 → F1 → F2 → F3`) |
|---|---|---|
| **A. Bipedal Stride (`F0 == F2`)** | Goblin, Skeleton, Zombie, Mummy, Crystal Golem, Rat, Cactus, Shroom | **F0 (Contact / Neutral):** Both feet grounded (`ymax=15`), body at rest (`ymin=1..2`).<br>**F1 (Left Step / Bob Up):** Entire upper body + head shifts **up `-1 px`** (`ymin-1`); right foot lifts `1 px` (`y=14`), left foot stays planted (`y=15`); arms counter-swing `±1 px`.<br>**F2 (Contact / Neutral):** Identical to F0.<br>**F3 (Right Step / Bob Up):** Upper body shifts **up `-1 px`**; left foot lifts `1 px` (`y=14`), right foot stays planted (`y=15`); arms reverse swing. *(Often horizontal mirror of F1's legs/arms while keeping top-left lighting consistent!)* |
| **B. Slime Squash & Stretch (`F0 == F2`)** | Slime, Magma Slime | **F0 (Neutral Dome):** `W=14, H=10` (`ymin=6, ymax=15`).<br>**F1 (Squash):** Widens `+2 px` (`W=16`), flattens `-1 px` (`ymin=7, ymax=15`), eyes drop `1 px`.<br>**F2 (Neutral Dome):** Identical to F0.<br>**F3 (Stretch / Rise):** Narrows `-2 px` (`W=12` body + 1px side drips), stretches taller `+1 px` (`ymin=5, ymax=15`), eyes rise `1 px`. |
| **C. Hop / Bounce Cycle (4-frame)** | Toad, Pumpkin, Jelly Cube, Candle, Mimic | **F0 (Rest):** Grounded (`ymax=15`).<br>**F1 (Anticipation Squash):** Compresses `1 px` down (`ymin+1, ymax=15`).<br>**F2 (Apex Leap):** Entire body lifts **`2–3 px`** off ground (`ymax=13`, `ymin-2..3`), mouth/lid snaps open on Mimic, flame stretches on Candle.<br>**F3 (Descent):** Mid-air landing (`ymax=14`, `ymin-1`), returning to F0. |
| **D. Wing Flap / Flight (4-frame or `F0 == F2`)** | Bat, Crow, Imp, Bee | **F0 (Wings Up / High):** Wings raised above shoulder line, body at lowest hover (`ymax=13..14`).<br>**F1 (Wings Mid-Down):** Wings horizontal, body rises `-1 px` (`ymax=12..13`).<br>**F2 (Wings Down / Peak):** Wings swept downward, body at highest hover (`ymax=11..12`).<br>**F3 (Recovery Mid):** Wings returning horizontal (`F1 == F3` on Bat/Crow/Imp), body drops `+1 px`. *(Bee uses fast 2-beat wing blur: `F0==F2` wings up / `F1==F3` wings down + `1 px` vertical bob.)* |
| **E. Scuttle / Crawl / Slither** | Spider, Beetle, Crab, Snake, Worm, Biter Plant | **Spider / Beetle / Crab (`F0 == F2`):** Body holds steady or bobs `1 px` (`Crab`); alternating leg pairs shift `±1 px` (`F1 == F3` for Beetle/Crab/Spider, `16%–64%` diff).<br>**Snake / Worm / Biter Plant (4-frame):** Coiled body or stem undulates horizontally `±1 px` in a traveling sine wave; Biter Plant chomps jaw (`ymin` 2→3→4→3) and Snake flicks `#FF4660` forked tongue on F2. |
| **F. Hover / Float Wave** | Ghost, Wisp, Skull, Flame Skull, Eyeball, Jellyfish, Cultist | Body bobs smoothly along a `1–2 px` vertical sine (`ymax`: `14 → 13 → 14 → 15` or `13 → 12 → 11 → 12`) while dangling hem / tentacles / flames / optic nerves ripple left-to-right across the 4 frames. |

### 4.2 Row 1 (Bosses / Optional 4-Row Sheet) — `Attack` (4 Frames, 8 FPS, One-Shot)

Standard `16×16` enemies omit `Attack`. If creating a `32×32` Boss (or a custom 4-row enemy with an `Attack` row), follow the exact 4-frame arc observed across all 6 reference Bosses (`Demon Lord`, `Reaper`, `Slime King`, `Stone Golem`, `Treant`, `Vampire Lord`):

1. **F0 — Anticipation / Wind-Up:** Compress or pull back (arms raise up on `Stone Golem`/`Treant`, scythe pulls back on `Reaper`, body squashes flat on `Slime King`, arms draw inward on `Demon Lord`, cloak opens on `Vampire Lord`).
2. **F1 — Peak Charge / Telegraphed Peak:** Hold extreme wind-up or ignite bright core/magic accent (`#FFE25A`/`#FFF082` energy orb charging on `Demon Lord`, glowing `#FFFFFF` sparkles/bats emerging on `Vampire Lord`, towering vertical stretch on `Slime King`, full arm raise on `Stone Golem`).
3. **F2 — Strike / Impact / Release:** Maximum forward/downward extension (arms slam down to ground `ymax`, scythe sweeps across front, slime pancakes wide with impact, energy orb reaches max radius, bats burst outward). **Largest silhouette delta of the 4 frames.**
4. **F3 — Follow-Through / Recovery:** Intermediate return pose halfway back to `Move F0` so the transition back to `Move` is seamless.

### 4.3 Row 1 (Enemies) — `Hit` (2 Frames, 12 FPS, One-Shot)

**100% deterministic across all 34 / 34 enemies** — generate directly from `Move F0` in code!

- **Hit F0 (White Impact Flash — Exact Algorithm):**
  1. Start from `Move F0` with **zero shift (`dx = 0, dy = 0`)**.
  2. For every opaque pixel `(x, y)`:
     - If its original color is `#221830` **AND** it has at least one 4-connected transparent neighbor (or lies on cell edge) → **keep `#221830`** (exterior outline preserved).
     - **Every other opaque pixel** (all body colors AND all interior `#221830` eyes/creases, AND any un-outlined exterior pixels like Jellyfish tentacles) → **set to pure `#FFFFFF`**.
- **Hit F1 (Red-Tinted Upward Pop Recoil — Exact Algorithm):**
  1. Take `Move F0` and **shift UP by `1 px` (`dx = 0, dy = -1`)**. *(Never shifts horizontally! This is why Move F0 must have `ymin >= 1`.)*
  2. For every opaque pixel `(x, y)` in the shifted image:
     - If its original color is `#221830` (both exterior outline AND interior eyes/creases) → **keep `#221830` unchanged**.
     - Otherwise → linearly blend **70% original RGB + 30% `#FF4048` `(255, 64, 72)`**:
       ```python
       r_out = round(0.70 * r + 0.30 * 255)
       g_out = round(0.70 * g + 0.30 * 64)
       b_out = round(0.70 * b + 0.30 * 72)
       ```
       *(Verified to `±1` rounding LSB across all 79 input colors on all 34/34 sprites!)*

### 4.4 Row 2 (Enemies) — `Death` (6 Frames, 12 FPS, One-Shot)

All 34 enemies share the **exact same 6-stage pop-and-poof cartoon dissolve** (NO corpses, NO skeletons, NO alpha fade). Let `dom` be the enemy's primary midtone body RGB (most frequent non-outline color in `Move F0`), and `acc1..acc4` be 2–4 distinct non-outline colors sampled from the enemy's palette.

| Frame | Stage | Pixel Budget & Geometry | Exact Color & Construction Recipe |
|---|---|---|---|
| **D0** | **White Flash** | Exact copy of **Hit F0** (verified **34 / 34** sprites) | Copy `Hit F0` verbatim (`#FFFFFF` interior + `#221830` exterior outline). |
| **D1** | **Implosion Squash** | `~65–75%` of F0 area (`w ≈ 0.86×`, `h ≈ 0.77×`), anchored to bottom (`ymax` unchanged or `+1` for flyers) | Nearest-neighbor shrink `Move F0`'s opaque mask by `~0.85×` width, `~0.75×` height toward bottom-center `(cx, ymax)`, fill interior pure `#FFFFFF`, apply 1 px 4-connected `#221830` exterior outline. |
| **D2** | **Core Puff Orb** | Compact `~10×9` rounded orb (`68–87 px`) centered near `(7.5, cy)` | 4-connected `#221830` outline around a `~8×7` irregular circle. Upper-left core: `#FFFFFF` + `#FFFFF9`; upper rim: `smoke_hi`; lower-right crescent shadow: `#9E8FC2` (universal lavender puff shadow) + `smoke_sh`. |
| **D3** | **Poof Burst + Debris** | Expanding `~15×12` puffy cloud (`120–138 px`) + **4 tiny `#221830`-outlined debris dots** (`1–4 px` cores) flying off top-left, top-right, left, right | Multi-lobe cloud centered on sprite with `#221830` outline, shaded top-left to bottom-right in 3 enemy-tinted pastel smoke tones:<br>• `smoke_hi = lerp(#FFFFF4, dom, 0.25)`<br>• `smoke_mid = lerp(#F4F0FA, dom, 0.35)`<br>• `smoke_sh = lerp(#C0B4D6, dom, 0.30)`<br>Scatter 4 small `1×2` or `2×2` enemy-colored debris flecks (`acc1..acc4`), each with its own `#221830` outline, around the cloud perimeter. |
| **D4** | **Hollow Smoke Ring** | `~14×11` ring (`82–102 px`) with an **empty transparent hole** (`~3×3` to `4×4`) in the center | Break the cloud into **6–7 small `#221830`-outlined puff blobs** arranged in an expanding circle around `(7.5, cy)`, shaded with `smoke_hi` (top-left) and `smoke_sh` (bottom-right), plus 1–2 trailing `1 px` outlined accent sparks at outer corners. |
| **D5** | **Dissipating Dust Motes** | `19–42 px` split into **4–6 disconnected `3×3` plus-shaped (`+`) motes** (5 px each) in an outer ring | **Drop the `#221830` outline completely!** Each mote is a `3×3` `+` cross:<br>• 4 outer arms: `mote_out = lerp(#998FAA, dom, 0.08)` (soft lavender-gray)<br>• 1 center pixel: `lerp(#FFFFFF, smoke_hi, 0.50)` or `lerp(#FFFFFF, smoke_sh, 0.50)`.<br>*(Note: README says "end empty", but all 34/34 actual PNGs put these fading dust motes in D5 — the engine despawns the sprite immediately after D5 finishes.)* |

```text
Visual reference of Death D2 -> D3 -> D4 -> D5 (16x16, # = #221830, . = mote_out):

      D2 (Orb)              D3 (Burst+Debris)         D4 (Hollow Ring)        D5 (Dust Motes)
     .#####.                 ##                       #                       .
    #....*#                 #..#   ##                #.# ##             .    .*.
   #.+++o*O#               ##.####**#               ### #**# #         .+.    .
  #.++++o@O#           ## #+#++o#**#               #**+#**o##O#         .           .
  #.+++oo@O#          #OO#+++++o@##             #  #++##++###                .     .*.
  #*oooo@@O#          #O#o+o+++++#             #@#####  ##**#          .    .+.     .
  #O@@@@@@O#           #++o@o@++o@#             ##*+#    #*o+#        .+.    .
   #O@@@@O#           ##++o@o@+o@@##             #++#    #++#          .         .
    ######           #A#@@@@o+@@@@#A#             ####  #*##              .     .+.
                     #A###@o@@o@###A#              #*o##*o#              .+.     .
                      #  #@@@@@@#  #               #++# #+#               .
                          ######                    ##   #
```

---

## 5. Verification Checklist (Automated Metrics & Visual Checks)

Run every newly generated enemy sheet through both the **Automated Pixel Audit** and the **Visual Inspection Gate** before shipping it into `assets/sprites/Enemies/<map>/`:

### 5.1 Automated Pixel Metrics (Pass/Fail Gates)

| # | Check | Pass Criterion |
|---|---|---|
| **1** | **Canvas & Mode** | Exactly `96 × 48` px (`16×16` cells, `6×3` grid), PNG `RGBA`. |
| **2** | **Binary Alpha** | `set(alpha_channel) <= {0, 255}` across the entire `96×48` sheet (zero semi-transparent pixels). |
| **3** | **Unused Cells Clean** | Zero opaque pixels in Row 0 cols `4..5` and Row 1 cols `2..5`. |
| **4** | **Top Headroom** | On `Move F0`, `ymin >= 1` (row `y=0` is 100% transparent so `Hit F1` doesn't clip). |
| **5** | **Baseline & Bounds** | Move F0 width `12–16 px`, height `10–15 px`, horizontal center in `[6.5, 8.5]`; grounded mobs have `ymax == 15`, flyers have `ymax in [11, 14]`. |
| **6** | **Palette Budget** | Move row (F0–F3 combined) uses **`5–13` unique RGB colors** (sweet spot `6–10`), including `#221830`. |
| **7** | **Universal Outline** | Exterior 4-connected boundary is **`≥ 95%` `#221830`** (100% unless intentional 1px un-outlined tendrils like Jellyfish). Zero pure `#000000` anywhere on sheet. |
| **8** | **Cut Corners (4-Connected)** | Diagonal-only `#221830` outline corners `< 5%` of total outline pixels (no thick boxy 8-connected corners). |
| **9** | **No Dithering** | `2×2` checkerboard non-outline patterns `≤ 2` per frame. |
| **10** | **Top-Left Lighting** | Brightest-25% centroid minus darkest-25% centroid on Move F0 has `dy < 0` (top-lit) and `dx <= 0.5` (left/top-left lit). |
| **11** | **Contrast Coverage** | On Move F0, `≥ 25%` of non-outline pixels have luminance `Y ≥ 130` (ensures visibility on dark Dungeon floor `Y=78`). |
| **12** | **Hit F0 Exactness** | `Hit F0` opaque mask == `Move F0` opaque mask (`IoU = 1.0`, `dx=0, dy=0`); palette is strictly `{#221830, #FFFFFF}`; exterior `#221830` kept, all interior pixels `#FFFFFF`. |
| **13** | **Hit F1 Exactness** | `Hit F1` opaque mask == `Move F0` shifted `(0, -1)` (`IoU = 1.0`); `#221830` unchanged; all other pixels match `round(0.70*orig + 0.30*(255,64,72))` within `±1` per channel. |
| **14** | **Death Arc Integrity** | `D0 == Hit F0`; `D1` smaller white+outline silhouette (`55%–85%` of F0 area); `D2` single compact puffball (`60–95 px`); `D3` burst cloud (`105–150 px`) with enemy-tinted smoke + accent debris; `D4` hollow ring (`70–115 px`, transparent center); `D5` `4–6` disconnected un-outlined dust motes (`15–48 px`, zero `#221830`). |

### 5.2 Visual Inspection Gate (Check at `1×` AND `6×–8×` Zoom)

- [ ] **1× Floor Readability Test:** Composite Move F0 at `1×` and `3×` over all 4 ground tilesets (`Dungeon #4E4A60`, `Grass #5C9C56`, `Sand #EACE8E`, `Snow #E4EAF6`) — silhouette and eyes must pop instantaneously on all four without squinting.
- [ ] **Silhouette Test:** Fill the sprite solid black — can you identify the enemy archetype (humanoid / tank / slime / beast / flyer) in `< 0.5s` without seeing any interior color?
- [ ] **Front-Facing Cohesion:** Place the sprite next to `Enemy_Goblin`, `Enemy_Skeleton`, `Enemy_Slime`, and `Enemy_Bat` in a lineup — head scale, limb thickness, outline weight (`#221830`), and saturation must feel drawn by the same artist.
- [ ] **Motion Readability (8 FPS Loop):** Preview Row 0 looping at 8 FPS — limbs/wings/body must show unmistakable kinetic bounce or stride (`≥ 25%` frame diff on walkers/flyers) with no unintentional `1px` jitter on static anchor parts.
- [ ] **Flip-H Sanity:** Flip the sprite horizontally (`flip_h = true`) — front-facing symmetry ensures it still looks natural when reversing movement direction in Godot.
- [ ] **Status Tint Headroom:** Because Bit Survivors applies runtime `modulate` tints for Chill, Poison, Burn, Curse, and Elite scaling (`scripts/entities/enemy.gd`), avoid overly neon/clipped `S=100%, V=100%` midtones so runtime color multiplication retains visible shading bands.
