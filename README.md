# Bit Survivors

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7.2 (GL Compatibility)** using the Survivors Starter Kit sprite pack (by Sneznyj 3D). Move, dodge, and let your weapons fire automatically — survive 15 minutes across five distinct arenas and defeat the map's final boss to win.

| Document control | |
|---|---|
| Game | Bit Survivors |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Icon | `assets/sprites/Weapons/Icons/Icon_Might.png` |
| Audio | Per-map OGG soundtrack (10 8 Bit Music Loops) + procedural SFX |
| Status | Feature complete — polish & balance ongoing |
| Last updated | 2026-12-17 — Gauntlet Hunt mode (sectioned 5-map Monolith campaign), custom biome Monoliths, light-lance spawn/teleport + burnt rune circle, dark-gothic UI kit, live panning in-engine menu backdrop |

## What it is

Bit Survivors is a survivors-like where you pick one of four heroes, choose one of five themed maps, and battle escalating enemy waves, timed & random events, and unique bosses. Weapons fire automatically; your job is movement, positioning, and building synergies as you level up. Gold earned during runs is banked permanently and spent on meta-progression in the title-screen shop.

## Quick start

1. Open `project.godot` in **Godot 4.7+**.
2. Press **F5** (Play). No plugins or extra setup required.
3. Click **PLAY** on the title screen, pick your **Hero**, **Mode** (`Classic Survival` or `Gauntlet Hunt`), and **Map**, then start your run.
4. Move with **WASD / arrows / left stick / touch & drag**. Weapons fire automatically.
5. Collect XP gems to level up and pick 1 of 3 upgrades. **ESC / P** (or the top-right `||` button) pauses; open **Settings → `?`** anytime to view the **Evolution Guide**.

### Headless test modes (CLI)

From the project root, run Godot headless with one of these flags:

| Flag | What it does | Expected output |
|---|---|---|
| `-- --smoketest` | Full end-to-end run flow (waves, level-ups, enemies, pickups, bosses, win + death paths, shop round-trip) | `SMOKE_OK`, exit 0 |
| `-- --weapontest` | Every weapon's level-specific mechanic verified (stats, card text, live gameplay) | `WEAPON_OK` (174 checks), exit 0 |
| `-- --enemytest` | Spawn-era rosters, weak-id phase-out, tier scaling, rate targets, enemy cap, frame budget | `ENEMY_OK` (283 checks), exit 0 |
| `-- --uitest` | UI regressions: title ↔ map-select round trip, map card sizing, hover-tooltip content, Codex & Shrines | `UI_OK` (74 checks), exit 0 |
| `-- --demofight` | Visual stress test: grant all weapons, flood enemies, runs ~12 s | quits cleanly |
| `-- --uishot` | Captures every screen (title, shop, HUD, pause, level-up, win, lose, map select normal/hover/pressed) as PNGs to `%TEMP%\ui_shots` | exit 0 |

Example:
```
Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --smoketest
```

## Project layout

```
Bit Survivor/
├── project.godot          # Godot project config (1280×720, canvas stretch, GL Compat)
├── export_presets.cfg     # Windows Desktop + Linux export presets (outputs to build/)
├── README.md              # this file
├── AGENTS.md              # agent instructions (git restrictions, etc.)
├── GAMEDATA.md            # full data handbook (enemies, waves, bosses, weapons, passives, …)
├── PROGRESS.md            # dev history, feature checklist, changelog
├── .gitignore
├── scenes/                # main.tscn, title.tscn, map_select.tscn
├── scripts/
│   ├── autoload/          # game.gd (G — run state, meta, save), sfx.gd (SFX + map music)
│   ├── core/              # combat.gd, damage_number.gd, fx.gd, spatial_grid.gd, sprite_lib.gd
│   ├── data/              # db.gd — every balance number, sprite layout, spawn timeline
│   ├── entities/          # player, enemy, boss, boss_hazard, projectile, pickup, ground_pool, breakable_prop, world_shrine, monolith, spawn_beam
│   ├── systems/           # enemy_spawner.gd (waves, timed & random events, elites, boss schedule), status_system.gd
│   ├── tools/             # enemy_spawn_test.gd, weapon_mechanic_test.gd, ui_test.gd
│   ├── ui/                # hud, levelup_menu, forge_menu, shrine_menu, pause_menu, settings_menu, cheat_menu, touch_joystick, shop, bestiary, title, map_select, live_title_backdrop, end_screen, loc, ui_kit, ui_tooltip
│   ├── weapons/           # weapon.gd (all 11 behaviors)
│   └── world/             # camera, ground (infinite scrolling biomes + trails & props)
├── tools/
│   ├── gen_audio.py       # generates all WAV SFX/music procedurally (no external audio needed)
│   ├── import_music.py    # encodes the 10 8 Bit Music Loops pack into per-map OGGs
│   └── gen_crystal_assets.py  # bakes Crystal Caves rock/crystal assets + emission layers
├── assets/
│   ├── fonts/BoldPixels.otf
│   └── sprites/           # Heroes, Enemies, Bosses, Pickups, Weapons, Effects, Props, Tiles, Maps, …
└── audio/
    ├── sfx/               # ~25 procedural WAVs (shoot, hit, die, coin, boss_roar, …)
    └── music/             # one OGG loop per map + boss.wav (boss loop)
```

