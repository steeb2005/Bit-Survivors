# Bit Survivors — TODO & Roadmap

A Vampire Survivors–style "bullet heaven" built in **Godot 4.7** using the
**Survivors Starter Kit** sprite pack (by Sneznyj 3D).

| Document control | |
|---|---|
| Project | Bit Survivors |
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

Planned to give Bit Survivors a distinct mechanical identity beyond a standard Survivors-like. All systems are designed to stay within the **300-enemy / 60 Hz** budget (flat scalar status timers on `Enemy`, staggered 4 Hz DoT ticks, reused spatial query buffers, chunk-bounded arena objects, single-pass CanvasLayer shader overlays).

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

### Phase 3: (Removed — Boss Soul / Relic Absorption scrapped; see new design direction)

### Cross-Cutting Polish & Dev Tools
- [ ] Add Cheat Menu (`scripts/ui/cheat_menu.gd`) buttons for testing: Spawn Shrine, Grant Boss Soul, Trigger Map Weather, Infuse Weapon Mod.
- [ ] Ensure mobile/touch compatibility: `MOUSE_FILTER_IGNORE` on overlays/chips, tap-to-toggle tooltips on Boss Souls, zero overlap with `TouchJoystick`.
- [ ] Localization keys for all new banners, tooltips, shrines, souls, modifiers, and weather chips in `scripts/ui/loc.gd`.

---

## Boss Difficulty Rebalance Audit (Target: 1st = Doable, 2nd = Moderate, Final = Very Difficult)
*(Audit only — no code changed yet except `Demon_Lord`.)*
- [ ] **Grasslands (`Grass`):**
  - **Boss 1 — `Slime_King`** (900 HP, `slime_slam`): **Good (Doable)** — clean telegraphed leap + mini slimes.
  - **Boss 2 — `Treant`** (1700 HP, `grasping_roots`): **Too Easy** — only 3–5 slow telegraphs on a single pattern with 1.2s cooldown. Add a 2nd alternating attack (e.g., radial thorn burst or wider root cage) and bump HP to ~2400.
  - **Final — `Sylvan_Hydra`** (8500 HP, `venom_volley`): **Too Easy for Final** — only 3 small 3–4 orb fans (`150 px/s`). Upgrade to denser multi-head fans (6–8 orbs, faster) + alternating venom rain / toxic puddle barrage + tighter cooldown.
- [ ] **Sunken Dungeon (`Dungeon`):**
  - **Boss 1 — `Reaper`** (3200 HP, 54 spd, 30 dmg, `blink_slash`): **Way Too Hard for Boss 1** — has 3.5× the HP, 2× the damage, and 2× the speed of other Boss 1s (Slime King/Wendigo/Scorpion are 900–950 HP, 14–15 dmg)! Lower to ~1200 HP / ~42 spd / ~18 dmg for Slot 1.
  - **Boss 2 — `Vampire_Lord`** (4800 HP, `blood_nova`): **Slightly High HP / Good Mechanics** — 2-ring Blood Nova + Bat swarm feels great for Boss 2; trim HP slightly (~3400–3800) if needed to match other Slot 2s.
  - **Final — `Dread_Skull`** (9000 HP, `skull_inferno`): **Moderate -> Buff to Very Difficult** — mouth fireballs (3–5 fan) & 5–7 skeleton hands are readable; increase fireball volley density/speed (5–7 fan + faster cadence) and summon 7–10 hands with tighter cooldown.
- [ ] **Frozen Wastes (`Snow`):**
  - **Boss 1 — `Wendigo`** (950 HP, `triple_pounce`): **Good (Doable)** — fast 3-dash sidestep check; enraged 6 dashes at `520 px/s` can feel spiky for a Boss 1 (consider capping enraged dashes at 4–5).
  - **Boss 2 — `Frost_Wyrm`** (2900 HP, `ice_breath`): **Good (Moderate)** — twin sweeping frost streams + glacial lunge + frost ring hits the sweet spot.
  - **Final — `Ice_Queen`** (8800 HP, `glacial_barrage`): **Good (Very Difficult)** — 3-pattern cryo rotation (blizzard ring + spirals, ice lance fans + shockwave, hailstorm) is a strong benchmark for other Final bosses.
