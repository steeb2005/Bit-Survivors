# Grimbyte — TODO & Roadmap

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7** using the
**Survivors Starter Kit** sprite pack (by Sneznyj 3D).

| Document control | |
|---|---|
| Project | Grimbyte (folder: `Bit Survivor`) |
| Engine | Godot 4.7.2 (GL Compatibility) |
| Assets | Survivors Starter Kit v1.0 (sprites) · 10 8 Bit Music Loops (soundtrack) |
| Icon | `assets/sprites/Weapons/Icons/Icon_Might.png` |
| Status | FEATURE COMPLETE — Major Identity Expansion planned |
| Changelog | See [CHANGELOG.md](CHANGELOG.md) |
| Last updated | 2026-12-14 — Split `PROGRESS.md` into `CHANGELOG.md` + `TODO.md`; added 4-system expansion plan |

---

## How to run

1. Open `Bit Survivor/project.godot` in Godot 4.7+.
2. Press **F5** (play). No plugins or extra setup required.
3. CLI tests (headless):
   - Smoke test: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --smoketest` (`SMOKE_OK`)
   - Weapon test: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --weapontest` (`WEAPON_OK`)
   - Enemy test: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --enemytest` (`ENEMY_OK`)
   - UI test: `Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --uitest` (`UI_OK`)
4. Export for distribution: Project → Export… presets **Windows Desktop** and
   **Linux** are configured in `export_presets.cfg` (outputs to `build/`).
5. Optional — re-encode the map soundtrack from the source pack:
   `py -3.13 tools/import_music.py` (needs ffmpeg, or `pip install imageio-ffmpeg`;
   writes `audio/music/*.ogg`). The encoded OGGs are committed, so a normal
   checkout needs no extra step.

---

## Feature Checklist (Completed & In-Progress)

Legend: `[x]` done · `[~]` partially done / needs polish · `[ ]` TODO

### 1. Core systems
- [x] Godot 4.7 project, autoloads (`G` game state, `Sfx` audio), input map (WASD/arrows/gamepad)
- [x] Pixel-perfect rendering (nearest filtering, integer camera zoom, canvas stretch)
- [x] Player: movement, walk/idle/hit/death animations, i-frames, regen, armor
- [x] Camera: smooth follow + trauma-based screen shake
- [x] Infinite scrolling ground — 5 biomes (Grass/Dungeon/Snow/Sand/CrystalCaves) with decor tiles
- [x] Custom spatial hash grid — supports 300+ simultaneous enemies without physics-engine cost
- [x] Object pooling (enemies, projectiles, pickups, damage numbers)

### 2. Combat & weapons (11 weapons implemented)
- [x] Knife — auto-fires at nearest enemy (Wizard & Ranger starter options)
- [x] Whip — melee slash, both sides at higher levels (Knight starter)
- [x] Magic Bolt — homing projectiles (Wizard starter)
- [x] Holy Water — lobbed flasks leave burning ground pools (Cleric starter)
- [x] Axe — lobbed, spinning, piercing arcs
- [x] Lightning — random strikes on visible enemies
- [x] Boomerang — flies out and returns, re-hits
- [x] Sacred Orb — permanent orbiting orbs
- [x] Aura — persistent damaging field around the player
- [x] Fireball — piercing flame bolt
- [x] Javelin — hovering magic lance that dashes through foes (evolves to Valkyrie Lance)
- [x] **Evolutions** — weapon evolutions unlocked at Lv8+ + linked passive
- [x] Crit chance (Luck scaling), damage numbers, knockback, hit-flash animations

### 3. Enemies & bosses
- [x] All **34 enemy sprites** + map-specific rosters wired up, data-driven stats (trash/swarm/fast/mid/tank archetypes)
- [x] **Sectioned spawn eras**: early trash → mid roster → tough late game → endgame (strongest only + elites/bosses); weak ids phase out, returning ids scale up
- [x] Minute-by-minute spawn timeline with rising HP/damage/speed scaling
- [x] Special events: encircling rings, side rushes, swarm floods, per-map flyby flocks, pincer ambushes, Blood Moon
- [x] Special events: **treasure goblin** (flees, coin shower if killed, escapes), **healing fountain** (one-use, timed despawn), **elite wave** (4 elites close in)
- [x] Elite variants (scaled, tinted, guaranteed chest drops)
- [x] 15 bosses across the 5 maps with unique signature attacks, per-boss enrage timer, and boss health bar
- [x] Endless Mode with compounding overtime scaling, 5-minute loops, looping bosses, and Triple Endless Chests

### 4. Progression
- [x] XP gems in 4 tiers (blue/green/red/purple) with magnet attraction + gem merging
- [x] XP curve with multiple queued level-ups
- [x] Level-up screen: 3 weighted random choices, reroll (Luck-scaled), skip
- [x] 10 passives (Might, Armor, Max HP, Regen, Move Speed, Magnet, Cooldown, Area, Luck, Growth)
- [x] Weapon/passive slot caps (6 + 6) and raised level caps (`50` / `25`)
- [x] Chests from elites/bosses granting instant upgrades
- [x] 4 playable heroes with unique starting weapons and stat bonuses
- [x] **Meta-progression shop** on the title screen: `total_gold` buys 6 permanent upgrades × 5 ranks (Vigor/Power/Plating/Swiftness/Greed/Mastery)

### 5. Pickups & drops
- [x] XP gems, Coins, Coin Bags (gold), Heart, Meat (heal)
- [x] Magnet (pull all gems), Bomb (screen nuke), Clock (freeze time)
- [x] Secret pickups: **Golden Idol** (+150 gold, very rare), **Cursed Skull** (gamble: +300 gold or −20 HP), both Luck-boosted
- [x] Gold persists across runs (meta currency, spendable in the shop)

### 6. UI/UX
- [x] Title screen with animated hero select (stats, starter weapon, bonus)
- [x] HUD: XP bar, level, run timer, kill counter, gold counter, weapon/passive loadout icons, hover/tap tooltips, plus top-right `||` Pause and `CHEAT` buttons and floating `TouchJoystick` for mobile/touchscreens
- [x] Boss health bar + intro banners + event toasts + off-screen Boss/Chest indicators
- [x] Pause menu (Esc): stats, loadout, audio toggles, restart/quit
- [x] Game over + victory screens with run stats, Continue (Endless), and persisted best times
- [x] All fixed UI strings routed through the `L` string table (`scripts/ui/loc.gd`) — localization-ready

### 7. Audio (procedural SFX + 8-bit soundtrack)
- [x] SFX set: shoot/axe/whip/holy/bolt/lightning/hit/die/hurt/xp/coin/heal/magnet/bomb/clock/chest/levelup/boss roar/freeze/win/lose/click
- [x] Per-map 8-bit soundtrack (one looping OGG per arena), intense boss loop with crossfade
- [x] Title and map-select screens are silent until the player picks a map
- [x] Music/SFX toggles, persisted settings

### 8. Game feel / polish
- [x] Hit-stop style hit flash, knockback, death poofs, explosion FX, level-up FX
- [x] Screen shake (hits, boss roar, explosions), freeze-effect tint
- [x] Spawn warm-up fade for on-screen event spawns
- [x] Enemy separation steering (no single-file stacking)

### 9. Quality engineering
- [x] Headless smoke test (`-- --smoketest`) — **SMOKE_OK**
- [x] Weapon-mechanic test (`-- --weapontest`) — **WEAPON_OK**
- [x] Enemy-spawn test (`-- --enemytest`) — **ENEMY_OK**
- [x] UI regression test (`-- --uitest`) — **UI_OK**
- [x] Dev hotkeys (F1–F8) & Cheat Menu (F4)
- [x] Export presets for **Windows** (x86_64, embedded PCK) and **Linux** (x86_64) in `export_presets.cfg`
- [x] Balance pass from playtesting
- [x] Meta-progression shop
- [x] More event variety + secret pickups
- [x] Localization-ready strings

---

## Upcoming Work — Major Identity Expansion (4 Systems)

Planned to give Grimbyte a distinct mechanical identity beyond a standard Survivors-like. All systems are designed to stay within the **300-enemy / 60 Hz** budget (flat scalar status timers on `Enemy`, staggered 4 Hz DoT ticks, reused spatial query buffers, chunk-bounded arena objects, single-pass CanvasLayer shader overlays).

### Phase 1: Global Elemental Cores & Synergies (2 Dedicated Slots — All Weapons)
- [x] Add `ELEMENTS` (`fire`, `frost`, `lightning`, `poison`, `void`) and `ELEMENT_REACTIONS` data tables to `scripts/data/db.gd`.
- [x] Add `elements: Array[String]` (max 2 dedicated global core slots, separate from the 6 evolution passives) + `elements_changed` signal to `scripts/autoload/game.gd`.
- [x] Create `scripts/systems/status_system.gd` with spatial payoffs for all 5 cores + all 6 reactions:
  - [x] **Fire Core:** Ignites foes; killed burning foes trigger a **68 px Corpse Explosion** that chains through packs.
  - [x] **Frost Core:** Chills & **flash-freezes** non-elite foes; killing frosted foes **shatters them into 4 piercing ice shards**.
  - [x] **Lightning Core:** Shocks foes and **chains a jagged lightning bolt** to +1 nearby enemy (55% dmg).
  - [x] **Poison Core:** Poisons foes; killed poisoned foes burst into a **lingering Plague Cloud** (3s toxic puddle, capped at 6 active).
  - [x] **Void Core:** Marks foes (+15% dmg taken) and periodically spawns a **Gravity Well** (85 px) that clumps enemies.
  - [x] **6 Elemental Reactions:** `SHATTER`, `COMBUST`, `MELT`, `SINGULARITY`, `BLIGHT`, `OVERLOAD` with bold callouts & burst FX.
- [x] Add flat scalar status fields + flash-freeze + staggered 4 Hz DoT ticks to `scripts/entities/enemy.gd`.
- [x] Hook `Combat.hit()` (`scripts/core/combat.gd`) and `Weapon` (`scripts/weapons/weapon.gd`) to apply global cores, tint damage numbers, and tint projectiles/whip/orbs/aura.
- [x] Display 2-slot **Elemental Core badges** + active **Synergy** pill on the HUD (`scripts/ui/hud.gd`) with hover/tap tooltips (`scripts/ui/ui_tooltip.gd`).
- [x] Tests: extend `--weapontest` for Global Cores, all 5 spatial payoffs, and all 6 reactions.

### Phase 2: Risk / Reward World Shrines (Touch-to-Activate)
- [x] Add `SHRINES` data table to `scripts/data/db.gd` (`blood_altar`, `greed_obelisk`, `forge_anvil`, touch-to-activate, 36 px radius, far spawn 560–760 px) and `shrine_might_bonus` to `scripts/autoload/game.gd` (`recalc_stats()`).
- [x] Create `scripts/entities/world_shrine.gd` with pulsing aura ring, instant touch activation, 75s untouched despawn, and pressure wave on touch:
  - [x] **Blood Altar:** Trade 25% current HP (non-lethal, min 1 HP) → permanent **+18% Might**.
  - [x] **Greed Obelisk:** Spawn instant 3-elite pack → **3× Gold** drops + guaranteed **Chest** from last elite.
  - [x] **Forge Anvil:** Spawn fast swarm ring on touch → open 3-card **Forge Overlay** (`scripts/ui/forge_menu.gd`, reusing `LevelUpMenu` style) to pick/equip a Global Elemental Core (`DB.ELEMENTS`, max 2 slots).
- [x] Schedule periodic Shrine spawns every 105–135s in `scripts/systems/enemy_spawner.gd` (max 1 active shrine, skipped while a boss is active).
- [x] Add gold/yellow off-screen directional indicator (`ALTAR` / `OBELISK` / `FORGE`) in `scripts/ui/hud.gd` (`_update_indicators()`) and spawn banner announcement.
- [x] Tests: extend `--smoketest` & `--uitest` to verify far default spawn, instant touch activation, HUD pointer, and all 3 shrine rewards.

### Phase 3: Boss Soul / Relic Absorption (All 15 Bosses)
- [ ] Add `BOSS_SOULS` data table (all 15 boss IDs) to `scripts/data/db.gd` and `boss_souls: Array[String]` + `souls_changed` signal to `scripts/autoload/game.gd`.
- [ ] Create `scripts/systems/soul_system.gd` and wire into `Main.on_boss_died()` so defeating any boss absorbs its Soul for the rest of the run (persisting into Endless mode):
  - [ ] **Slime King → Ooze Core:** Every 6s, Slime Slam ring (55 px, knockback + 40% slow).
  - [ ] **Treant → Heartwood Root:** Every 7s, snares up to 4 nearby foes (immobilized 2s, +20% dmg taken).
  - [ ] **Sylvan Hydra → Hydra Fang:** 25% Poison proc on hits; every 10th kill fires 3-bolt venom volley.
  - [ ] **Reaper → Reaper's Shroud:** On hurt (12s CD), Blink Slash (0.6s i-frames + 120 px cleave executing non-bosses <15% HP).
  - [ ] **Vampire Lord → Crimson Mist:** On hurt (15s CD) or every 30 kills, 1.0s i-frames + +35% speed, heal 5% max HP on exit.
  - [ ] **Demon Lord → Infernal Sigil:** Every 8s, rotating 4-beam Hellfire Cross applying Fire.
  - [ ] **Wendigo → Wendigo Hunger:** Every 8s, 1.8s Feral Surge (+45% speed + slash damage on graze with 0.3s contact grace).
  - [ ] **Frost Wyrm → Wyrm's Breath:** Every 6s, Frost Cone in `aim_dir` applying Frost.
  - [ ] **Ice Queen → Glacial Crown:** Every 7s, rain 5 Icicle Shards applying Frost (+25% Shatter radius).
  - [ ] **Giant Scorpion → Scorpion Stinger:** Crits lob a Venom Glob leaving a 3s Poison puddle.
  - [ ] **Stone Golem → Titan Heart:** +3 Armor; every 8s release 95 px Seismic Shockwave knocking back foes & breaking props.
  - [ ] **Pharaoh Lich → Pharaoh's Seal:** Every 9s, curse 3 enemies with Tomb Mark (Void); marked foes explode on death and chain once.
  - [ ] **Crystal Wyrm → Prism Scale:** All player projectiles gain +1 Ricochet (+15% dmg on bounce).
  - [ ] **Crystal Titan → Shatter Core:** 15% on kill (0.4s CD) to erupt 3 radial Crystal Spires.
  - [ ] **Crystal Crab → Carapace Spin:** Every 10s, 3s Crystal Shell (-40% damage taken + contact deflection damage).
- [ ] Add `_souls_box` relic icon row to `scripts/ui/hud.gd` and `show_soul(boss_id)` hover/tap tooltip to `scripts/ui/ui_tooltip.gd`.
- [ ] Tests: add Boss Soul proc verification to `--weapontest` / `--smoketest` and relic HUD/tooltip checks to `--uitest`.

### Phase 4: Interactive Arena Mechanics (1 Live Mechanic per Map)
- [ ] Add `ARENA_MECHANICS` config to `scripts/data/db.gd`.
- [ ] Create `scripts/systems/arena_director.gd` and `scripts/entities/arena_object.gd`; add chunk fill/cull callbacks to `scripts/world/ground.gd`.
- [ ] Add `env_vel` / `slip_vel` / `temp_might_mult` hooks to `scripts/entities/player.gd`, `scripts/entities/enemy.gd`, and `scripts/entities/projectile.gd`.
- [ ] Add lightweight weather/darkness `CanvasLayer` shader overlay and active weather status chip to `scripts/ui/hud.gd`.
- [ ] Implement all 5 map mechanics:
  - [ ] **Grasslands (`Grass`):** Periodic **Wind Gusts** (pushes enemies & curves projectiles) + destructible **Beehives** (anger hornet swarm; drop Honey heal + speed boost & gold).
  - [ ] **Sunken Dungeon (`Dungeon`):** **Creeping Darkness** + shadow surges; lightable **Torch Braziers** (push back darkness in 160 px radius + **+20% Might** aura for 25s).
  - [ ] **Frozen Wastes (`Snow`):** Slippery **Ice Patches** (`slip_vel` inertia) + periodic **Blizzards** (builds Chill up to -30% speed); **Campfires** prevent/clear Chill and grant warmth regen.
  - [ ] **Scorched Sands (`Sand`):** Shifting **Quicksand Pits** (inward pull + slow on player & enemies) + periodic **Sandstorms** (visibility haze + drift).
  - [ ] **Crystal Caves (`CrystalCaves`):** **Resonant Crystals** that refract player (and on-screen boss) projectiles into 2–3 split beams + periodic **Harmonic Pulse** (+25% split beam damage).
- [ ] Tests: extend `--enemytest` & `--smoketest` across all 5 maps verifying chunk spawn/cull, weather cycles, and object interactions.

### Phase 5: In-Run Currency (Soul Shards / Essence)
- [ ] Add `soul_shards` (resets to `0` each run, never banked into `total_gold`) + `shards_changed` signal to `scripts/autoload/game.gd` so meta-Gold stays pure and players never hesitate to spend mid-run.
- [ ] Drop Soul Shards from Elites, Bosses, World Shrines, and special breakables/pickups (`scripts/entities/pickup.gd`, `scripts/main.gd`).
- [ ] Add a compact Shard counter pill to `scripts/ui/hud.gd` (top-right, next to Gold/Kills) with hover/tap tooltip explaining it is run-only.
- [ ] Add mid-run spending sinks tuned independently of meta-Gold / Greed ranks:
  - [ ] Level-up / Forge / Shrine **rerolls & banish** using Shards.
  - [ ] Optional **Mid-Run Merchant / Wandering Peddler** event selling weapon infusions, heals, Elemental Core swaps, or temporary buffs.
- [ ] Add Shard test controls in `scripts/ui/cheat_menu.gd` (`[DEV] Debug`) and verify drop/spend/reset in `--smoketest` & `--uitest`.

### Cross-Cutting Polish & Dev Tools
- [ ] Add Cheat Menu (`scripts/ui/cheat_menu.gd`) buttons for testing: Spawn Shrine, Grant Boss Soul, Trigger Map Weather, Infuse Weapon Mod.
- [ ] Ensure mobile/touch compatibility: `MOUSE_FILTER_IGNORE` on overlays/chips, tap-to-toggle tooltips on Boss Souls, zero overlap with `TouchJoystick`.
- [ ] Localization keys for all new banners, tooltips, shrines, souls, modifiers, and weather chips in `scripts/ui/loc.gd`.

---

## Remaining Backlog (Post-Completion Ideas)
- [ ] Web export preset (needs WASM template + audio latency testing)
- [ ] Real translation files (CSV/PO) consuming the `L` table keys
- [ ] More heroes / weapon evolutions
- [ ] Steam/itch packaging pipeline
- [ ] Soundtrack polish: trim ~7 s fade-out tail and/or set custom loop points in `tools/import_music.py` / OGG import settings so loops repeat seamlessly.
