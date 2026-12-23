# Bit Survivors — Game Data Reference

Complete data handbook: enemies, waves, bosses, weapons, projectiles, passives,
upgrades, pickups, drops and all the numbers in between.

| Document control | |
|---|---|
| Game | Bit Survivors |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Source of truth | `scripts/data/db.gd` (this doc transcribes it 1:1) |
| Last updated | 2026-12-07 — Mobile/touch controls, on-screen HUD Pause & Cheat Menu buttons, touch-friendly Cheat Menu |

> Every value below is read straight from `scripts/data/db.gd` and the systems
> that consume it (`enemy_spawner.gd`, `main.gd`, `game.gd`, `boss.gd`,
> `enemy.gd`, `pickup.gd`). If DB changes, update this file.

---

## Contents

1. [The run at a glance](#1-the-run-at-a-glance)
2. [Heroes](#2-heroes)
3. [Global difficulty scaling](#3-global-difficulty-scaling)
4. [Enemy roster (34)](#4-enemy-roster-34)
5. [Spawn eras (sections)](#5-spawn-eras-sections)
6. [Special events](#6-special-events)
7. [Bosses](#7-bosses)
8. [Weapons & evolutions](#8-weapons--evolutions)
9. [Passives](#9-passives)
10. [Level-up system](#10-level-up-system)
11. [Meta-progression shop](#11-meta-progression-shop)
12. [Pickups & drops](#12-pickups--drops)
13. [XP & leveling curve](#13-xp--leveling-curve)
14. [Projectiles & FX sheets](#14-projectiles--fx-sheets)
15. [Controls & dev hotkeys](#15-controls--dev-hotkeys)
16. [Key constants](#16-key-constants)

---

## 1. The run at a glance

- **Modes:**
  - **Classic Survival:** Choose any of the 5 maps, survive **15 minutes**, and defeat the map's **15:00 final boss** to win — then optionally **Continue (Endless)** for escalating loops (`1.5×` gold, looping bosses, Triple Endless Chests).
  - **Gauntlet Hunt:** Sectioned 5-map campaign where you hunt **3 sequential Monoliths** per map (each awakening a boss + 14-mob horde) to ascend to the next biome, keeping your full build across all 5 maps:
    - **Section I:** `Grass` ↔ `Dungeon` (random start, clear both)
    - **Section II:** `Snow` ↔ `Sand` (random start, clear both)
    - **Section III (Finale):** `CrystalCaves` (defeating `Crystal Crab` wins the Gauntlet)
- **Map Entry & Ascension:** Every map start (Classic & Gauntlet) plays a `~1.0s` downward stepped light-lance animation with `crash_land.wav` impact and burns a permanent **16-rune Nordic circle** into the ground at spawn. Clearing a non-final Gauntlet map's 3rd boss launches an upward light lance (`0.62s`, stationary camera) into the next map (40% heal + 2.5s invuln).
- **Runtime:** weapons fire automatically; you only move and pick upgrades.
- **Progression:** collect XP gems → level up → pick 1 of 3 upgrades (weapons / passives / bonuses). Max **6 weapons + 6 passives + 2 Global Elemental Cores**.
- **Gold** earned during a run is banked permanently (`total_gold`) and spent in the title-screen **UPGRADES** shop.
- **Hard caps:** 300 enemies alive at once; 220 loose XP gems (older ones merge).

---

## 2. Heroes

| Hero | Base HP | Bonus | Starter weapon |
|---|---|---|---|
| **Knight** | 110 | +1 Armor | Whip |
| **Wizard** | 90 | +10% Area | Magic Bolt |
| **Ranger** | 100 | +10% Move Speed | Knife |
| **Cleric** | 105 | +0.3 HP/s Regen | Holy Water |

Shared base stats before bonuses: **108 move speed**, 0 armor, 0 regen, **60 pickup (magnet) radius**, 5% crit chance, 0.18s i-frames after each hit.

---

## 3. Global difficulty scaling

All enemies (not bosses) multiply their DB stats by these factors as the run
timer advances (`DB.difficulty(minute)`):

- **HP** = `1 + 0.5·m + max(0, m−10)·0.55` (past `15:00`, multiplied by `1.18^(m−15)`)
- **Damage** = `1 + 0.06·m` (past `15:00`, multiplied by `1.08^(m−15)`)
- **Speed** = `min(1.2, 1 + 0.008·m)` (past `15:00`, `min(1.45, 1 + 0.008·m + 0.012·(m−15))`)

| Minute | HP × | DMG × | SPD × |
|---:|---:|---:|---:|
| 0 | 1.00 | 1.00 | 1.00 |
| 2 | 2.00 | 1.12 | 1.02 |
| 4 | 3.00 | 1.24 | 1.03 |
| 5 | 3.50 | 1.30 | 1.04 |
| 7 | 4.50 | 1.42 | 1.06 |
| 10 | 6.00 | 1.60 | 1.08 |
| 12 | 8.10 | 1.72 | 1.10 |
| 14 | 10.20 | 1.84 | 1.11 |
| 15 | 11.25 | 1.90 | 1.12 |

The HP curve is deliberately gentle before minute 10, then spikes — the late
game is about clear speed, the mid game about not getting surrounded.

On top of that, every **spawn era** has its own tier multipliers
(`DB.section_scale()`), which stack on the curve above. That is what makes an
id that returns in a later era tougher instead of identical:

| Era | hp × | dmg × | spd × | xp × |
|---|---:|---:|---:|---:|
| early | 1.00 | 1.00 | 1.00 | 1.0 |
| mid_a | 1.10 | 1.05 | 1.00 | 1.2 |
| mid_b | 1.20 | 1.10 | 1.00 | 1.4 |
| late_a | 1.30 | 1.15 | 1.02 | 1.8 |
| late_b | 1.40 | 1.20 | 1.03 | 2.2 |
| endgame | 1.50 | 1.25 | 1.05 | 2.5 |

---

## 4. Enemy roster (34)

Base stats before difficulty scaling. XP is the raw value the drop system
splits into gems. All sprites: `assets/sprites/Enemies/Enemy_<Name>.png`.
**Era** = the spawn eras the id belongs to (§5); "—" means it never spawns
naturally (dev/debug only).

| Enemy | HP | Speed | Damage | XP | Era | Notes |
|---|---:|---:|---:|---:|---|---|
| Rat | 5 | 49.5 | 4 | 1 | early | weakest trash |
| Bee | 4 | 56 | 4 | 1 | — | fastest trash tier |
| Wisp | 5 | 53 | 5 | 1 | mid_b | |
| Worm | 6 | 45 | 5 | 1 | — | dev-only |
| Spider | 6 | 51.5 | 6 | 1 | — | dev-only |
| Bat | 8 | 42 | 5 | 1 | early | ring event at 2:00 |
| Skull | 8 | 38 | 6 | 1 | early (+carry to mid_a) | sprite reused for the Cursed Skull secret pickup |
| Slime | 12 | 27 | 6 | 1 | early (+carry to mid_a) | |
| Shroom | 14 | 23.5 | 7 | 1 | early (+carry to mid_a) | slowest early trash |
| Imp | 10 | 60.5 | 7 | 2 | mid_a, mid_b | fast mid trash |
| Crow | 8 | 62.5 | 6 | 2 | — | fastest enemy in the game |
| Eyeball | 10 | 54 | 8 | 2 | — | |
| Jellyfish | 11 | 48 | 8 | 2 | — | |
| Crab | 12 | 29 | 8 | 2 | mid_a, mid_b | armoured mid trash |
| Jelly_Cube | 16 | 22.5 | 8 | 2 | — | |
| Candle | 10 | 32.5 | 7 | 2 | — | |
| Snowman | 15 | 26 | 9 | 2 | — | |
| Pumpkin | 14 | 28 | 9 | 2 | — | |
| Skeleton | 20 | 37 | 8 | 2 | mid_a, mid_b | ring event at 6:00 |
| Zombie | 22 | 32.5 | 9 | 2 | mid_a, mid_b | rush event at 4:00 |
| Goblin | 18 | 43.5 | 9 | 2 | — | dev-only |
| Ghost | 20 | 33.5 | 10 | 3 | mid_b | 75 % alpha (semi-transparent); rush event at 7:00 |
| Snake | 20 | 41.5 | 9 | 3 | — | |
| Flame_Skull | 12 | 50.5 | 11 | 3 | — | |
| Cultist | 26 | 34.5 | 11 | 3 | — | |
| Grimoire | 28 | 31 | 10 | 3 | — | |
| Mimic | 35 | 39 | 13 | 4 | late_a, late_b, endgame | base for the **Treasure Goblin** variant |
| Toad | 40 | 27 | 12 | 4 | late_a, late_b | |
| Cactus | 44 | 20 | 12 | 4 | late_a, late_b | |
| Biter_Plant | 48 | 19 | 13 | 4 | late_a, late_b, endgame | slowest non-golem enemy |
| Mummy | 70 | 22.5 | 14 | 6 | late_a, late_b, endgame | swarm event at 9:00 |
| Beetle | 84 | 24.5 | 13 | 6 | late_a, late_b, endgame | |
| Magma_Slime | 98 | 26 | 16 | 8 | late_b, endgame | swarm event at 14:30 |
| Crystal_Golem | 112 | 18 | 18 | 8 | late_b, endgame | tankiest trash; rush event at 11:30 |

**Elite variants** — see §5: HP ×4–8 (per era), damage ×1.3–1.5, speed ×0.9,
+50 XP, scale ×1.45, guaranteed chest drop.

---

## 5. Spawn eras (sections)

The run is split into **eras** (`DB.SPAWN_SECTIONS`). Each era owns a roster,
a spawn cadence, tier multipliers and an elite cadence. `interval` = seconds
between spawn ticks, `batch` = enemies per tick.

Waves enter from **one side of the screen**: a wave picks a random direction
and spreads its batch along an arc just outside the visible rectangle
(~34 px beyond the view edge). The interval also tightens by up to 15 % inside
an era, so the pressure keeps rising.

| Era | Minutes | Roster | interval × batch | rate/s | hp × | dmg × | spd × | xp × | elite |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| **early** | 0–3 | Bat, Rat, Slime, Skull, Shroom | 1.10 × 3 | 2.73 | 1.00 | 1.00 | 1.00 | 1.0 | every 75 s · hp ×8 · dmg ×1.3 |
| **mid_a** | 3–5 | Zombie, Skeleton, Imp, Crab (+ Slime, Skull, Shroom carried over for 60 s) | 1.00 × 3 | 3.00 | 1.10 | 1.05 | 1.00 | 1.2 | every 60 s · hp ×7 · dmg ×1.35 |
| **mid_b** | 5–8 | Zombie, Skeleton, Ghost, Imp, Crab, Wisp | 0.90 × 3 | 3.33 | 1.20 | 1.10 | 1.00 | 1.4 | every 55 s · hp ×6 · dmg ×1.4 |
| **late_a** | 8–10.5 | Mummy, Toad, Cactus, Mimic, Beetle, Biter_Plant | 0.80 × 4 | 5.00 | 1.30 | 1.15 | 1.02 | 1.8 | every 50 s · hp ×5 · dmg ×1.4 |
| **late_b** | 10.5–13 | Mummy, Toad, Cactus, Crystal_Golem, Magma_Slime, Mimic, Biter_Plant, Beetle | 0.75 × 4 | 5.33 | 1.40 | 1.20 | 1.03 | 2.2 | every 45 s · hp ×4.5 · dmg ×1.45 |
| **endgame** | 13+ | Crystal_Golem, Magma_Slime, Mummy, Mimic, Biter_Plant, Beetle | 0.60 × 5 | 8.33 | 1.50 | 1.25 | 1.05 | 2.5 | every 35 s · hp ×4 · dmg ×1.5 |

- **Weak ids phase out**: Bat and Rat stop at minute 3, Slime/Skull/Shroom at
  minute 5, and no weak id spawns from minute 8 on.
- **Returning ids scale up**: the tier multipliers stack on the global
  difficulty curve, so an id that returns in a later era comes back with more
  HP, damage and speed. Carry-over ids use the *new* era's multipliers.
- **XP per kill scales with the era** (×1 → ×2.5): with fewer enemies than
  the old timeline the raw XP income would collapse and the level-up curve
  would stall, so every later era pays out more per kill.
- **Elites**: from minute 2 onward, one elite spawns on the era's cadence — a
  random id from the era's roster with the era's elite multipliers, speed
  ×0.9, +50 XP, bigger scale and a **guaranteed chest** drop. Announcement:
  "An ELITE \<NAME\> appears!"
- **Hard cap:** `MAX_ENEMIES = 300` alive at once.
- **Endgame pressure:** while the final boss is alive, a batch of 5 strong
  enemies arrives every 15 s.
- **Measured density** (full run, normal progression): ~40–90 alive in the
  early game, ~50–110 in the mid game, ~90–180 in the late game and the
  endgame, peaking at ~176. That peak costs ≈ 4 ms per physics tick (24 % of
  a 60 Hz frame); the hard cap of 300 costs 4–6.6 ms and only matters for a
  player who is already losing.

---

## 6. Special events

One-shot timed events (`DB.EVENTS`, dispatched by `enemy_spawner.gd`). Event
mobs follow the era they happen in and get that era's tier multipliers:

| Time | Type | What happens |
|---:|---|---|
| 2:00 | Ring — 18 **Bats** | Surround the player at 300 px, fade-in spawn |
| 4:00 | Rush — 22 **Zombies** | A line charges in from one random side |
| 5:30 | **Healing Fountain** | One-use fountain appears ~220 px away; heals 60% max HP on touch; dries up after 45s |
| 6:00 | Ring — 16 **Skeletons** | |
| 7:00 | Rush — 20 **Ghosts** | |
| 7:25 | **Treasure Goblin** | Gold Mimic flees at ~1.9× speed, harmless; kill it (~35% of scaled HP) for 6 coins + 2 coin bags; escapes after 25s |
| 9:00 | Swarm — 14 **Mummies** | Field spawns around the player |
| 10:00 | Ring — 14 **Mimics** | |
| 11:30 | Rush — 12 **Crystal Golems** | |
| 12:00 | **Boss — The Reaper** | First hunter (skipped if another boss is alive) |
| 12:30 | **Elite Wave** | 4 elites from the current era's roster close in from all sides |
| 13:30 | **Treasure Goblin** | Second chance at the payday |
| 14:00 | **Boss — The Reaper** | Second hunter |
| 14:30 | Swarm — 12 **Magma Slimes** | |

### Periodic random events (`DB.MAP_FLYBY_EVENTS`, `enemy_spawner.gd`)

Every **55–80 s** (paused while a boss is active or near `MAX_ENEMIES`), the spawner rolls a random event:

| Event | Weight | What happens |
|---|---:|---|
| **Flyby Flock** | 50% | A tightly bunched cloud charges straight across the arena at `1.45×` speed and despawns cleanly on the far side: **Bats** (48, Dungeon), **Crows** (36, Grass), **Frost Wolves** (26, Snow), **Jackal Raiders** (26, Sand), **Glow Bats** (48, Crystal Caves) |
| **Pincer Ambush** | 30% | Two dense, 2-row walls of 18 era enemies (36 total) close in from opposite edges (left+right or top+bottom) |
| **Blood Moon** | 20% | 18 s crimson tint (*"THE BLOOD MOON RISES!"*): enemies move `+18%` faster, spawn `~67%` faster (`0.60×` interval), and drop double XP |

---

## 7. Bosses

Stats are absolute — bosses do **not** use the difficulty multipliers. They
chase, then telegraph (white flash, 0.5s) → **lunge** at 3.8× speed (contact
damage ×1.6 during lunge) → 1.2s cooldown. On **enrage** (alive too long):
speed ×1.6, damage ×1.3, banner + roar. Killing a boss drops gems + a chest +
a coin bag.

| Boss | Map / At | HP | Speed | Damage | XP | Enrage | Signature attack |
|---|---|---:|---:|---:|---:|---:|---|
| SLIME KING | Grass 5:00 | 900 | 26 | 14 | 60 | 120s | **Slime Slam** — long-range parabolic leap onto player's spot + acid pool + 3–4 Slimes |
| ANCIENT TREANT | Grass 8:00 | 1,700 | 22.5 | 18 | 80 | 115s | **Grasping Roots** — telegraphed root zones that slow `0.5×` |
| **SYLVAN HYDRA** | Grass 15:00 | 8,500 | 32 | 32 | 200 | 95s | **Venom Volley** — 3 staggered venom fans leaving toxic pools |
| THE REAPER | Dungeon 5:00 (+ 12:00 / 14:00 hunts) | 3,200 | 54 | 30 | 120 | 75s | **Blink Slash** — fades, teleports ahead of you, then lunges |
| VAMPIRE LORD | Dungeon 11:00 | 4,800 | 33.5 | 26 | 130 | 100s | **Blood Nova** — alternates between mist vanish → 2-ring staggered crimson nova (`18` orbs/ring, `24` enraged) and a silent Bat flyby swarm (`30` Bats, `36` enraged) |
| **DEMON LORD** | Dungeon 15:00 | 9,000 | 29 | 34 | 200 | 95s | **Hellfire Cross** — 3 rotating 8–10 fireball pulses |
| THE WENDIGO | Snow 5:00 | 950 | 35 | 15 | 65 | 115s | **Triple Pounce** — `3` fast (`390 px/s`) telegraphed dashes (`6` dashes at `520 px/s` with tighter windup when enraged) that overshoot the player (`1.6×` contact dmg) |
| FROST WYRM | Snow 11:00 | 2,900 | 30.5 | 23 | 110 | 105s | **Ice Breath** — alternates between a wide sweeping twin-stream frost breath (fast bolts + chilling bolts leaving `2.0s` frost pools + enraged 5-bolt fan) and a glacial lunge dropping frost telegraphs into a frost ring + `6`/`8` radial shards |
| **ICE QUEEN** | Snow 15:00 | 8,800 | 32 | 33 | 200 | 95s | **Glacial Barrage** — cycles 3 cryo patterns: Blizzard Ring + rotating `6`/`8`-arm Cryo-Spiral; 3 rapid aimed `5`/`7`-shard Ice Lance fans (ricochet when enraged) + `190px` Glacial Shockwave; Hailstorm X-Cross telegraphs + `4`/`6` homing ice crystals |
| GIANT SCORPION | Sand 5:00 | 950 | 30.5 | 15 | 65 | 115s | **Venom Lob** — predictive venom orbs that form poison pools |
| SAND GOLEM | Sand 11:00 | 2,800 | 19 | 22 | 100 | 110s | **Seismic Slam** — alternates between 3–4 ground-pound tremors (`3–4` staggered telegraphs/slam + shockwave ring) and 2 sweeping Sandstorms |
| **PHARAOH LICH** | Sand 15:00 | 9,000 | 30.5 | 34 | 200 | 95s | **Tomb Curse** — summons `6–8` Mummies + 2 staggered waves of homing golden orbs (`7` normal: 4+3; `10` enraged: 5+5) |
| CRYSTAL WYRM | CrystalCaves 5:00 | 1,800 | 33.5 | 19 | 85 | 110s | **Prism Ricochet** — crystal shards that bounce off screen edges |
| CRYSTAL TITAN | CrystalCaves 11:00 | 3,600 | 24 | 26 | 120 | 100s | **Shatter Spires** — alternates between a screen-spanning cascading crystal line (`8–9` spires, `368–414 px`) + flanking shard volley, and a 4-way X-shaped crystal cascade (+ ring when enraged) |
| **CRYSTAL CRAB** | CrystalCaves 15:00 | 9,200 | 33.5 | 35 | 200 | 95s | **Shell Spin** — crystal vortex charge + opening burst → `1.8×` spinning chase firing dense `3–4`-arm alternating cyan/magenta spiral shards (+ final 8-shard burst when enraged) |

Each map's **bolded 15:00 boss** (**Sylvan Hydra**, **Demon Lord**, **Ice Queen**,
**Pharaoh Lich**, **Crystal Crab**) has `final: true` — killing it triggers the
Victory screen (with an option to **Continue (Endless)**). In Endless Mode,
looping bosses spawn every `~3:00` (map bosses on Loop 1, all 15 bosses on Loop
2+), scaling per loop (`HP ×1.6^loop`, `DMG ×1.2^loop`, `SPD` up to `×1.3`,
shorter enrage / pre-enraged at Loop 2+) and dropping Triple Endless Chests +
extra coin bags instead of ending the run. If a boss is still alive when the
next one is scheduled, the schedule waits. Bosses spawn off-screen outside the
active camera bounds with a roar, banner and boss music crossfade.

### 7b. Gauntlet Hunt — Monoliths & Stage Scaling (`DB.GAUNTLET_SECTIONS`, `monolith.gd`)

- **Monolith cadence:** 1 active Monolith at a time (`DB.MONOLITH_COUNT = 3` per map), spawning `1150–1500 px` away with an off-screen indicator (hidden while a boss is active). Each biome uses its own `48×48` sprite (`Monolith_Grass`, `Monolith_Dungeon`, `Monolith_Snow`, `Monolith_Sand`, `Monolith_CrystalCaves`).
- **Activation:** Touching a Monolith (`42 px` radius) spawns a **14-mob native horde** alongside the map's next scheduled boss (`260 px` away) and surrounds the Monolith with a `132 px` biome-themed energy ring until the boss dies and shatters it.
- **Per-stage scaling (`gauntlet_stage = 0..4`):**
  - Boss HP: `× (1.0 + 0.55 × stage)` (`1.0×` → `3.2×`)
  - Boss DMG: `× (1.0 + 0.18 × stage)` (`1.0×` → `1.72×`)
  - Enemy wave era floor: `effective_minute = max(run_time / 60.0, stage × 3.0)`

---

## 8. Weapons & evolutions

12 weapons, max **level 8**, max **6 slots**. All fire automatically.

**Per-level scaling (every weapon):** damage **+18%/lvl**, cooldown **−5%/lvl**,
area **+6%/lvl** (except **Aura**, which skips automatic per-level area scaling
and only grows on its 3 explicit area milestones). At level 8: ×2.26 damage,
×0.65 cooldown, ×1.42 area (Aura: ×1.405 area).
On top of that, each weapon has fixed level milestones (count/pierce are
**added**, duration **added**, everything else **multiplies**). A milestone can
also unlock a **behaviour flag** (a new mechanic rather than a number) — those
are bolded below and are spelled out on the level-up card.

**Evolutions:** at weapon level 8 **+ owning the linked passive** (any rank),
the next level-up can offer the evolution (high weight). Evolving applies the
`evo` multipliers/flags and replaces further upgrades for that weapon.

| # | Weapon | Behavior | Dmg | CD | Base extras | Level milestones |
|---:|---|---|---:|---:|---|---|
| 1 | **Knife** | Rapid line where you face | 9 | 1.05 | 3 blades, speed 480, pierce 2, life 1.25s, kb 35 | L3 +1 count · L5 **+1 pierce, speed ×1.15** · L7 +2 count |
| 2 | **Axe** | Lobbed arc | 24 | 1.75 | speed 360, pierce 3, life 2.4s, kb 130 | L3 +1 count · L5 **flies back to you after the apex** · L6 **explodes on impact (60px)** · L8 dmg ×1.2, +2 pierce |
| 3 | **Lightning** | Random strikes on-screen | 34 | 2.15 | area 1.0, kb 100 | L4 **each bolt strikes twice** · L5 **chains to a 2nd nearby foe** · L6 +1 count · L8 +1 count |
| 4 | **Whip** | Melee slash beside you | 13 | 1.25 | area 1.0, kb 160 | L2 area ×1.2 · L4 **lashes in front, then cracks behind you** (flipped) · L5 area ×1.3 · L6 **2% lifesteal (capped 2.5 HP/swing)** · L7 area ×1.3 |
| 5 | **Holy Water** | Burning ring around you | 8 / tick | 3.60 | area 1.0, pool 3.5s, tick 0.45s, kb 0 | L3 +1 count · L5 **+1 count, +1.2s duration** · L6 **slows foes inside to 82%** · L7 +1 count |
| 6 | **Boomerang** | Out and back, re-hits | 13 | 1.65 | speed 390, pierce 99, life 3.3s, re-hit 0.50s | L3 +1 count · L5 +1 count · L6 **area ×1.3 + re-hit interval ×0.75** · L8 +1 count |
| 7 | **Aether Orb** | Permanent orbiting orbs | 11 / contact | — | 2 orbs, orbit r 56, spin 2.05, re-hit 0.60s | L2/L4/L6/L8 each +1 orb (→ 6 total) · L5 radius ×1.2 · L7 **orbs emit periodic nova pulses** |
| 8 | **Magic Bolt** | Targets the nearest foe | 16 | 0.90 | 1 bolt, speed 250 (ease-in), pierce 2, life 2.2s | L2 +1 count · L4 +1 count · L5 **splits into shards on the first hit** · L6 +1 pierce · L8 +1 count |
| 9 | **Halo** | Damaging field around you | 6.5 / tick | — | radius 38, tick 0.60s (no auto +6%/lvl area) | L2/L4/L8 area ×1.12 (max 3 size steps) · L3 **unleashes periodic holy bursts** (1.6× dmg every 2.2s) · L5 **slows foes inside to 70%** · L6 tick ×0.85 |
| 10 | **Fireball** | Piercing flame bolt | 32 | 2.15 | speed 325, pierce 2, life 1.85s, kb 110 | L3 +1 count · L4 **explodes on impact (60px)** · L5 +1 pierce · L6 area ×1.3 · L7 **leaves a burning orange-red trail behind it** |
| 11 | **Javelin** | Hovers nearby, then dashes through foes | 18 | 4.00 | 1 dash, speed 230, kb 100 | L2 +1 dash · L3 +1 dash · L4 speed ×1.2 · L5 +1 javelin · L6 **emits a shockwave when changing targets** · L7 +1 dash · L8 dmg ×1.25 |
| 12 | **Runestone** | Aims at foe, then ricochets randomly | 13 | 1.75 | 1 stone (0.72×), speed 340, 3 bounces, life 3.4s, kb 75, +8% dmg/bounce | L2 +1 bounce · L3 +1 count · L4 speed ×1.18, +1 bounce · L5 dmg ×1.25 · L6 **final bounce shockwave (48px)** · L7 +1 count · L8 +2 bounces, dmg ×1.2 |

### Evolutions (level 8 + linked passive rank 3+; prioritized in chests)

| Weapon → Evolution | Requires | Effect | Special |
|---|---|---|---|
| Knife → **Blade Storm** | Might (Rk 3+) | dmg ×1.0, +2 count, +2 pierce, cd ×0.62 | **Rapid 3-row parallel barrage (2 waves) where you face** |
| Axe → **Reaper's Edge** | Luck (Rk 3+) | dmg ×1.25, +6 count, +4 pierce | **Fires spinning axes in all directions** |
| Lightning → **Thunderstorm** | Cooldown (Rk 3+) | dmg ×1.5, +2 count, area ×1.5 | — |
| Whip → **Bloody Tear** | Armor (Rk 3+) | dmg ×1.7, area ×1.3 | **Vivid crimson front-then-back lash, 3% lifesteal (capped 4 HP/swing)** |
| Holy Water → **Blessed Font** | Max HP (Rk 3+) | dmg ×1.5, +3 count (7 pools), tick ×0.55, -1.5s duration | **Wide 205px circular ring of pools, slows enemies to 75%** |
| Boomerang → **Twin Fangs** | Move Speed (Rk 3+) | dmg ×1.4, +3 count, speed ×1.45, life ×1.3 | **Over 2× outbound range** |
| Aether Orb → **Sacred Orb** | Magnet (Rk 3+) | +2 orbs, area ×1.05, spin ×1.4 | — |
| Magic Bolt → **Arcane Torrent** | Growth (Rk 3+) | dmg ×1.05, cd ×0.17, +2 pierce, speed ×1.12 | **Continuous rapid overlapping stream at nearest foe** |
| Halo → **Seraph's Seal** | Regen (Rk 3+) | area ×1.25, dmg ×1.4 | **Slows enemies to 45%** |
| Fireball → **Inferno** | Area (Rk 3+) | dmg ×1.65, area ×1.75 (1.85× sprite), +3 pierce | **85 px explosion AoE + wider orange-red burning trail** |
| Javelin → **Valkyrie Lance** | Echo Ring (Rk 3+) | dmg ×1.15, +1 javelin, +1 dash, speed ×3.8, cd ×0.75 | **Laser-speed swept dashes with fading cyan/white beam trails** |
| Runestone → **Prism Shatter** | Sun Dial (Rk 3+) | dmg ×1.45, +1 count, +4 bounces, speed ×1.25 | **Full-size seeking ricochets + overcharge burst + splits mini shards every 3rd hit** |

---

## 9. Passives

12 passives, max **rank 5** each, max **6 slots**. Base icons live in row 2 of
`Icons_All_16px.png` (new passives use dedicated `Icon_*.png` files).

| Passive | Effect per rank | At rank 5 |
|---|---|---|
| **Might** | +12% damage | +60% |
| **Armor** | −1 damage taken (flat, after i-frames) | −5 |
| **Max HP** | +25 max health | +125 |
| **Regen** | +0.3 HP/s | +1.5 HP/s |
| **Move Speed** | +8% movement speed | +40% |
| **Magnet** | +25% pickup radius (base 60) | ×2.25 range |
| **Cooldown** | −6% weapon cooldowns (multiplicative with weapon levels) | −30% |
| **Area** | +10% attack area | +50% |
| **Luck** | +3% crit chance, better drops & rerolls | +15% crit |
| **Growth** | +8% XP gained | +40% |
| **Sun Dial** | +15% effect & pool duration | +75% |
| **Echo Ring** | +1 projectile/attack count at ranks 2 & 5 | +2 count |

**Crit:** base 5% + 3% per Luck rank; crits roll from Luck-scaled chances and
show bigger damage numbers.

---

## 9b. Global Elemental Cores & Synergies (`DB.ELEMENTS`, `StatusSystem`)

Up to **2 Global Elemental Cores** (`DB.ELEMENT_CORE_MAX = 2`) can be equipped
in dedicated slots separate from the 6 evolution passives. They apply across all
equipped weapons (**30% per-hit proc chance**, **0.75s** per-enemy reaction ICD).

| Core | On-Hit / Status Effect | Spatial / On-Death Payoff |
|---|---|---|
| **Fire Core** | Ignites foes (Burn DoT + flame overlay) | Killed burning foes erupt in a **68 px hollow fire ring** that spreads Burn |
| **Frost Core** | Chills (-30% speed) & flash-freezes non-elites (0.75s, 3s CD) | Killed frosted foes shatter into **4 piercing ice shards** |
| **Lightning Core** | Shocks foes (2.5s) | Chains a jagged electric bolt to **+1 nearby foe** (55% dmg) |
| **Poison Core** | Poisons foes (up to 3× stacks, green tint + steady DoT) | Killed poisoned foes burst into a **3s Plague Cloud** (max 6 active) |
| **Void Core** | Marks foes (+15% dmg taken) | Spawns a snappy black-hole **Gravity Well** (64 px pull, 2.4s CD) |

### Elemental Synergies (`DB.ELEMENT_REACTIONS`)

| Combo | Reaction | Effect |
|---|---|---|
| Frost + Lightning | **SHATTER** | 75 px AoE burst (`1.8×` trigger dmg) + heavy knockback |
| Fire + Poison | **COMBUST** | 85 px fiery blast (`1.6×` + `0.5×`/Poison stack) spreading Burn |
| Fire + Frost | **MELT** | `2.2×` single-target burst damage |
| Void + Lightning | **SINGULARITY** | 90 px inward pull + zap (`1.1×` dmg) |
| Void + Poison | **BLIGHT** | Spreads active Poison stacks to up to 5 foes within 80 px |
| Fire + Lightning | **OVERLOAD** | 65 px shock blast (`1.5×` dmg) + strong radial knockback |

---

## 10. Level-up system

- XP fills a bar; each level queues a choice screen (tree pauses, multiple
  level-ups queue up).
- **3 offers** drawn by weighted sampling, no duplicates:
  - Upgrade an owned weapon — weight **3.0** (0.6 if it's level 8 but its evolution isn't available)
  - New weapon (if < 6 slots) — **1.6**
  - Upgrade an owned passive — **2.2**
  - New passive (if < 6 slots) — **1.4**
  - **Evolution** (weapon at L8 + linked passive owned, not yet evolved) — **4.0**
- **Reroll** (button or `R`): 1 base reroll + 1 per 2 Luck ranks, refreshed each run.
- **Skip:** bank the level for nothing.
- If every slot is maxed, you get bonus picks instead: **Feast** (heal 40% max HP),
  **Treasure** (+25 gold), **Vitality** (+10 max HP, permanent for the run).
- **Chests** (elites/bosses) instantly apply the first choice of a fresh roll.
- **Upgrade cards name the mechanic.** A weapon upgrade card lists the
  automatic per-level growth (damage / cooldown / area) plus the milestone at
  the level being reached — e.g. picking a Whip at Lv3 reads *"Damage +18%,
  cooldown -5%, area +6%, Strikes both sides at once"*. Behaviour milestones are
  spelled out in words, never as a raw flag name.

---

## 11. Meta-progression shop

Open with **UPGRADES** on the title screen. Spends `total_gold` (persisted in
`user://savegame.cfg`). Cost of the next rank = `base_cost + cost_step ×
current rank`. All upgrades max **rank 5**; effects apply every run, forever.

| Upgrade | Effect / rank | Costs (rank 1→5) | Total to max |
|---|---|---|---:|
| **Vigor** | +10 max HP | 40 / 85 / 130 / 175 / 220 | 650 |
| **Power** | +4% damage | 60 / 120 / 180 / 240 / 300 | 900 |
| **Plating** | +1 armor | 80 / 150 / 220 / 290 / 360 | 1,100 |
| **Swiftness** | +3% move speed | 50 / 100 / 150 / 200 / 250 | 750 |
| **Greed** | +15 starting gold | 30 / 65 / 100 / 135 / 170 | 500 |
| **Mastery** | Starting weapon +1 level | 100 / 190 / 280 / 370 / 460 | 1,400 |

Maxing everything costs **5,300 gold**. Typical run income: ~150–400 gold
(see §12), so a full max-out is roughly 15–30 runs.

---

## 12. Pickups & drops

All sprites 16×16, 4-frame strips in `assets/sprites/Pickups/`.

### XP gems
| Gem | XP | Looks |
|---|---:|---|
| Blue | 1 | small |
| Green | 3 | small |
| Red | 10 | small |
| Purple | 50 | big (×1.5 scale) |

Enemies drop their XP split into at most 6 gems (largest tiers first). Gems
merge when > 220 are loose. Pulled by magnet radius; the **Magnet pickup**
yanks every gem on the field.

### Consumables
| Pickup | Effect | Drop chance (per kill) |
|---|---|---|
| Coin | +1–3 gold | 8% + 2% per Luck rank |
| Coin Bag | +25 gold | from bosses/goblin |
| Heart | +30 HP | 0.4% + 0.12% per Luck rank |
| Meat | +60 HP | 0.2% + 0.06% per Luck rank |
| Magnet | Pull all gems | 0.1% each (shared pool, see below) |
| Bomb | 250 damage in 420 px + knockback | ″ |
| Clock | Freeze all enemies 5s | ″ |

The three specials share one 0.3% roll (`magnet` / `bomb` / `clock` chosen
evenly). **Breakable props** drop 5% (+1%/Luck) special, 6% heal (70% Heart /
30% Meat), 15% Coin Bag, or a Coin otherwise. **Elites** always drop a **Chest**
(instant upgrade). **Bosses** drop gems + chest + coin bag.

### Secret pickups (rare, Luck-boosted)
| Pickup | Effect | Drop chance |
|---|---|---|
| **Golden Idol** | +150 gold, sparkle burst | 0.2% + 0.05% per Luck rank |
| **Cursed Skull** | 50%: +300 gold · 50%: −20 HP (gamble) | 0.2% + 0.05% per Luck rank |

### Event objects
| Object | Effect |
|---|---|
| **Healing Fountain** | Touch once: heal 60% max HP; despawns after 45s with a toast |
| **Treasure Goblin** | Gold-tinted Mimic, flees, harmless, 25s escape timer; death drops 6 coins + 2 coin bags (56–68 gold) |

---

## 13. XP & leveling curve

XP needed to go from level L to L+1: `4 + 7·(L−1) + 0.9·(L−1)^1.9`
(multiplied by your Growth bonus on gain).

| Level | XP to next | | Level | XP to next |
|---:|---:|---|---:|---:|
| 1 | 4 | | 15 | 237 |
| 2 | 11 | | 20 | 379 |
| 5 | 44 | | 25 | 549 |
| 10 | 125 | | 30 | 747 |

A typical winning run ends around **level 25–35** depending on Growth and kill
rate. Level-ups queue — pick through them one at a time.

---

## 14. Projectiles & FX sheets

All horizontal strips, 4 frames @ 10 fps (FX @ 12 fps), from
`assets/sprites/Weapons/Projectiles/` and `/Effects/`.

| Sheet key | File | Cell | Used by |
|---|---|---|---|
| knife / knife_evo | `Proj_Knife.png` / `Proj_Knife_Evo.png` | 16×16 / 24×16 | Knife / Blade Storm |
| axe / axe_evo | `Proj_Axe.png` / `Proj_Axe_Evo.png` | 16×16 / 20×20 | Axe / Reaper's Edge |
| boomerang / boomerang_evo | `Proj_Boomerang.png` / `Proj_Boomerang_Evo.png` | 16×16 / 24×24 | Boomerang / Twin Fangs |
| flask | `Proj_Holy_Water_Flask.png` | 16×16 | Holy Water (thrown flask) |
| holy_flames / holy_flames_evo | `Proj_Holy_Water_Flames.png` / `Proj_Holy_Water_Flames_Evo.png` | 16×24 (6f) | Holy Water / Blessed Font |
| demon_flames | `Proj_Demon_Flames.png` | 16×24 (6f) | Fireball / Inferno (burning trail) |
| lightning / lightning_evo | `Proj_Lightning.png` / `Proj_Lightning_Evo.png` | 16×32 / 40×64 | Lightning / Thunderstorm |
| whip / whip_evo | `Proj_Whip.png` / `Proj_Whip_Evo.png` | 96×32 (8f) | Whip / Bloody Tear |
| orbit / orbit_evo | `Proj_Orbit_Base.png` / `Proj_Orbit_Orb.png` | 16×16 | Aether Orb / Sacred Orb |
| bolt / bolt_evo | `Proj_Magic_Bolt.png` / `Proj_Magic_Bolt_Evo.png` | 16×16 | Magic Bolt / Arcane Torrent |
| aura / aura_evo | `Proj_Aura_Base.png` / `Proj_Aura.png` | 96×96 | Halo / Seraph's Seal |
| fireball / fireball_evo | `Effects/pvfx/fireball_flight.png` / `Proj_Fireball_Evo.png` | 72×32 (6f) / 44×32 (4f) | Fireball / Inferno |
| runestone / runestone_evo | `Proj_Runestone.png` / `Proj_Runestone_Evo.png` | 16×16 / 24×24 | Runestone / Prism Shatter |
| javelin / javelin_attack / javelin_evo_attack | `Proj_Javelin.png` / `Proj_Javelin_Attack.png` / `Proj_Javelin_Evo_Attack.png` | 32×32 (1f) | Javelin / Valkyrie Lance |
| sandstorm | `Proj_Sandstorm.png` | 24×24 | Sand Golem sandstorm |

Status icons (`assets/sprites/Effects/Status/`, 12×12 × 4f): `slow`, `invert`, `burn`, `fragile`, `poison`, `root`, `bleed`, `weak` (overhead priority `root > invert > fragile > bleed > burn > poison > weak > slow`).

FX: `hit_spark` (16²), `poof` (16²), `explosion` (32²), `level_up` (32²),
`heal` (16²), `sparkle` (16²). Character sheets are 16×16 cells for
heroes/enemies, 32×32 for bosses, one animation per row
(hero: Idle/Walk/Hit/Death · enemy: Move/Hit/Death · boss: Move/Attack/Hit/Death).

Weapon/passive icons: `Icons_All_16px.png` (base 10 weapons + 10 passives), plus
dedicated `Icon_*.png` / `Icon_*_Evo.png` files for evolved weapons, `Runestone`,
`Sun Dial`, and `Echo Ring`.

---

## 15. Controls & dev hotkeys

| Input | Action |
|---|---|
| WASD / arrows / left stick / touch & drag | Move (floating `TouchJoystick` on touchscreens; normalized full-speed vector past `6 px` deadzone, ignores HUD buttons) |
| *nothing* | Weapons fire automatically |
| `ESC` / `P` / HUD `||` | Pause menu |
| `F4` / HUD `CHEAT` | Toggle in-run Cheat / Debug Menu |
| `1`–`9` | Pick level-up option |
| `R` | Reroll level-up choices |

Dev hotkeys (in-run):

| Key | Effect |
|---|---|
| F1 | Grant all weapons + passives (level 2) |
| F2 | Dump 3× current level's XP |
| F3 | Spawn current map's boss (cycles through the map's scheduled bosses) |
| F4 / HUD `CHEAT` | Toggle in-run Cheat / Debug Menu (pause-aware, touch-friendly, tabbed: Quick Actions, Weapons & Passives, Bosses, Enemies, Events) |
| F5 | Bomb |
| F6 | Advance run timer by +1:00 (repeatable; syncs spawn era, scaling, events & boss schedule) |
| F7 | Toggle god mode |
| F8 | +100 gold |

Headless test modes: `-- --smoketest` (full flow, prints SMOKE_OK),
`-- --weapontest` (prints WEAPON_OK), `-- --enemytest` (spawn eras, prints
ENEMY_OK), `-- --uitest` (UI regressions, prints UI_OK), `-- --demofight`,
`-- --demoend`.

---

## 16. Key constants

| Constant | Value | Where |
|---|---:|---|
| Max weapons | 6 | `DB.MAX_WEAPONS` |
| Max passives | 6 | `DB.MAX_PASSIVES` |
| Max elemental cores | 2 | `DB.ELEMENT_CORE_MAX` |
| Flyby swarm speed | 2.25× | `main.gd`, `enemy.gd` |
| Passive max rank | 25 (cooldown floored at 0.25×, crit capped at 100%) | `DB.PASSIVE_MAX`, `game.gd` |
| Weapon max level | 50 (evolves at Lv 8 + passive Rk 3+; Lv 9+ scales +12% dmg, -3% cd [floor 30%], +3% area [cap 1.65×], +1 pierce/count every 5 ranks up to +3) | `DB.WEAPON_MAX`, `weapon_stats()` |
| Max enemies alive | 300 | `DB.MAX_ENEMIES` |
| XP gem soft cap | 220 | `DB.GEM_SOFT_CAP` |
| Base move speed | 108 | `game.gd recalc_stats()` |
| Base pickup radius | 60 | `game.gd recalc_stats()` |
| Player i-frames | 0.18s | `player.gd` |
| Enemy contact cooldown | 0.60s | `enemy.gd` |
| Boss lunge | 3.8× speed, ×1.6 contact dmg | `boss.gd` |
| Elite multiplier | HP ×4–8, dmg ×1.3–1.5, spd ×0.9, +50 XP (per era) | `enemy.gd`, `DB.SPAWN_SECTIONS` |
| Elite timer | every 75s → 35s (per era), from minute 2 | `enemy_spawner.gd` |
| Separation refresh | ~8 Hz (staggered), 3 Hz off-screen | `enemy.gd` |
| Spawn position | outside active camera bounds (`view_half() + 52 px`) | `main.gd`, `enemy_spawner.gd` |
| Spawn rate | 2.73/s → 8.33/s (per era, one wave line) | `DB.SPAWN_SECTIONS` |
| Peak crowd (measured) | ~176 alive ≈ 4 ms/tick (24 % of a 60 Hz frame) | `enemy_spawn_test.gd` |
| Run length | 15:00 (kill final boss → Victory + optional **Endless Mode**) | `MAP_BOSS_SCHEDULES`, `enemy_spawner.gd` |
| View | 1280×720, zoom 2, fullscreen default (`mode=3`), `canvas_items` + `expand` aspect | `project.godot` |

---

*Generated from the codebase on 2026-11-29. For the development history see
---

## Global Elemental Cores & Synergies (`DB.ELEMENTS`, `DB.ELEMENT_REACTIONS`)

2 dedicated global slots (`ELEMENT_CORE_MAX = 2`) applying across all equipped weapons (`30%` proc chance per hit, `0.75s` reaction ICD):

| Core | Short | Effect |
| :--- | :---: | :--- |
| **Fire Core** | `FIR` | Ignites foes (Burn DoT); killed burning foes explode in a `68 px` fire ring that spreads Burn |
| **Frost Core** | `FRS` | Chills (`-30%` speed) & flash-freezes non-elites (`0.75s`); killing frosted foes shatters into 4 piercing ice shards |
| **Lightning Core** | `LTN` | Shocks foes and chains a jagged lightning bolt to +1 nearby enemy (`55%` damage) |
| **Poison Core** | `PSN` | Stacking Poison (up to `3×`); killed poisoned foes burst into a `3s` lingering Plague Cloud |
| **Void Core** | `VOD` | Marks foes (`+15%` damage taken) and spawns a `64 px` Gravity Well pull (`2.4s` CD) |

**2-Core Reactions:** `SHATTER` (`frost+lightning`, `75 px`, `1.8×`), `COMBUST` (`fire+poison`, `85 px`, `1.6×`), `MELT` (`fire+frost`, single-target `2.2×`), `SINGULARITY` (`lightning+void`, `90 px` pull, `1.1×`), `BLIGHT` (`poison+void`, `80 px` spread, `1.0×`), `OVERLOAD` (`fire+lightning`, `65 px` knockback, `1.5×`).

---

## World Shrines (`DB.SHRINES`, `ShrineMenu`, `ForgeMenu`)

Spawn periodically every `105–135s` (max `1` active, skipped during bosses) at `560–760 px` from the player, with a `36 px` touch-activation radius, `75s` untouched despawn, spawn banner, and gold off-screen HUD pointer.

- **Forge Anvil (`FORGE`):** Spawns a fast swarm ring on touch and opens the 3-card **Forge Overlay** (`forge_menu.gd`) to equip a Global Elemental Core (replaces oldest when `2/2` full).
- **Greed Obelisk (`OBELISK`):** Opens a 3-card **Shrine Pact Overlay** (`shrine_menu.gd`) offering Gold, Weapon (`+2 Lv`), or Passive (`+2 Ranks`), each paired with a randomized hidden curse shown as a vague **Omen** (`-25%` Move Speed `20s`, `-35%` Might `20s`, `+30%` Enemy Speed `20s`, 3-Elite pack, 18-enemy Horde, or ~8% Boss spawn).
- **Blood Altar (`ALTAR`):** Opens a 3-card **Blood Pact Overlay** (`shrine_menu.gd`) with **Permanent In-Run Blood Scars** (severity-matched, exact costs, hard safety floors/caps: `-8%` Move Speed [floor `85%`], `-20%` Magnet [floor `50%`], `-18%` Max HP [floor `40 HP`], `Enemies +12% Speed` [cap `1.36×`], `+15%` Damage Taken [cap `1.60×`], or weapon sacrifice when ≥ 2 weapons) for `+3–4 Lv` Weapons, `+3 Ranks` Items, `+25%` Might, or `+28% Might & +12% Crit`.

---

*For session-by-session history see [CHANGELOG.md](CHANGELOG.md); for agent rules see [AGENTS.md](AGENTS.md).*