- [ ] **Scorched Sands (`Sand`):**
  - **Boss 1 — `Giant_Scorpion`** (950 HP, `venom_lob`): **Good (Doable)** — 2 predicted venom volleys leaving poison pools.
  - **Boss 2 — `Sand_Golem`** (2800 HP, `seismic_slam`): **Good (Moderate)** — alternating ground-pound tremors + sweeping dual Sandstorms.
  - **Final — `Pharaoh_Lich`** (9000 HP, `tomb_curse`): **Slightly Easy for Final** — Mummies + 2 delayed homing orb waves can be kited easily. Add a 2nd alternating attack (e.g., cursed obelisk beams or denser orb spiral) and shorter cooldown.
- [ ] **Crystal Caves (`CrystalCaves`):**
  - **Boss 1 — `Crystal_Wyrm`** (1800 HP, `prism_ricochet`): **Slightly Hard for Boss 1** — double-bouncing ricochet shards + high-speed shard dash + 1800 HP is closer to Boss 2 difficulty (fine for late-Gauntlet Stage 3, slightly tough in Classic 5:00).
  - **Boss 2 — `Crystal_Titan`** (3600 HP, `shatter_spires`): **Good (Moderate)** — cascading spire lines + X-shaped barrage feels punchy.
  - **Final — `Crystal_Crab`** (9200 HP, `shell_spin`): **Moderate -> Buff to Very Difficult** — stationary alternating volleys + vertical crystal jumps are clean; speed up volley cadence and add more falling crystal telegraphs when enraged.
- [ ] **The Pyre (`Hell`):**
  - **Boss 1 — `Cerberus`** (1900 HP, `cerberus_tri`): **Good (Doable / Late-Gauntlet Boss 1)** — readable 3-head combo + Gatekeeper charge (without shockwave).
  - **Boss 2 — `Buer`** (3800 HP, `buer_wheel`): **Good (Moderate)** — 72° bouncing cartwheel + Apothecary Spores & destructible Healing Bulbs forces active target switching.
  - **Final — `Demon_Lord`** (9000 HP, `hellfire_cross`): **Upgraded to Very Difficult** — 5–6 rapid counter-rotating 14–18 orb spiral curtains + aimed snipe fans + staggered waves of 8–11 towering Fire Pillars with mid-wave fireball rings.

---

## Boss Sprite Redo Queue (Codixel Polish)
- [x] **`Boss_Cerberus.png`** (`the_pyre`) — Rebuilt via Codixel from reference (`448×240`, `56×48` 8×5): grounded 4-phase walk, low-profile charge, Tri-Elemental mouth glow, aligned hit flash, and skeleton-dissolve death.

### Priority 1 — Redo
- [x] **`Boss_Wendigo.png`** (`frozen_wastes`) — Rebuilt via Codixel from reference in Glacial Frostbite snow-map palette (`384×192`, `48×48` 8×4): two-legged stalking walk, ground-crouch airborne pounce/slash, aligned hit flash, and frost-dissolve fallen-skull death.
- [x] **`Boss_Ice_Queen.png`** (`frozen_wastes`) — Replace flat symmetrical T-pose paper doll with a regal floating frost monarch, deeper icy palette, and expressive casting animation.
- [x] **`Boss_Sand_Golem.png`** (`scorched_sands`) — Renamed from `Stone_Golem` and rebuilt via Codixel (`256×128`, native `32×32` 8×4 matching game texel density): 3/4 right-facing Scorched Sandstone colossus, striding walk, overhead double-fist ground smash, aligned hit flash, and crumble-to-sand-dune death.
- [x] **`Boss_Sylvan_Hydra.png`** (`grasslands`) — Separate stacked heads onto sinuous independent necks, replace flat brown disc base, and add fluid multi-head sway/attack.
- [x] **`Boss_Frost_Wyrm.png`** (`frozen_wastes`) — Replace rigid "J"-shaped caterpillar body with an undulating serpentine frost drake and stronger wing/breath motion.