## Game at a glance

- **Two Game Modes:**
  - **Classic Survival:** Pick any of the 5 maps, survive **15 minutes**, and defeat the map's **15:00 final boss** to win — then optionally click **Continue (Endless)** for escalating Endless loops (`1.5×` gold, looping bosses, Triple Endless Chests).
  - **Gauntlet Hunt:** Sectioned 5-map campaign (**Section I:** Grasslands ↔ Sunken Dungeon → **Section II:** Frozen Wastes ↔ Scorched Sands → **Finale:** Crystal Caves). Hunt **3 sequential biome-specific Monoliths** per map (each awakening a boss + 14-mob horde with a biome aura ring) to ascend via light-lance into the next biome while keeping your full build.
- **Runtime:** weapons fire automatically; you focus on movement, dodging boss telegraphs, triggering Risk/Reward World Shrines (`Blood Altar`, `Greed Obelisk`, `Forge Anvil`), and picking upgrades.
- **5 Selectable Maps:** Grasslands, Sunken Dungeon, Frozen Wastes, Scorched Sands, and Crystal Caves — each with its own tileset, trails, props, breakables, custom Monolith sprite, enemy roster, flyby flock, soundtrack, and 3-boss schedule.
- **Progression:** collect XP gems → level up → pick 1 of 3 upgrades (weapons / passives / bonuses). Max **6 weapons + 6 passives + 2 Global Elemental Cores** (with 6 two-core Synergies). Boss/elite chests prioritize ready evolutions and display rewards with their icon at the top of the HUD.
- **Gold** earned during a run is banked permanently (`total_gold`) and spent in the title-screen **UPGRADES** shop.
- **Hard caps:** 300 enemies alive at once; 220 loose XP gems (older ones merge).

## Heroes

| Hero | Base HP | Bonus | Starter weapon |
|---|---|---|---|
| Knight | 110 | +1 Armor | Whip |
| Wizard | 90 | +10% Area | Magic Bolt |
| Ranger | 100 | +10% Move Speed | Knife |
| Cleric | 105 | +0.3 HP/s Regen | Holy Water |

Shared base stats before bonuses: 130 move speed, 0 armor, 0 regen, 60 pickup (magnet) radius, 5% crit chance, 0.18s i-frames after each hit.

## Maps, events & bosses

The run moves through **spawn eras** (early → mid_a → mid_b → late_a → late_b → endgame), each with its own enemy roster, spawn cadence, tier multipliers, and elite cadence.

- **Timed events:** rings, rushes, swarms, healing fountains, treasure goblins, elite waves, and Dungeon Reaper hunts.
- **Random events:** per-map signature **flyby flocks** (Crows, Bats, Frost Wolves, Jackal Raiders, Glow Bats), **Pincer Ambushes**, and **Blood Moon** frenzies (double XP, faster enemies & spawns).
- **Secret pickups:** Golden Idol (+150 gold), Arcane Relic (+75% level XP surge + gem magnet), and Healing Fountain (60% HP).
- **15 Bosses** (each with a unique signature attack and enrage phase):

| Map | Mid-boss 1 | Mid-boss 2 | Final Boss (15:00) |
|---|---|---|---|
| **Grasslands** | Slime King (5:00) | Ancient Treant (8:00) | **Sylvan Hydra** |
| **Sunken Dungeon** | The Reaper (5:00) | Vampire Lord (11:00) | **Demon Lord** |
| **Frozen Wastes** | The Wendigo (5:00) | Frost Wyrm (11:00) | **Ice Queen** |
| **Scorched Sands** | Giant Scorpion (5:00) | Stone Golem (11:00) | **Pharaoh Lich** |
| **Crystal Caves** | Crystal Wyrm (5:00) | Crystal Titan (11:00) | **Crystal Crab** |

## Weapons & evolutions

11 weapons, max 6 slots (evolves at Lv 8 + Linked Passive Rank 3+; scales up to Lv 50 in Endless). Passives scale up to Rank 25. All weapons fire automatically. Per-level scaling (Lv 2–8): damage +18%/lvl, cooldown −5%/lvl, area +6%/lvl (Aura scales area only on its 3 explicit milestones); Lv 9+: damage +12%, cooldown −3% (30% floor), area +3% (1.65× cap).