### Priority 2 — Optional Polish
- [x] **`Boss_Pharaoh_Lich.png`** (`scorched_sands`) — Add livelier robe/staff motion in `Move`/`Attack` and fix the blocky/striped `Death` frames (F2–F3).
- [x] **`Boss_Demon_Lord.png`** (`the_pyre`) — Make silhouette less blocky and give `Move` vs `Attack` distinct, dramatic final-boss poses.
- [x] **`Boss_Giant_Scorpion.png`** (`scorched_sands`) — Loosen leg/pincer motion in `Move` and clean up the noisy `Death` scatter.

---

## Elite Signature Attacks (Planned)
Lightweight, telegraphed mini-attacks for all 12 elites driven by a single `ELITE_SPECIALS` table in `scripts/data/db.gd` + `_tick_elite_special(dt)` in `scripts/entities/enemy.gd` (only active when on-screen; staggered initial cooldown `1.5–4.0 s` so 4-elite waves never overlap on one frame; pause/slow during active boss fights).

Shared reusable archetypes: `dash`, `slam_ring`, `orb_fan`, `nova`, `lob_pool`, `chain_flail`.

### Grasslands (`grasslands`)
- [x] **`Elite_Alpha_Goblin`** (`dash` — *Shank Lunge*): `0.6 s` aimed line telegraph → quick dagger lunge forward (`4.5–5.5 s` cd).
  - **Attack sprite / VFX:** Low crouched dash pose with extended rusty dagger + brief white/yellow slash smear arc behind the blade.
  - **Projectile:** None (melee lunge hitbox).
- [x] **`Elite_Elder_Stag`** (`slam_ring` — *Antler Stomp*): `0.7 s` rear-up glow → small expanding green shockwave ring + brief knockback (`5.0–6.0 s` cd).
  - **Attack sprite / VFX:** Front hooves raised, emerald glow flickering on antlers; expanding pixelated mossy-green ring with tiny leaf flecks on the ground.
  - **Projectile:** None (expanding ground ring).

### Sunken Dungeon (`dungeon`)
- [x] **`Elite_Blood_Acolyte`** (`nova` — *Blood Pulse*): `0.55 s` cast glow → 6 crimson orbs spin outward (easing out to `~78 px`) and return back to the acolyte over `2.4 s` (`5.0–6.0 s` cd).
  - **Attack sprite / VFX:** Arms raised / robe flaring with a dark crimson rune halo briefly beneath its feet.
  - **Projectile:** 6× small glowing **crimson blood orbs** (`#d9264b` core, `#ff8099` center highlight, `#221830` outline) with faint trailing blood pixels.
- [x] **`Elite_Dread_Knight`** (`dash` — *Dread Slash*): `0.48 s` swing wind-up → throws a purple crescent slash projectile a constant short range (`~115 px`, `0.66 s`, `4.5–5.5 s` cd).
  - **Attack sprite / VFX:** Leaning forward behind a heavy dark-iron broadsword with a pale steel/violet horizontal cleave arc and stone-dust puff at feet.
  - **Projectile:** None (melee charge hitbox).

### Frozen Wastes (`frozen_wastes`)
- [x] **`Elite_Frost_Warchief`** (`orb_fan` — *Frost Volley*): `0.56 s` wind-up → aimed 3-shard ice fan (`-18°/0°/+18°`, chills on hit, `4.8–5.8 s` cd).
  - **Attack sprite / VFX:** Weapon swung outward releasing a crisp cyan-white frost flash cone at the front.
  - **Projectile:** 3× pointed **jagged ice shards** (`#4ec8f0` body, `#e8fbff` leading tip, `#1c3148` outline) spinning slightly or oriented along velocity.
- [x] **`Elite_Glacier_Brute`** (`slam_ring` — *Ice Quake*): `0.72 s` overhead hammer wind-up → larger circular cryo wave ring (`24→120 px`, `FX_Glacier_Quake_Ring.png` `512×64` 8f, chills player on hit, `5.5–6.5 s` cd).
  - **Attack sprite / VFX:** Overhead double-fist slam impact with spiky pale-blue ice cracks radiating outward across a small circular ring.
  - **Projectile:** None (expanding cryo ring).

### Scorched Sands (`scorched_sands`)
- [x] **`Elite_Anubis_Guard`** (`orb_fan` — *Cursed Bolts*): `0.56 s` khopesh swing wind-up → aimed 3-bolt gold/violet spread (`-18°/0°/+18°`, `5.0–6.0 s` cd).
  - **Attack sprite / VFX:** Jackal-guard raises bronze-and-violet staff; small golden sun-ring spark flashes at the staff tip.
  - **Projectile:** 3× **cursed gold/violet bolts** (`#a155e8` outer aura, `#ffcf5c` hot core, `#221830` outline) with tiny sand-spark tail pixels.
- [x] **`Elite_Scarab_Champion`** (`lob_pool` — *Venom Spit*): `0.56 s` wind-up → 1 arching acid-green venom glob bursting into a bubbling toxic puddle (`~34 px` radius, `2.8 s`, `5.5–6.5 s` cd).
  - **Attack sprite / VFX:** Mandibles open with a bubbling acid-green droplet pulsing at the mouth before launch.
  - **Projectile:** 1× arching **acid-green venom glob** (`#6bd12c` body, `#c8ff66` highlight) bursting into a small bubbling toxic puddle (`~36 px` radius, `2.5–3.0 s` duration).

### Crystal Caves (`crystal_caves`)
- [x] **`Elite_Geode_Shell`** (`slam_ring` — *Shell Slam*): `0.62 s` crouch/jump telegraph → slams down firing a 4-way amethyst geode orb burst (`+`/`×`, `5.0–6.0 s` cd).
  - **Attack sprite / VFX:** Pulls slightly into shell as back crystals flare bright orchid/white, then slams down leaving a jagged purple-rock crack ring.
  - **Projectile:** 4× short-range **amethyst crystal shards** (`#b84dff` body, `#f2ccff` tip, `#221830` outline) fired diagonally/cardinally with the ring.
- [x] **`Elite_Prism_Sentinel`** (`beam` — *Prism Beam*): `0.65 s` eye-charge flare + thin sightline → straight refraction beam strip (`340 px`, white-cyan inner flash, `#66ffff` mid-beam, `#e066ff` jagged outer aura, `#221830` tips/sparks; `4.5–5.5 s` cd).
  - **Attack sprite / VFX:** Central cyan eye flashes bright white-cyan with a tiny diamond refraction cross just before firing.
  - **Projectile:** Straight animated **refraction beam strip** (`Elite_Prism_Sentinel_Beam.png`, `384×16`, 6f `64×16`).

### The Pyre (`the_pyre`)
- [x] **`Elite_Brimstone_Behemoth`** (`chain_flail` — *Hellchain Spin*): `0.7 s` raised-arm wind-up (no orbit telegraph ring) → swings a `128 px` straight line of glowing fiery hollow ring chain links & spiked iron ball from its raised hand for `~2.5 s` (`5.5–6.5 s` cd).
  - **Attack sprite / VFX:** Twisting torso/arms swinging a taut line of dark-iron **pixel chain links** (`#3b3038` / `#5a4a52`) radiating from the body to the orbiting ball, with small ember sparks trailing behind the arc.
  - **Projectile:** Orbiting **spiked fiery iron ball** (`~14–16 px`, charred iron `#2a2026` core with glowing `#ff6a1a` / `#ffd24c` magma cracks and short flame licks), dealing contact damage during the spin.
- [x] **`Elite_Hellfire_Executioner`** (`slash` — *Hellfire Cleave*): `0.58 s` flaming crown/axe wind-up → launches a fiery crescent slash (`Elite_Hellfire_Executioner_Slash.png`, `256×32`) across the screen until off-screen with a lightweight inline ember trail (`4.5–5.5 s` cd).
  - **Attack sprite / VFX:** Crown and axe ignite, sweeping wide fiery cleave arc across body into a low two-handed follow-through.
  - **Projectile:** Animated **fiery crescent slash** (`32×32` 8f) leaving trailing orange-yellow scorch embers.