| # | Weapon | Behavior | Evolution | Linked Passive |
|---:|---|---|---|---|
| 1 | **Knife** | Rapid straight line where you face (3 blades at Lv1) | **Blade Storm** | Might |
| 2 | **Axe** | Lobbed piercing arc (returns at Lv5, AoE at Lv6) | **Reaper's Edge** | Luck |
| 3 | **Lightning** | Random on-screen strikes (double strike + chain) | **Thunderstorm** | Cooldown |
| 4 | **Whip** | Front-then-back horizontal lash (capped lifesteal) | **Bloody Tear** | Armor |
| 5 | **Holy Water** | Circular ring of burning pools that slow foes | **Blessed Font** | Max HP |
| 6 | **Boomerang** | Out-and-back re-hitting blades | **Twin Fangs** | Move Speed |
| 7 | **Sacred Orb** | Permanent orbiting shields + periodic nova pulses | **Guardian Angels** | Magnet |
| 8 | **Magic Bolt** | Ease-in arcane bolts targeting the nearest foe | **Arcane Torrent** | Growth |
| 9 | **Aura** | Damaging field around you + Holy Burst & slow | **Sanctuary** | Regen |
| 10 | **Fireball** | Piercing flame bolt (explodes + burning trail) | **Inferno** | Area |
| 11 | **Javelin** | Hovers nearby, then dashes through foes | **Valkyrie Lance** | Move Speed |

**Evolutions:** require **Weapon Lv 8 + Linked Passive Rank 3+**. Once ready, evolutions appear in the level-up pool and are **prioritized automatically when opening boss/elite chests**. Open **Settings → `?`** in-game to view the full **Evolution Guide** with icons.

## Passives

10 passives, max rank 5 each, max 6 slots: Might, Armor, Max HP, Regen, Move Speed, Magnet, Cooldown, Area, Luck, Growth.

## Meta-progression shop

Open with **UPGRADES** on the title screen. Spends `total_gold` (persisted in `user://savegame.cfg`). Cost of next rank = `base_cost + cost_step × current rank`. All upgrades max rank 5:

| Upgrade | Effect / rank | Total to max |
|---|---|---|
| Vigor | +10 max HP | 650 |
| Power | +4% damage | 900 |
| Plating | +1 armor | 1,100 |
| Swiftness | +3% move speed | 750 |
| Greed | +15 starting gold | 500 |
| Mastery | Starting weapon +1 level | 1,400 |

Maxing everything costs **5,300 gold**.

## Controls & dev hotkeys

| Input | Action |
|---|---|
| WASD / arrows / left stick / touch & drag | Move (floating virtual joystick on touchscreens) |
| *(none)* | Weapons fire automatically |
| `ESC` / `P` / HUD `||` | Pause menu |
| `F4` / HUD `CHEAT` | Toggle Cheat / Debug Menu |
| `1`–`9` | Pick level-up option |
| `R` | Reroll level-up choices |

Dev hotkeys (in-run): **F1** grant all (Lv 2) · **F2** +3× level XP · **F3** spawn next map boss · **F4** (or top-right HUD **CHEAT** button) toggle **Cheat / Debug Menu** (Quick Actions, Weapons & Passives, Bosses, Enemies, Events) · **F5** bomb · **F6** advance timer `+1:00` · **F7** toggle god mode · **F8** +100 gold.

## Audio

Every SFX and the boss loop are **procedurally generated** WAVs: `tools/gen_audio.py` synthesizes them (16-bit mono). Run: `py -3.13 tools/gen_audio.py`.

The run soundtrack is the external **10 8 Bit Music Loops** pack, one looping OGG per map. `tools/import_music.py` encodes the source WAVs into `audio/music/` (needs ffmpeg, or `pip install imageio-ffmpeg`):

| Map | Music file | Pack track |
|---|---|---|
| Grasslands | `grasslands.ogg` | Track 4 |
| Sunken Dungeon | `dungeon.ogg` | Track 1 |
| Frozen Wastes | `frozen_wastes.ogg` | Track 2 |
| Scorched Sands | `scorched_sands.ogg` | Track 5 |
| Crystal Caves | `crystal_caves.ogg` | Track 3 |

The title and map-select screens are silent; a map's track starts with the run. Boss fights crossfade to `boss.wav` and back to the map's track afterwards.

## Export

Export presets for **Windows Desktop** (x86_64, embedded PCK) and **Linux** (x86_64) are configured in `export_presets.cfg`; both output to `build/`. A web preset is intentionally deferred (see `PROGRESS.md` backlog).

## Related docs

- **GAMEDATA.md** — complete data handbook: enemies, spawn eras, all 15 bosses, all 11 weapons + evolutions, passives, meta shop, pickups/drops, XP curve, projectile/FX sheets, controls, key constants.
- **PROGRESS.md** — development history, feature checklist, changelog, remaining backlog.
- **AGENTS.md** — agent instructions (mandatory git restrictions; read files directly, no git commands).

## License & Credits

Full third-party asset credits and copies of all licenses are in [`credits/credits.md`](credits/credits.md) (covering **Survivors Starter Kit v1.0** by Sneznyj 3D, **BoldPixels** by YukiPixels, **Crystal Caves** by pastellie, **Dark Ages UI v1.0** by Hypnobius, and **PVFX Foundry 1.2** by Pixel VFX Studio).