---

## Player Status Effects / Debuffs (Implemented)
Expand the player debuff system beyond the current 2 effects (`slow`, `invert` in `scripts/entities/player.gd`) with crisp **overhead `12×12` 4-frame pixel-art indicators** (now in `assets/sprites/Effects/Status/`).

### Implementation Rundown
- **State (`scripts/entities/player.gd`):** Flat scalar timers (`_slow_until`, `_invert_until`, `_poison_until`, `_burn_until`, `_bleed_until`, `_fragile_until`, `_root_until`, `_weak_until`) + staggered DoT tick accumulator (`0.5 s` interval) — zero extra per-effect nodes or allocations.
- **Visuals:** Single reused child `AnimatedSprite2D` floating overhead (`position = Vector2(0, -18)`) showing the highest-priority active debuff icon (with optional subtle sprite `modulate` tint + `Walk` `speed_scale = 0.7` during Slow/Root + brief floating `SLOWED`/`INVERTED`/etc. pop via `DamageNumber` on initial apply).
- **Rules / Fairness:** DoTs (`poison`, `burn`) are non-lethal (floor at `1 HP`); **no full Freeze/Stun** on the player (Root is a heavy slow `0.35×` max); `invulnerable_god` blocks all debuffs; re-applying refreshes duration without stacking infinitely.
- **Sources:** Wired directly into existing elite attacks (`enemy.gd`), boss hazards (`boss_hazard.gd`), and weapon cooldown (`weapon.gd`).

### Debuff Roster & Icons (`assets/sprites/Effects/Status/`)
- [x] **Slow / Chill** — `0.70–0.72×` speed for `1.2–1.4 s` (`Frost_Warchief`, `Glacier_Brute`, Snow boss hazards). Icon: `assets/sprites/Effects/Status/status_slow_snowflake.png`.
- [x] **Invert Controls** — reverses movement input (`Buer` / boss zones with `invert_dur`). Icon: `assets/sprites/Effects/Status/status_invert_arrows.png`.
- [x] **Poison / Venom** — light DoT (`2.5 HP` / `0.5 s`, `2.5 s`, min `1 HP`). Sources: `Scarab_Champion` (and helper ready for `Sylvan_Hydra`, `Giant_Scorpion`). Icon: `assets/sprites/Effects/Status/status_poison_drop.png`.
- [x] **Burn / Scorch** — short sharp DoT (`3.5 HP` / `0.5 s`, `1.8 s`, min `1 HP`). Sources: `Hellfire_Executioner`, `Brimstone_Behemoth`, `hell_pillar` hazards (helper ready for `Cerberus`, `Demon_Lord`, `Dread_Skull`). Icon: `assets/sprites/Effects/Status/status_burn_flame.png`.
- [x] **Bleed / Cursed** — `+22%` damage taken & halved regen for `3 s`. Sources: `Blood_Acolyte`, `Dread_Knight`, `Anubis_Guard`. Icon: `assets/sprites/Effects/Status/status_bleed_cursed.png`.
- [x] **Shatter / Fragile** — 1-charge debuff: next hit deals `+35%` bonus damage (clears on hit or after `4 s`). Sources: `Prism_Sentinel`, `Geode_Shell`. Icon: `assets/sprites/Effects/Status/status_fragile_crystal.png`.
- [x] **Root / Snare (Soft)** — heavy slow (`0.35×` speed for `0.65–0.75 s`, never 0% stun). Sources: `Elder_Stag`, `grasping_roots` (`Treant`). Icon: `assets/sprites/Effects/Status/status_root_vines.png`.
- [x] **Weakened** *(API + icon + `weapon.gd` cooldown hook wired)* — `+25%` weapon cooldown for `2.5 s`. Icon: `assets/sprites/Effects/Status/status_weakened_sword.png`.

---

## Weapon Evolution Icons & Projectiles (Planned)
Give every evolved weapon a distinct icon (`WEAPON_EVO_ICON_FILES` in `scripts/data/db.gd`) and distinct projectile/VFX sheet (`WEAPON_SHEET` / evo branch in `scripts/weapons/weapon.gd`). `javelin` (`Valkyrie Lance`) already has both (`Icon_Javelin_Evo.png`, `Proj_Javelin_Evo_Attack.png`).

- [x] **Knife → Blade Storm** (`might`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Knife_Evo.png` (`32×32`, borderless fanned trio of silver daggers with gold hilts and cyan wind).
  - *Projectile:* `assets/sprites/Weapons/Projectiles/Proj_Knife_Evo.png` (`96×16`, 4× `24×16` frames with escalating cyan wind slipstream at `18 fps`).
- [x] **Axe → Reaper's Edge** (`luck`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Axe_Evo.png` (`32×32`, borderless crimson/ruby/gold double-bladed war axe).
  - *Projectile:* `assets/sprites/Weapons/Projectiles/Proj_Axe_Evo.png` (`80×20`, 4× `20×20` spinning frames at `14 fps`).
- [x] **Lightning → Thunderstorm** (`cooldown`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Lightning_Evo.png` (`32×32`, borderless brooding dark-indigo storm cloud crackling with cyan & white-gold bolts).
  - *Projectile / VFX:* `assets/sprites/Weapons/Projectiles/Proj_Lightning_Evo.png` (`160×64`, 4× `40×64` branching sky-bolt with pulsing ground-impact crater ring at `14 fps`).
- [x] **Whip → Bloody Tear** (`armor`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Whip_Evo.png` (`32×32`, borderless coiled thorny crimson whip with ruby tip & gold trim).
  - *Projectile / VFX:* `assets/sprites/Weapons/Projectiles/Proj_Whip_Evo.png` (`768×32`, 8× `96×32` crimson lash frames at `44 fps`, native color tint).
- [x] **Holy Water → Blessed Font** (`max_hp`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Holy_Water_Evo.png` (`32×32`, borderless golden chalice overflowing with sky-blue & gold sacred flames).
  - *Projectile / VFX:* `assets/sprites/Weapons/Projectiles/Proj_Holy_Water_Flames_Evo.png` (`96×24`, 6× `16×24` gold/white/cyan consecrated flame frames at `12 fps`).
- [x] **Boomerang → Twin Fangs** (`move_speed`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Boomerang_Evo.png` (`32×32`, borderless silver/ivory & cyan double crescent fangs with hollow gold core).
  - *Projectile:* `assets/sprites/Weapons/Projectiles/Proj_Boomerang_Evo.png` (`96×24`, 4× `24×24` spinning frames with curved cyan slipstream trails at `14 fps`).
- [x] **Aether Orb → Sacred Orb** (`magnet`) *(implemented)*
  - *Base (new):* `assets/sprites/Weapons/Icons/Icon_Orbit_Base.png` (`16×16`) & `Proj_Orbit_Base.png` (`64×16`, 4× `16×16` smooth violet orb with orbiting motes at `8 fps`).
  - *Evo (existing promoted):* `assets/sprites/Weapons/Icons/Icon_Orbit_Orb.png` & `Proj_Orbit_Orb.png` (ornate deep-purple runic sigil orb).
- [x] **Magic Bolt → Arcane Torrent** (`growth`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Magic_Bolt_Evo.png` (`32×32`, borderless trio of magenta/cyan arcane star-bolts).
  - *Projectile:* `assets/sprites/Weapons/Projectiles/Proj_Magic_Bolt_Evo.png` (`64×16`, 4× `16×16` cyan-to-white arrow head) + `Proj_Magic_Bolt_Trail_Evo.png` (`80×16`, 4× `20×16` electric-magenta sparkle vapor trail).
- [x] **Halo → Seraph's Seal** (`regen`) *(implemented)*
  - *Base (new):* `assets/sprites/Weapons/Icons/Icon_Aura_Base.png` (`32×32`, golden ring) & `Proj_Aura_Base.png` (`384×96`, 4× `96×96` golden rune circle with rotating glyphs at `8 fps`).
  - *Evo (existing promoted):* `assets/sprites/Weapons/Icons/Icon_Aura_Evo.png` (`32×32`, golden ring with radiant emerald-white star core) & existing `Proj_Aura.png`.
- [x] **Fireball → Inferno** (`area`) *(implemented)*
  - *Icon:* `assets/sprites/Weapons/Icons/Icon_Fireball_Evo.png` (`32×32`, borderless blazing solar meteor core with crimson flames & embers).
  - *Projectile:* `assets/sprites/Weapons/Projectiles/Proj_Fireball_Evo.png` (`144×32`, 4× `36×32` escalating roaring fireball frames at `14 fps`).
- [x] **Javelin → Valkyrie Lance** (`move_speed`) *(already implemented)*
  - *Icon:* `Icon_Javelin_Evo.png`
  - *Projectile / VFX:* `Proj_Javelin_Evo_Attack.png`

---

## 12th Weapon & 2 New Passive Items (Planned — 12 Weapons / 12 Passives)
Balances the roster to **12 weapons & 12 passive items**, allowing every single weapon to pair **1:1 with a unique evolution passive** (`Move Speed` moves exclusively to **Boomerang → Twin Fangs**, `Echo` pairs with **Javelin → Valkyrie Lance**, and `Duration` pairs with **Runestone → Prism Shatter**).

### New Weapon #12 — **Runestone → Prism Shatter** (`behavior: "ricochet"`) *(implemented)*
- **Required Passive for Evo:** Currently `luck` *(switch to `duration` once Passive #11 is added)*.
- **Sprites:** `Icon_Runestone.png` (`32×32`), `Proj_Runestone.png` (`64×16`, 4× `16×16`), `Icon_Runestone_Evo.png` (`32×32`), `Proj_Runestone_Evo.png` (`96×24`, 4× `24×24`).
- **Functionality:** Enemy-to-enemy + screen-edge ricochet, `+8%` dmg per bounce, Lv6 `overcharge` shockwave on final bounce, evo `prism_split` spawning mini bouncing shards every 3rd hit.

### New Passive Item #11 — **Sun Dial** (`duration`) *(implemented)*
- **ID:** `duration`
- **What it does:** **`+15%` effect and pool duration per rank** — extends `Holy Water` pools, `Fireball` scorched trails, `Boomerang` flight time, and `Runestone` bounce lifetime.
- **Evo Pairing:** **Runestone → Prism Shatter** *(wired, unique 1:1 pairing)*.
- **Icon:** `assets/sprites/Weapons/Icons/Icon_Duration.png` (`32×32`, borderless brass sundial with glowing amber diamond core).

### New Passive Item #12 — **Echo Ring** (`echo`) *(implemented)*
- **ID:** `echo`
- **What it does:** **`+1` projectile / attack count at ranks 2 & 5** (capped at `+2` total).
- **Evo Pairing:** **Javelin → Valkyrie Lance** *(wired — all 12 weapons now pair 1:1 with a unique passive!)*.
- **Icon:** `assets/sprites/Weapons/Icons/Icon_Echo.png` (`32×32`, borderless silver-and-cyan twin mirror ring with white/cyan star core).

---

## Remaining Backlog (Post-Completion Ideas)
- [x] **6th Map — Hell / Inferno (Gauntlet Finale):** Add a 6th fiery/obsidian Hell biome as the final Gauntlet stage (keeping Crystal Caves as an earlier map), including tileset/props/monolith, native mob/elite/boss roster (or promoting/replacing Demon Lord as the finale boss), music track, and arena mechanic. *(Done: Ember Grounds `Hell` biome, sprites, mobs, elites, Cerberus/Molten Colossus/Demon Lord, and Dungeon `Crypt_Ghoul` swap; dedicated `hell.ogg` + Phase 4 arena mechanic optional later.)*
- [ ] Web export preset (needs WASM template + audio latency testing)
- [ ] Real translation files (CSV/PO) consuming the `L` table keys
- [ ] More heroes / weapon evolutions
- [ ] Steam/itch packaging pipeline
- [ ] Soundtrack polish: trim ~7 s fade-out tail and/or set custom loop points in `tools/import_music.py` / OGG import settings so loops repeat seamlessly.
