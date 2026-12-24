# Bit Survivors — Changelog


### 2026-12-24 — 15 Weapons (Arc Lightning & Void Rift), Weapon Upgrade Shrine, Chest Reveal Card, Boss/Gauntlet Rebalance & Web Performance Fixes

- **New Weapons #14 & #15 (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/tools/weapon_mechanic_test.gd`)**:
  - **Arc Lightning → Storm Orb (`chain_lightning`, `echo` evo):** Replaced `Icon_Lightning.png` (`32×32`) with the electric-blue bolt, reused `Icon_Lightning_Evo.png`, and extracted `Proj_Storm_Orb.png` (`192×48`, `4× 48×48`, cyan + yellow arcs). Base conjures instant jagged bolts from the player (`draw_polyline()`): single-target at Lv 1–2, unlocking chains at Lv 3–8 (up to 6 targets). Evo **Storm Orb** drifts outward slowly (`cooldown: 4.6×` mult) while zapping nearby foes with cyan/yellow arcs and brief slow.
  - **Void Rift → Event Horizon (`void_rift`, `magnet` evo):** Reuses `Icon_Core_Void.png` (base icon) and `FX_Elem_Void_Well.png` (base rift); added `Icon_Event_Horizon.png` (`32×32`) and dedicated seamless-loop `Proj_Event_Horizon.png` (`192×32`, `6× 32×32`). Base briefly pulls enemies inward with continuous per-frame suction (`0.65 s`, no pulsing) and damages/marks each foe once upon entering the dark core (`core_r`); Evo **Event Horizon** pulses ticks and implodes on collapse (`count: -1`, `cooldown: 1.65`, `duration: +1.15`, `area: 1.18`, `speed: 0.95`, `pull_spd: 1.10×`). Fixed `VoidRiftNode._physics_process()` crash when pulling bosses (`e.get("elite") == true`, immune on `Boss`).
- **Weapon Reworks, Balance & Hero Exclusivity (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `scripts/autoload/game.gd`, `scripts/main.gd`)**:
  - **Fireball Evo (Inferno):** Wired the Fire Core `ignite` effect onto `fireball` evo (pooled `ignite` flag reset in `setup_proj`, applied before `Combat.hit()` on direct hits and explosions so even one-shot kills trigger the fiery death blast).
  - **Crescent Blade / Crimson Rend (`whip`):** Fixed slash phasing through moving enemies by padding hit reach (`reach + 14 px`), forgiving close-range hits (`d <= 22 px`), and giving `SwordSlashArc._physics_process()` live hit detection sharing `hit_ids` across the `0.18 s` swing.
  - **Sword of Heaven (`lightning`):** Brightened `HeavenBeamStrike` shaft and ground halo alpha for clearer visibility.
  - **5-Weapon Balance Pass:** Tuned **Hunter's Bow → Arrow Storm** (Lv 8 `count +2 → +1`, Evo `damage 1.35 → 1.18`, `cooldown 0.72 → 0.84`), **Magic Bolt → Arcane Torrent** (Evo `cooldown 0.17 → 0.25`), **Javelin** (base `cooldown 4.0 → 2.8 s`), **Void Rift** (base `damage 12 → 16`), and **Aether Orb → Sacred Orb** (added Evo `damage 1.30`, `interval 0.80`).
  - **Hero-Exclusive Starters:** Locked `whip` (Knight), `bolt` (Wizard), `bow` (Ranger), and `holy_water` (Cleric) to their matching heroes in normal level-up pools via `DB.weapon_allowed_for_hero()` (Cheat Menu still grants all 15 weapons on any hero).
- **Forge Anvil → Weapon Upgrade Shrine (`scripts/ui/forge_menu.gd`, `scripts/weapons/weapon.gd`, `scripts/main.gd`, `scripts/core/sprite_lib.gd`, `scripts/tools/ui_test.gd`)**:
  - Replaced the global Elemental Core picker with 3 instant shrine choices: **Temper Weapon** (`+2` weapon levels, or `+12%` Might fallback), **Sharpen Arsenal** (`+1` passive rank, or `+8%` Might / `-5%` CD fallback), and **Catalyst / Masterwork** (instant evolution if ready, otherwise `+75` Gold, `+60` XP, and `+1` Reroll).
  - Neutralized `_mod_tint()` to return `Color.WHITE` so weapon sprites keep their custom colors; deleted 4 unused icons (`Icon_Core_{Fire,Frost,Lightning,Poison}.png`) while keeping `Icon_Core_Void.png` for Void Rift.
- **UI, VFX & Bug Fixes (`scripts/ui/chest_reward_menu.gd`, `scripts/entities/player.gd`, `scripts/entities/monolith.gd`, `scripts/ui/live_title_backdrop.gd`, `scripts/ui/map_select.gd`, `scripts/ui/loc.gd`)**:
  - **Chest Reward Reveal Card:** Added `ChestRewardMenu` center-screen reveal modal (rotating sunburst halo, icon flash pop, float bob, `0.35 s` input lock, auto-close on normal chests, explicit dismiss on evolutions, supports 3-card Endless chests) and wired into `main.open_chest()`.
  - **Player Hit-Blink Fix:** Switched i-frame blinking (`visible`) and damage/status tinting (`modulate`) from root `Player` to `sprite` so attached weapons and slashes stay solid and un-tinted when hit.
  - **Monolith Boss Beacon:** Replaced the `132 px` boss arena ring with a `420 px` vertical biome-colored sky beacon with rising light pulses and compact base halo.
  - **Menu Backdrop Transition:** Fixed `_fade_rect.z_index = 5` (was behind entities/flyers) and smoothed transitions to a full sine fade (`1.0` alpha) without camera jump/burst spikes.
  - **Gauntlet Label:** Changed Crystal Caves map-select badge from hardcoded `"STAGE 3"` to `"SECTION III"` (`map.gauntlet_sec_iii`).
- **Boss & Gauntlet Rebalance (`scripts/data/db.gd`, `scripts/entities/boss.gd`, `scripts/entities/boss_hazard.gd`)**:
  - Smoothed all 18 bosses' HP across tiers (1st: `900 → 1,750`, 2nd: `2,400 → 4,100`, 3rd/final: `5,200 → 8,200`, fixing spikes like Dungeon's `4,800` Vampire Lord vs Grass's `1,700` Treant and the `3.5×` 2nd→3rd jump).
  - Trimmed early Gauntlet non-finale 3rd bosses (`0.65×` Stage 1, `0.82×` Stage 2) and softened Gauntlet damage scaling (`0.18 → 0.13` per stage).
  - Removed **Sylvan Hydra** (`venom_volley`) expanding shockwave ring on its jump slam (kept impact poof and dodgeable venom splashes).
  - Fixed **Treant** `grasping_roots` showing a lingering frost icon after the root ended (removed redundant `apply_slow`, bumped `apply_root` to `0.90 s`) and lowered the ground telegraph `z_index` from `2` to `0` so it renders below the player.
- **Performance & Web Lag Fixes (`scripts/main.gd`, `scripts/autoload/sfx.gd`, `scripts/weapons/weapon.gd`)**:
  - Fixed synchronous Web stalls on boss spawn and the `5:00` mark by calling `_start_map_prewarm(G.current_map_id())` in `Main._ready()`, queueing **all** map sections' enemy pools (not only `early`), and prewarming `"boss"` music (`Sfx.prewarm_music_name("boss")`).
  - Benchmarked all 15 weapons against 200 live enemies: replaced expensive `sort_custom()` lambdas in **Void Rift** and **Shuriken** with allocation-free `_pick_spaced_targets()` (2.4–5.1× faster peaks) and collapsed **Arc Lightning** to a single `query_circle()` per cast.


### 2026-12-23 — Player Status Effects (8/8), Evolved Weapon Art & VFX (12/12), Runestone + Sun Dial + Echo Ring, The Pyre Music & Mobile Joystick Fix

- **Player Status Effects / Debuffs (8/8 Complete, `assets/sprites/Effects/Status/`, `scripts/entities/player.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/enemy.gd`, `scripts/entities/boss_hazard.gd`, `scripts/ui/cheat_menu.gd`)**:
  - Rebuilt/refined all 8 12×12 4-frame (`48×12`) status icons with crisp binary alpha (`slow`, `invert`, `burn`, `fragile`, `poison`, `root`, `bleed`, `weak`).
  - Added flat scalar status timers, staggered `0.5 s` non-lethal DoT ticks (floor `1 HP`), `cooldown_mult()` (`+25%` while weakened, wired in `weapon.gd`), halved regen during `bleed`, 1-charge `+35%` next-hit bonus on `fragile`, `0.35×` soft snare on `root`, `Walk` `speed_scale = 0.7`, popups, subtle tints, `clear_statuses()`, and a single reused overhead `AnimatedSprite2D` (`Vector2(0, -18)`, priority `root > invert > fragile > bleed > burn > poison > weak > slow`).
  - Wired elite/hazard debuff sources (`Elder_Stag`/`grasping_roots`, `Blood_Acolyte`/`Dread_Knight`/`Anubis_Guard`, `Scarab_Champion`, `Geode_Shell`/`Prism_Sentinel`, `Brimstone_Behemoth`/`Hellfire_Executioner`/`hell_pillar`; `Glacier_Brute` kept on `slow`).
  - Added **Player Status Effects / Debuffs (4 s Preview)** + **Clear All Debuffs** buttons to the Cheat Menu `[DEV] Debug` tab.
- **Audio & Credits (`audio/music/the_pyre.ogg`, `scripts/autoload/sfx.gd`, `tools/import_music.py`, `credits/credits.md`, `scripts/ui/settings_menu.gd`)**:
  - Encoded `Track 6.wav` → `audio/music/the_pyre.ogg` (`5.55 MB`, `libvorbis -q:a 4`, tail silence trimmed) and remapped `"Hell": "the_pyre"` (was `"dungeon"`).
  - Credited **SamPixelz** (`Background Music — 10 8 Bit Music Loops`) in `credits/credits.md` and the in-game Credits modal (`440 → 490 px`).
- **Evolved Weapon Icons, Projectiles & VFX (12/12 Complete, `scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `scripts/main.gd`, `scripts/entities/ground_pool.gd`)**:
  - Added dedicated evolved icons and projectile/VFX strips for **Blade Storm**, **Reaper's Edge**, **Thunderstorm** (dark-indigo border stripped), **Bloody Tear** (pinkish halo stripped, softened `slash_tint`, slower lash fps), **Blessed Font**, **Twin Fangs**, **Sacred Orb** (new base `Aether Orb` assets; stopped self-axis spin), **Arcane Torrent** (flipped `+X` + trail), **Seraph's Seal** (new base `Halo` assets + mid-run aura swap), and **Inferno** (updated base borderless `Icon_Fireball.png` + widened evo strip).
- **12th Weapon & 2 New Passives (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `scripts/autoload/game.gd`)**:
  - Added **Runestone → Prism Shatter** (`behavior: "ricochet"`, `Icon_Runestone*.png`, `Proj_Runestone*.png`, pooled world-space tapered `Line2D` ribbon trail, Lv6 `overcharge`, evo `prism_split`).
  - Added **Sun Dial** (`duration`: `+15%` duration/rank, paired with **Runestone → Prism Shatter**) and **Echo Ring** (`echo`: `+1` projectile/attack count at ranks 2 & 5, max `+2`, paired with **Javelin → Valkyrie Lance** so all 12 weapons have unique 1:1 evo pairings).
- **Base Runestone Rebalance, Shrink & Random Bounce (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`)**:
  - Lowered base **Runestone** stats (`damage: 18.0 → 13.0`, `cooldown: 1.55 → 1.75`, `pierce`/bounces `4 → 3`).
  - Shrunk base Runestone to `0.72×` scale (trail width `4.5 → 3.0`, `max_pts` `9 → 7`) and scaled `ricochet` hit radius by `scale.x` (`9.0 * scale.x`).
  - Added `ricochet_seek` flag (reset on pool reuse): base Runestone aims at the nearest enemy on launch then bounces in a **random direction** after hitting; evolved **Prism Shatter** (and its mini shards) continue seeking the nearest un-hit enemy within `260 px`.
- **Mobile Touch Joystick Fix (`scripts/ui/touch_joystick.gd`)**:
  - Fixed character slowdown when dragging closer to the floating joystick ring/center: once past `DEADZONE` (`6 px`), `output` is now normalized (`delta / dist`) for constant full movement speed while the visual thumb knob remains clamped inside `MAX_RADIUS`.


### 2026-12-21 — All 6 Biome Map Overhauls, Collision System, Javelin Evo & Boss Sprite Upgrades, Repo Slimming & Credits UI

- **Repo Size Reduction & Vercel CLI Workflow (`.gitignore`, Vercel CLI)**:
  - Diagnosed the ~624 MB folder size: `.git/` was **465.20 MB** due to committed `exports/Web/` builds (`index.wasm` + `index.pck`).
  - Installed Vercel CLI (`npm i -g vercel`) and updated `.gitignore` to ignore `exports/` (removing `!exports/Web/*.pck`) for direct `vercel --prod` deploys from `exports/Web/`.
  - After history cleanup with `git-filter-repo`, `.git/` dropped from **465.20 MB → 36.56 MB** (92% smaller).
- **Solid World Collision & Breakable Spacing (`scripts/world/ground.gd`, `scripts/entities/player.gd`)**:
  - Added per-chunk AABB collider tracking (`_chunk_colliders`), `is_blocked()`, and smooth circle-vs-AABB sliding resolution (`resolve_circle_collision()`) wired into `Player._physics_process()` so players cannot walk through fences, walls, water/lava/crystal pools, pillars, tents, igloos, or minecarts.
  - Added an `84 px` minimum spacing check across `main.breakables` inside `_spawn_chunk_breakable()` so breakables never stack on top of each other.
- **All 6 Biome Map Overhauls (`assets/sprites/Tiles/`, `assets/sprites/Props/`, `assets/sprites/Maps/`, `scripts/world/ground.gd`, `scripts/ui/live_title_backdrop.gd`)**:
  - **Grasslands (`Grass`)**: Rebuilt `Tiles_Grass_16px.png` (`64×32`), extracted 26 `grass_*.png` props (trees, bushes, flowers, mushrooms, rocks, sign, fences, cattails, ponds), added `barrel.png` breakable, and wired solid water pond + open-ended fence runs.
  - **Dungeon (`Dungeon`)**: Rebuilt `Tiles_Dungeon_16px.png` (`64×32`) as calm carved purple-slate flagstones; extracted 18 `dungeon_*.png` assets (connected horizontal/vertical stone walls + corner joints, torches, barred windows, pillars, well, breakable crate/barrel/brazier, sparse bones/skeleton/altar/slime puddle; excluded doors, chests, stairs, levers, spikes, keys, coins). Added rare, screen-sized (`450×240 px`) prebuilt rooms & broken halls on a jittered `4×4` chunk macro-grid (`950 px` minimum spacing so rooms never line up in rows).
  - **Scorched Sands (`Sand`)**: Rebuilt `Tiles_Sand_16px.png` (`64×32`), extracted 23 `sand_*.png` props + updated `sand_urn.png` breakable (excluded water, chests, stairs, coins); added sparse sandstone pillars/altars and rare nomad tent + campfire camps.
  - **Frozen Wastes (`Snow`)**: Rebuilt `Tiles_Snow_16px.png` (`64×32`), added `Snow_Cobble_Path_16px.png` (`16×16`) powering 16-mask snow-dusted cobblestone trails, extracted 23 frost assets (excluded water, chests, coins), updated `ice_crystal.png` + added `snow_crate.png` breakables, and wired rare igloo/tent + campfire camps and snow-capped walls/fences.
  - **The Pyre (`Hell`)**: Rebuilt `Tiles_Hell_16px.png` (`64×32`) with organic low-contrast charred basalt texture (removed repetitive dots/X-cracks after mockup inspection), added irregular rounded obsidian cobble `Hell_Stone_Path_16px.png` (`16×16`), extracted 21 volcanic props (lava pool/geyser/vent, lit/broken pillars, iron fence, charred trees, bones/demon skull, breakable brazier/barrel/cauldron; excluded doors, stairs, chests, gold piles, coins, cages, spikes).
  - **Crystal Caves (`CrystalCaves`)**: Switched from procedural cave dressing to clean `Tiles_CrystalCaves_16px.png` (`64×32`) + rounded indigo cobble `Crystal_Stone_Path_16px.png` (`16×16`), extracted 29 cavern assets (fences removed on request), wired glowing pools/fountains, amethyst pillars, minecarts, and breakable crystal cache/barrel/brazier.
  - **Backdrop & Map Select Previews**: Updated `LiveTitleBackdrop.BIOME_PROPS` + glow list across all 6 biomes, regenerated all 6 crisp `64×64` `assets/sprites/Maps/preview_*.png` thumbnails, and fixed thumbnail horizontal stretching in `scripts/ui/map_select.gd` (`STRETCH_KEEP_ASPECT_CENTERED`).
  - Captured real in-game `1366×768` verification screenshots (`temp/map_{Grass,Dungeon,Snow,Sand,Hell}.png`).
- **Javelin Sprites, Evo State & Dedicated Icons (`assets/sprites/Weapons/`, `scripts/weapons/weapon.gd`, `scripts/data/db.gd`, `scripts/core/sprite_lib.gd`, `scripts/ui/hud.gd`, `scripts/ui/levelup_menu.gd`, `scripts/main.gd`, `scripts/tools/weapon_mechanic_test.gd`)**:
  - Updated `Proj_Javelin.png` (base idle), `Proj_Javelin_Attack.png` (base attacking + evolved idle), and added `Proj_Javelin_Evo_Attack.png` (evolved **Valkyrie Lance** attacking only); adjusted rotation offset `135° → 45°`.
  - Updated `Icon_Javelin.png` and added dedicated `Icon_Javelin_Evo.png` (`WEAPON_EVO_ICON_FILES`) across HUD, level-up cards, and chest rewards.
  - Added evo idle/attack texture checks in `weapon_mechanic_test.gd`.
- **Boss Sprite Upgrades (`assets/sprites/Bosses/`)**:
  - **Sand Golem (`Boss_Sand_Golem.png`)**: Rebuilt (`512×240`, `64×60` 8×4) from new 4×3 reference sheet (exact `4.5×` native grid, 10-color sandstone + cyan core palette, custom 8f sandburst/dissolve Death).
  - **Giant Scorpion (`Boss_Giant_Scorpion.png`)**: Rebuilt (`512×240`, `64×60` 8×4) from purple + venom-green scorpion reference (attached tail on Attack F1, venom shatter 8f Death); restored original `Enemy_Scorpion.png` (`96×48` RGBA).
  - **Pharaoh Lich (`Boss_Pharaoh_Lich.png`)**: Updated Move, Attack, and Hit rows (`512×248`, `64×62` 8×4) from new 4×4 reference while preserving the original 8-frame Death row verbatim.
  - **Ancient Treant (`Boss_Treant.png`)**: Rebuilt (`512×240`, `64×60` 8×4) from new pixel-art reference (`42×43` native, shoulder mushrooms, emerald core, root-slam Attack, bark/leaf shatter 8f Death).
  - **Vampire Lord (`Boss_Vampire_Lord.png`)**: Rebuilt (`480×200`, `60×50` 8×4) from new 4×4 reference (edge fringe cleaned, twin crimson cast Attack, bat-mist + crown-on-ash 8f Death).
  - **The Wendigo (`Boss_Wendigo.png`)**: Rebuilt (`544×208`, `68×52` 8×4) from new 4×4 reference (prowling Move, wide icy claw-slash Attack, antlered skull + ice-shard 8f Death).
- **Settings Credits Button & Modal (`scripts/ui/settings_menu.gd`)**:
  - Added an understated flat dimmed `Credits` link tucked below **Back** in Settings opening a styled popup crediting all 5 third-party asset packs from `credits/credits.md`.


### 2026-12-19 — Codixel Boss Sprite Redos, Upward Card Animations & Borders, Unique Shrine Pick VFX, Spawn HP Fix

- **Codixel Boss Sprite Overhauls & Rename (`assets/sprites/Bosses/`, `scripts/data/db.gd`, `scripts/entities/boss.gd`, `TODO.md`)**:
  - **Cerberus (`assets/sprites/Bosses/the_pyre/Boss_Cerberus.png`)**: Rebuilt (`448×240`, `56×48` 8×5) from reference with grounded 4-phase diagonal walk, low-profile charge, localized Tri-Elemental mouth glow (`Attack`), aligned hit flash, and skeleton-dissolve death.
  - **The Wendigo (`assets/sprites/Bosses/frozen_wastes/Boss_Wendigo.png`)**: Rebuilt (`384×192`, `48×48` 8×4) in a high-contrast Glacial Frostbite snow-map palette with two independently striding legs, a ground-crouch → airborne twin-claw slash pounce (`Attack`), aligned hit flash, and frost-dissolve fallen-skull death.
  - **Sand Golem (renamed from `Stone_Golem`, `assets/sprites/Bosses/scorched_sands/Boss_Sand_Golem.png`)**: Renamed across `db.gd`, `boss.gd`, `TODO.md`, `GAMEDATA.md`, and `README.md`; rebuilt (`256×128`, native `32×32` 8×4 matching game texel density) as a 3/4 right-facing Scorched Sandstone colossus with striding walk, overhead double-fist ground smash, aligned hit flash, and crumble-to-sand-dune death.
  - Added a prioritized **Boss Sprite Redo Queue** in `TODO.md` after auditing all non-Crystal bosses.
- **Upward Card Spawn Animations, Distinct Borders & Auto-Fit Text (`scripts/ui/ui_kit.gd`, `scripts/ui/levelup_menu.gd`, `scripts/ui/forge_menu.gd`, `scripts/ui/shrine_menu.gd`)**:
  - Added pause-safe staggered upward card spawn animations (`UiKit.animate_menu_open`), full-card hover/focus lift & glow (`UiKit.bind_card_hover` with overlay button reparented onto the outer slot), and pick-confirm punch (`UiKit.animate_card_pick`) across **Level Up** (fan-up + reroll drop/respring), **Forge Anvil** (element-flashed forge rise), **Greed Obelisk** (gilded rise), and **Blood Altar** (heavy ritual rise + crimson tremor).
  - Added `accent_color` rim and `ornament_tint` filigree overlay to `UiKit.PatchPanel` so normal Level-Up cards, Evolution cards, Forge elemental/synergy cards, Greed Obelisk, and Blood Altar each have distinct borders while keeping identical `CARD_SIZE` dimensions and `28 px` gaps.
  - Added `UiKit.fit_card_text()` to measure real wrapped multi-line height and step down font size (floor `11 px`) so long descriptions never stretch cards taller; removed auto-focus on card 0 on open so unhovered cards stay uniform.
- **Unique Per-Shrine Card-Pick VFX (`scripts/core/fx.gd`, `scripts/main.gd`, `scripts/entities/world_shrine.gd`)**:
  - Removed the generic level-up-style expanding shockwave ring from shrine capture and shrine/forge close (keeping enemy knockback safety push on unpause) and replaced it with unique per-shrine bursts: **Greed** (`Fx.shrine_greed_burst` — gold pillar, spinning coin fountain & inward violet omen tendrils), **Blood** (`Fx.shrine_blood_burst` — rotating crimson hexagram, upward ritual slashes & rising droplets), and **Forge** (`Fx.shrine_forge_burst` — element-colored vertical anvil beam, bouncing sparks & inward-spiraling rune diamonds).
- **Player Spawn Full-HP Fix (`scripts/entities/player.gd`)**: Set `hp = max_hp` after `refresh_stats()` in `_ready()` so heroes with `max_hp > 100` (e.g., Knight or Vigor shop upgrades) spawn at full health instead of immediately displaying a damaged health bar.


### 2026-12-17 — The Pyre (6th Map), New Pyre & Dungeon Bosses, Web Teleport Lag Fix & Map Select Scrolling

- **Web (HTML5 / WebGL) Map Teleport Lag Fix (`scripts/main.gd`, `scripts/world/ground.gd`, `scripts/core/sprite_lib.gd`, `scripts/autoload/sfx.gd`, `scripts/entities/breakable_prop.gd`)**:
  - Unified Gauntlet ascension and Cheat Menu Map Teleport through `_begin_map_teleport()`, which incrementally prewarms the target biome's textures, tilesets, and enemy/boss `SpriteFrames` (~2.5 ms/frame budget) during the ascend beam, then spreads arena cleanup, `ground.setup()`, and the music switch across separate frames behind a brief `TransitionVeil` fade.
  - `Ground` now caches biome & trail `TileSet`s per biome (no more 4,608-pixel trail image regeneration per switch), shares one additive `CanvasItemMaterial` for all cave glows (WebGL batching), uses a flat `PackedByteArray` for cave clustering, and fills only the 4 viewport-covering chunks immediately while streaming the rest at up to 2 chunks/frame (4 ms budget).
  - `SpriteLib` caches missing texture paths as `null` (no repeated virtual-FS probes for absent emission PNGs) and adds `SpriteLib.texture()` / `is_texture_cached()`; all biome props, cave crystals/rocks/decals, and breakables now load through it.
  - `Sfx` caches loaded music streams (`_music_streams`) and adds `prewarm_music()` so 6+ MB OGG tracks are never re-loaded synchronously.
- **The Pyre — 6th Map & New Gauntlet Finale (`scripts/data/db.gd`, `scripts/world/ground.gd`, `scripts/entities/monolith.gd`, `scripts/ui/live_title_backdrop.gd`, `scripts/autoload/sfx.gd`, `scripts/ui/loc.gd`)**:
  - Added **The Pyre** (`Hell`) to `MAPS`, `MAP_ORDER`, and `GAUNTLET_SECTIONS` as **Section IV (Finale)** after Crystal Caves.
  - New assets: calm low-contrast volcanic ash tiles with sparse embers & 1 px magma hairlines (`Tiles_Hell_16px.png`), `preview_Hell.png`, gilded obsidian pillars (`hell_pillar.png`, `hell_pillar_broken.png`), `ash_urn.png` breakable, and `Monolith_Hell.png` with a fiery crimson-gold rotating flame-spike aura ring.
  - 6-section spawn table reusing `Imp`, `Skeleton`, `Flame_Skull`, `Magma_Slime`, `Bone_Hulk` plus 5 new mobs (`Ash_Hound`, `Cinder_Cultist`, `Hell_Fiend`, `Obsidian_Golem`, `Brimstone_Knight`) and 2 new elites (`Hellfire_Executioner`, `Brimstone_Behemoth`); `Flame_Skull` flyby swarm (`banner.flyby_flame_skulls`); music temporarily mapped to the dungeon track.
  - Boss schedule: **Cerberus → Buer → Demon Lord**.
- **Sunken Dungeon Cleanup**: Replaced the demon `Imp` with the new undead **`Crypt_Ghoul`** (fast hunched pale-green crypt swarmer) in Dungeon spawn pools and the title backdrop.
- **New & Redone Bosses (`scripts/entities/boss.gd`, `scripts/entities/boss_hazard.gd`, `scripts/entities/player.gd`, `assets/sprites/Bosses/*.png`)**:
  - **Dread Skull** (new Sunken Dungeon final boss, replaces Demon Lord there): floating skull that alternates between wide-open-jaw mouth fireball volleys (glowing charge flare + flame trail) and staggered waves of **skeletal hands** erupting from the ground (`bone_hand` hazard, damages + slows).
  - **Cerberus** (redone sprite: gaunt maned hound with 3 mastiff heads): **Tri-Elemental Volley** (readable Ember arc → Void beam stream → Heavy ground slam cadence) and **Gatekeeper Charge** (low crouch rush ending in a close-range paw slam when the player is far away; no shockwave rings).
  - **Buer** (new Pyre Boss 2, replaces Molten Colossus): lion head with 5 goat legs; **Omni-Directional Cartwheel** rolling along 72° star angles and bouncing off arena edges, and **Apothecary Spores** (control-inverting / slowing spore clouds + destructible, tethered **Healing Herb Bulbs** that heal Buer until broken). Added `Player.apply_invert()`.
  - **Demon Lord** (redone sprite: horned crimson demon with fire-trident; now Pyre-only finale, **Very Difficult**): 5–6 counter-rotating 14–18 fireball curtains with aimed snipe fans, alternating with staggered waves of 8–11 towering **Pillars of Fire** (`Effect_Fire_Pillar.png`, `fire_pillar` hazard) layered with a mid-wave fireball ring.
- **Map Select Horizontal Scrolling (`scripts/ui/map_select.gd`)**: Map cards now sit in a horizontal `ScrollContainer` with `<` / `>` buttons, mouse-wheel scrolling, Left/Right arrow selection, auto-scroll to the selected card, and a thin 5 px custom scrollbar; Gauntlet badges show Crystal Caves as `STAGE 3` and The Pyre as the Finale.
- **Docs**: Logged a full 18-boss difficulty audit (target: Boss 1 doable, Boss 2 moderate, Final very difficult) in `TODO.md` for a future rebalance pass.


### 2026-12-17 — Gauntlet Hunt Mode, Custom Biome Monoliths, Light-Lance Teleport & UI Redesign

- **Gauntlet Hunt Game Mode (`scripts/data/db.gd`, `scripts/autoload/game.gd`, `scripts/main.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/entities/boss.gd`, `scripts/world/ground.gd`, `scripts/ui/map_select.gd`, `scripts/ui/hud.gd`, `scripts/ui/loc.gd`)**:
  - Added **Gauntlet Hunt** alongside **Classic Survival** as a mode toggle on the Run Setup (`MapSelect`) screen, keeping Classic Survival (pick any map, defeat 3 timed bosses, continue in Endless) completely intact.
  - **Strict Sectioned Map Progression (`DB.GAUNTLET_SECTIONS`)**:
    - **Section I:** `Grass` ↔ `Dungeon` (strictly starts in one at random, then advances to the other).
    - **Section II:** `Snow` ↔ `Sand` (advances to one at random, then the other).
    - **Section III (Finale):** `CrystalCaves` (defeating `Crystal_Crab` wins the Gauntlet run).
  - **Sequential Monolith Objectives (`scripts/entities/monolith.gd`, `assets/sprites/Props/Monolith_*.png`)**:
    - Spawn 1 Monolith at a time (`1150–1500 px` away) with an off-screen directional pointer (hidden during boss fights).
    - Generated 5 unique `48×48` pixel-art biome Monolith sprites (`Monolith_Grass.png`, `Monolith_Dungeon.png`, `Monolith_Snow.png`, `Monolith_Sand.png`, `Monolith_CrystalCaves.png`).
    - Touching a Monolith spawns a **14-mob native horde** alongside the map's next boss and keeps the Monolith active with a **biome-specific energy ring** (emerald vine-spores, crimson gothic spikes, hexagonal frost crystal, golden sun rays, or counter-rotating amethyst rings) until the boss is defeated, when it shatters.
    - Per-stage Gauntlet scaling: Boss `HP ×(1 + 0.55 × stage)`, `DMG ×(1 + 0.18 × stage)`, and wave era floor `max(run_time/60, stage × 3.0)`.
    - Persisted Gauntlet records (`gauntlet_cleared`, `gauntlet_best_stage`, `gauntlet_best_time`) in `game.gd`.
- **Stepped Pixel-Art Light-Lance Spawn & Map Ascension (`scripts/entities/spawn_beam.gd`, `audio/sfx/crash_land.wav`, `scripts/autoload/sfx.gd`, `scripts/main.gd`, `scripts/ui/cheat_menu.gd`)**:
  - Every map entry (both **Classic Survival** and **Gauntlet Hunt**) plays a `~1.0s` downward stepped pixel-art light lance with spiraling ribbon & sparks that slams into the ground with a synthesized stone/gravel crunch (`crash_land.wav`), materializes the player, and immediately burns a permanent **ring of 16 Nordic runes + dots** (`BurnedGroundRune`) into the ground until the map is cleared.
  - Defeating a non-final Gauntlet map's 3rd boss flashes the player out in place (`0.12s`, camera stays completely stationary) and shoots an inverted stepped light lance straight upward (`0.62s`, clamped at feet `y <= 0`) before transitioning cleanly into the next map (clearing arena entities, healing 40% HP + 2.5s invuln, switching ground/spawner/music) and playing the downward arrival lance.
  - Added **Map Teleport (Light-Lance Transition)** dev buttons (`Next Map (Ascend)` + direct teleport to all 5 maps) to `cheat_menu.gd`.
- **Dark-Gothic UI Kit, Frameless Title Screen & Live In-Engine Backdrop (`assets/sprites/ui/*.png`, `scripts/ui/live_title_backdrop.gd`, `scripts/ui/title.gd`, `scripts/ui/map_select.gd`, `scripts/ui/ui_text.gd`, `scripts/autoload/sfx.gd`)**:
  - Forged 8 custom dark-gothic pixel-art UI nine-patch sprites (`frame_large.png`, blood-crimson `button_blue.png`, wrought-iron `button_dark.png`, `button_gray.png`, `ornament_frame_dark.png`, `ui_000.png`, `divider_a.png`, `flourish_light.png`) and tuned `UiText` to a cohesive Moonlit Obsidian, Wrought Iron, Tarnished Gold & Blood-Crimson palette.
  - Redesigned `title.gd` into a clean frameless left-aligned layout with tall-bookend `BIT SURVIVORS` lettering and text-only navigation (`PLAY`, `UPGRADES`, `CODEX`, `SETTINGS`, `QUIT`), moving Hero Selection (with visible pixel sprites & weapon hover tooltips) onto `map_select.gd`.
  - Built `LiveTitleBackdrop` (`live_title_backdrop.gd`) shared seamlessly across Title Screen and Map Select (`z_index = -10`): continuously pans the camera across Bit Survivors' real biome tilesets, props, custom Monoliths, and animated native mobs, auto-cycling across all 5 biomes on Title/Gauntlet and smoothly sweeping to the selected biome on Classic Map Select.
  - Lowered global SFX playback base volume by `-8.0 dB` in `sfx.gd`.
  - Standardized all project/doc/export branding back to **Bit Survivors** and removed unused `Title_Grimbyte.png`.


### 2026-12-15 — Bit Survivors Title Update, Phase 2 World Shrines, Core Icons, Codex & Bug Fixes

- **Title Branding & Emblem (`project.godot`, `export_presets.cfg`, `scripts/ui/loc.gd`, `scripts/ui/title.gd`, docs)**:
  - Standardized all project references to **Bit Survivors** (`config/name`, export presets/filenames, localization, scripts, `README.md`, `TODO.md`, `GAMEDATA.md`, `CHANGELOG.md`, `AGENTS.md`).
  - Tested `Lamano.ttf` and reverted back to `BoldPixels.otf`.
- **Phase 2: Risk / Reward World Shrines (`scripts/data/db.gd`, `scripts/entities/world_shrine.gd`, `scripts/ui/forge_menu.gd`, `scripts/ui/shrine_menu.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/main.gd`, `scripts/entities/enemy.gd`, `scripts/autoload/game.gd`, `scripts/ui/hud.gd`, `scripts/ui/cheat_menu.gd`, `scripts/ui/pause_menu.gd`, `scripts/ui/loc.gd`)**:
  - Added `SHRINES` data table (`blood_altar`, `greed_obelisk`, `forge_anvil`), periodic spawning every `105–135s` (max 1 active, skipped during bosses), 75s untouched despawn, far default spawn (`560–760 px`), spawn banner announcement, and gold off-screen directional pointer (`ALTAR` / `OBELISK` / `FORGE`) in `hud.gd`.
  - Updated shrines to **touch-to-activate** (`36 px` radius) instead of hold-to-capture, prewarmed textures via `SpriteLib.prewarm_shrines()`, and throttled/viewport-culled `_draw()` to eliminate spawn lag.
  - **Forge Anvil:** Spawns a fast swarm ring on touch and opens a 3-card **Forge Overlay** (`forge_menu.gd`) to pick/equip a Global Elemental Core (`DB.ELEMENTS`, max 2 slots, replaces oldest when full) with synergy previews.
  - **Greed Obelisk:** Opens a 3-card **Shrine Pact Overlay** (`shrine_menu.gd`) offering Gold, Weapon (`+2 Lv` / new `Lv 2`), or Passive (`+2 Ranks` / new `Rank 2`), each paired with a randomized hidden curse shown only as a large vague **Omen** (timed `-25%` Move Speed, timed `-35%` Might, timed `+30%` Enemy Speed, 3-Elite pack, 18-enemy Horde, or ~8% chance to awaken a Boss).
  - **Blood Altar:** Opens a 3-card **Blood Pact Overlay** (`shrine_menu.gd`) with **Permanent In-Run Blood Scars** (severity-matched, transparent exact costs, and hard safety floors/caps: `-8% Move Speed` [floor `85%`], `-20% Pickup Magnet` [floor `50%`], `-18% Max HP` [floor `40 HP`], `Enemies +12% Speed` [cap `1.36×`], `+15% Damage Taken` [cap `1.60×`], or weapon sacrifice when ≥ 2 weapons) in exchange for `+3–4 Lv` Weapons, `+3 Ranks` Items, `+25%` Might, or `+28% Might & +12% Crit`. Also added `Player.sacrifice_hp()` for immediate HP bar redraw + hurt feedback.
  - Added Phase 2 shrine spawn/clear buttons to `[DEV] Debug` in `cheat_menu.gd` and pause guards for `forge_menu` / `shrine_menu`.
- **Custom Elemental Core Icons & Shrine Sprites (`assets/sprites/Weapons/Icons/Icon_Core_*.png`, `assets/sprites/Props/Shrine_*.png`, `scripts/core/sprite_lib.gd`, `scripts/ui/hud.gd`, `scripts/ui/forge_menu.gd`)**:
  - Generated and imported 5 custom `48×48` swirling energy vortex icons (`Fire`, `Frost`, `Lightning`, `Poison`, `Void`) and replaced text badges on the HUD and Forge Overlay.
  - Generated and imported 3 custom `48×48` pixel-art shrine sprites (`Shrine_Blood_Altar.png`, `Shrine_Greed_Obelisk.png`, `Shrine_Forge_Anvil.png`) with dark outlines, rotating dual arcane rune rings, expanding pulse ripples, and rising ambient pixel motes.
- **Main-Menu Codex (Bestiary + Arsenal) (`scripts/ui/bestiary.gd`, `scripts/ui/loc.gd`)**:
  - Renamed the title-screen **Bestiary** button/overlay to **Codex** with two separated top-level sections:
    - **Bestiary:** `Enemies` and `Bosses` (discovery silhouettes, kill counts, stats).
    - **Arsenal:** `Weapons` (icons, descriptions, Evolutions + required passive, base DMG/CD), `Items` (passive icons, descriptions, rank values), and `Cores` (all 5 Global Elemental Cores + all 6 2-Core Synergies).
- **Bug Fixes & Regression Tests (`scripts/main.gd`, `scripts/weapons/weapon.gd`, `scripts/ui/bestiary.gd`, `scripts/autoload/game.gd`, `scripts/tools/ui_test.gd`, `TODO.md`)**:
  - Fixed shrine weapon upgrades not refreshing existing weapon nodes (e.g., Javelin count not increasing on Lv 5+ Greed upgrade) and initialized `weapon_start_time` / `weapon_damage` for shrine-granted weapons.
  - Added `_refresh_persistent_weapons()` when the `area` passive changes so Orbit orbs, Aura ring, and Javelins immediately resize.
  - Added `Weapon._exit_tree()` to kill active javelin tweens cleanly when sacrificed at a Blood Altar.
  - Fixed Codex Arsenal weapon stat keys (`dmg`/`cd` → `damage`/`cooldown`).
  - Added **Phase 5: In-Run Currency (Soul Shards / Essence)** to `TODO.md`.
  - Extended `--uitest` (**74 checks, 0 failures**, `UI_OK`) and `--smoketest` (`SMOKE_OK`) with Shrine, Forge Overlay, Javelin upgrade regression, Core/Shrine texture loading, and Codex checks.


### 2026-12-14 — Phase 1: Global Elemental Cores & Synergies, Custom Sprites, Dev Debug Tab & Flyby Speed

- **Global Elemental Cores & Synergies (`scripts/data/db.gd`, `scripts/autoload/game.gd`, `scripts/systems/status_system.gd`, `scripts/core/combat.gd`, `scripts/entities/enemy.gd`, `scripts/weapons/weapon.gd`, `scripts/core/fx.gd`)**:
  - Added **2 dedicated Global Elemental Core slots** (`DB.ELEMENT_CORE_MAX = 2`) separate from the 6 evolution passive slots, applying across all equipped weapons with a **30% per-hit proc chance** (`StatusSystem.PROC_CHANCE = 0.30`).
  - Implemented spatial payoffs for all 5 cores:
    - **Fire Core:** Ignites foes (Burn DoT) + burning enemies explode on death in a **68 px hollow ragged fire shockwave ring** (`FX_Elem_Fire_Ring.png`) that spreads Burn.
    - **Frost Core:** Chills (-30% speed) & flash-freezes non-elite foes (0.75s, 3s CD) with an animated ice-crystal overlay (`FX_Elem_Frost_Ice.png`) + light-blue tint; killing frosted foes shatters them into **4 piercing ice shards**.
    - **Lightning Core:** Shocks foes and chains a jagged glowing electric bolt (`Fx.chain_arc`) to +1 nearby enemy for 55% damage.
    - **Poison Core:** Applies stacking Poison (up to 3×, vivid green tint + steady green DoT numbers); killed poisoned foes burst into a **lingering Plague Cloud** (`FX_Elem_Poison_Cloud.png`, 3s, max 6 active).
    - **Void Core:** Marks foes (+15% damage taken) and spawns a snappy black-hole **Gravity Well** (`FX_Elem_Void_Well.png`, 64 px pull, 2.4s CD).
  - Implemented all **6 Elemental Synergies** (`SHATTER`, `COMBUST`, `MELT`, `SINGULARITY`, `BLIGHT`, `OVERLOAD`) with 0.75s reaction ICD and unique pixel-art burst sprites (`FX_Syn_*.png`).
- **HUD, Tooltips & Cheat/Dev Debug Separation (`scripts/ui/hud.gd`, `scripts/ui/ui_tooltip.gd`, `scripts/ui/cheat_menu.gd`, `scripts/entities/player.gd`, `scripts/entities/pickup.gd`)**:
  - Added the 2-slot **Elemental Core** badge row + active `* SYNERGY` pill under passives on the HUD with hover/tap tooltips.
  - Added a temporary **`[DEV] Debug`** tab in the Cheat Menu (separated from player cheats) for testing Global Cores & Synergy presets, plus a **No Pickups** toggle under Essential Cheats.
- **Flyby Swarm Speed (`scripts/main.gd`, `scripts/entities/enemy.gd`)**:
  - Increased `spawn_flyby_flock` / `make_flyby` swoop speed from `1.45×` to `2.25×` (lifetime `11.0s → 9.0s`).
- **Docs & Tests (`TODO.md`, `CHANGELOG.md`, `AGENTS.md`, `scripts/tools/weapon_mechanic_test.gd`)**:
  - Split `PROGRESS.md` into `CHANGELOG.md` + `TODO.md`, tightened `AGENTS.md` token-efficiency rules, and expanded `--weapontest` to **174 checks** (`WEAPON_OK`).


### 2026-12-09 — Endless Mode, Fullscreen/Camera Fixes, Snow Boss Reworks, Holy Water Tuning & Credits

- **Endless Mode (`scripts/autoload/game.gd`, `scripts/data/db.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/entities/boss.gd`, `scripts/main.gd`, `scripts/ui/end_screen.gd`, `scripts/ui/hud.gd`, `scripts/ui/loc.gd`)**:
  - Added **Continue (Endless)** to the Victory screen (banks victory gold once with delta-only banking on later defeat, heals 50% HP + 2s i-frames, displays `ENDLESS · LOOP N` chip below the HUD timer, and grants `1.5×` gold).
  - Added compounding overtime scaling in `DB.difficulty()` past 15:00 (`HP ×1.18^min`, `DMG ×1.08^min`, speed cap `1.45×`), 5-minute Endless loop escalation, looping bosses every `~3:00` (map bosses on Loop 1, all 15 bosses on Loop 2+; scaled `HP ×1.6^loop`, `DMG ×1.2^loop`, faster enrage / pre-enraged at Loop 2+), Triple Endless Chests, and persisted `best_endless_time` / `best_endless_loop`.
- **Raised weapon & passive caps + Cheat Menu updates (`scripts/data/db.gd`, `scripts/autoload/game.gd`, `scripts/main.gd`, `scripts/ui/cheat_menu.gd`, `scripts/ui/hud.gd`, `scripts/ui/ui_tooltip.gd`)**:
  - Set `DB.WEAPON_MAX = 50` and `DB.PASSIVE_MAX = 25` with safe post-Lv8 scaling (`+12%` dmg, `-3%` cd floored at `30%`, `+3%` area capped at `1.65×`, `+1` pierce/count every 5 ranks up to `+3`) and safe passive clamps (`cooldown >= 0.25×`, `crit <= 100%`).
  - Removed `/ 8` and `/ 5` limit labels from tooltips and Cheat Menu, displayed live evolved weapon levels in gold on the HUD bar, kept Cheat Menu `+1 Lv` / `+1 Rank` active up to the new caps, and made the Cheat Menu **Evolve** button directly grant (Lv 8) and evolve unowned weapons.
- **Fullscreen `expand` aspect, off-screen spawning & camera jitter fix (`project.godot`, `scripts/world/camera.gd`, `scripts/main.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/ui/settings_menu.gd`, `scripts/autoload/game.gd`)**:
  - Enabled fullscreen default (`window/size/mode=3`) and `window/stretch/aspect="expand"`, added a persisted **Display Mode (Windowed / Fullscreen)** switcher in Settings, added `Main.view_half()` / `Main.view_center()` so all wave/event/boss spawns stay off-screen on wide viewports, synced `PlayerCamera` to `CAMERA2D_PROCESS_PHYSICS`, and disabled `snap_2d_transforms_to_pixel` to eliminate player movement shake.
- **Snow boss reworks & Holy Water tuning (`scripts/entities/boss.gd`, `scripts/data/db.gd`, `scripts/tools/weapon_mechanic_test.gd`)**:
  - Reworked **Frost Wyrm** (`ice_breath`: sweeping twin-stream frost breath with lingering frost pools alternating with a glacial lunge + frost ring) and **Ice Queen** (`glacial_barrage`: 3-pattern rotation of Blizzard Ring + Cryo-Spiral, Ice Lance Fans + Glacial Shockwave, and Hailstorm X-Cross + Homing Ice Crystals).
  - Adjusted **Holy Water** cooldown `2.8s → 3.6s` and reduced slow (`0.72 → 0.82` at Lv 6; `0.62 → 0.75` for **Blessed Font**).
- **Asset credits (`credits/credits.md`, `credits/LICENSE_*.txt`)**: Added a dedicated `credits/` folder at the project root crediting all 5 asset packs (BoldPixels, Crystal Caves, Dark Ages UI v1.0, PVFX Foundry 1.2, Survivors Starter Kit v1.0) with copies of their license files.
- **Verification**: `--smoketest` → `SMOKE_OK`, `--weapontest` → `WEAPON_OK (138 checks)`, `--uitest` → `UI_OK (50 checks)`.

### 2026-12-08 — Crystal Caves Boss Schedule Alignment

- **Crystal Caves boss schedule (`scripts/data/db.gd`)**: Updated `MAP_BOSS_SCHEDULES["CrystalCaves"]` from `8:00 / 12:00 / 15:00` (`480s / 720s / 900s`) to `5:00 / 11:00 / 15:00` (`300s` Crystal Wyrm → `660s` Crystal Titan → `900s` Crystal Crab) to match the other maps, leaving boss stats unchanged.
- **Verification**: `--smoketest` → `SMOKE_OK` (exit `0`).

### 2026-12-07 — Mobile Cheat Menu Button, Touch Controls Polish & Title Screen Cleanup

- **On-screen HUD Cheat Menu button (`scripts/ui/hud.gd`, `scripts/main.gd`)**: Added a compact `UiKit`-styled `CHEAT` button directly below the top-right `||` Pause button so mobile/touch players can toggle the Cheat Menu in one tap without function keys. Guarded both the HUD button and `KEY_F4` against `game_over`, `won`, and `levelup_menu.visible`, with clean pause-state handoff when `pause_menu` is open.
- **TouchJoystick HUD button blocking (`scripts/ui/touch_joystick.gd`, `scripts/ui/hud.gd`)**: Added `blocked_controls` and `_is_over_blocked_control()` to `TouchJoystick` and registered `pause_btn` and `cheat_btn`, preventing taps on HUD buttons from triggering the floating virtual thumbstick.
- **Touch-friendly Cheat Menu (`scripts/ui/cheat_menu.gd`)**: Expanded the panel to `980×610` within the `1280×720` canvas stretch, simplified the header close button to `"Close"` (`116×42`), increased button heights (`40–42px`) across all tabs and rows for touch tapping, and set `scroll_deadzone = 8` on tab `ScrollContainer`s.
- **Title screen text cleanup (`scripts/ui/title.gd`, `scripts/ui/loc.gd`)**: Removed the subtitle below **BIT SURVIVOR** (`title.tagline`) and the outdated goal line below the controls hint (`title.goal`).
- **Verification**: `--smoketest` → `SMOKE_OK` (exit `0`), `--uitest` → `UI_OK (50 checks, 0 failures)` (exit `0`).

### 2026-12-06 — F4 Cheat Menu (+Events), F6 +1:00 skip, Weapon/Evo Reworks & GroundPool Optimization

- **F6 time-skip updated to +1:00 (`scripts/main.gd`, `scripts/ui/loc.gd`)**: Changed the `F6` hotkey and `debug_advance_time()` default from `120.0s` (+2:00) to `60.0s` (+1:00), updating the `TIME +1:00 (MM:SS)` toast and pause menu hotkey hint.
- **F4 Cheat / Debug Menu (`scripts/ui/cheat_menu.gd`, `scripts/main.gd`, `scripts/ui/pause_menu.gd`)**: Added a scrollable, pause-aware `CheatMenu` overlay toggled with `F4` (and dismissible with `F4` or `ESC`) styled with `UiKit` / `UiText`, organized into five tabs:
  - **Quick Actions**: All `F1`–`F8` debug actions (`+1:00` time skip, live God Mode toggle state, **Kill All Enemies**) plus **Level Up (+1)**, **Heal Full HP**, **+1000 Gold**, and **Magnet All Gems**.
  - **Weapons & Passives**: Every weapon from `DB.WEAPONS` with **Add / +1 Lv** and direct **Evolve** (auto-bumping to Lv 8 and granting its linked passive if needed), plus every passive from `DB.PASSIVES` with **Add / +1 Rank**.
  - **Bosses**: Every boss from `DB.BOSSES` across all maps to spawn on demand near the player.
  - **Enemies**: Every enemy type from `DB.ENEMIES` with **+1** and **+10** pack spawn buttons near the player.
  - **Events**: Trigger any universal/random event (Blood Moon, Pincer Ambush, Treasure Goblin, Healing Fountain, Elite Wave), any map's signature flyby flock (`DB.MAP_FLYBY_EVENTS`), or any map's timed events (`DB.events_for_map()`).
- **Knife & Magic Bolt rework (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `assets/sprites/Weapons/Projectiles/Proj_Magic_Bolt.png`)**:
  - **Knife (Ranger)**: Fires a straight 3-blade staggered line in the player's facing direction (`aim_dir`, no angular spread), removed Lv5 ricochet bounce (replaced with `+1 pierce, speed ×1.15`, and fixed `_bounce_edges()` to clamp around `player.global_position`); evo **Blade Storm** fires rapid 3-row parallel barrages (`-9/0/+9 px`).
  - **Magic Bolt (Wizard)**: Targets the nearest enemy, redrew `Proj_Magic_Bolt.png` (`64×16`, 4-frame glowing sapphire-blue pixel-art bolt), spawns in a randomized front zone (`16–26px` ahead, `±10px` lateral), uses smoothstep ease-in acceleration (`18% → 105%` over `0.36s`), and evo **Arcane Torrent** fires a continuous rapid overlapping single-bolt stream (`cd ×0.10`).
- **Holy Water ring rework & GroundPool performance (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/ground_pool.gd`, `scripts/core/combat.gd`, `scripts/main.gd`)**:
  - Replaced pool-size inflation with more flasks spread evenly in a circular ring around the player (`Lv1: 1 → Lv7: 4 → Evo Blessed Font: 7` pools at `205px` ring radius, stationary slow `62%`, faster tick `×0.55`).
  - Batch-rendered all pool flames via `draw_texture_rect_region()` in `GroundPool._draw()` (zero `AnimatedSprite2D` child nodes, semi-transparent small/medium `holy_flames` over a soft pale-blue disc), staggered pool tick/expiry timers, throttled breakable checks (every 4th tick), and capped pool damage numbers to 3 per tick (`Combat.hit(..., show_num)`).
- **Javelin, Whip, Fireball, Boomerang & Sacred Orb polish (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `scripts/core/fx.gd`)**:
  - **Javelin evo (`Valkyrie Lance`)**: Laser-speed swept dashes (`speed ×3.8`, `cd ×0.55`, `laser_dash` flag) with fading cyan/white `Line2D` laser beam trails.
  - **Whip**: Brightened base slash to crisp white (`Color(1.45, 1.45, 1.5)`), deepened **Bloody Tear** evo to vivid crimson (`Color(1.9, 0.06, 0.08)`), and staggered `both_sides` so it lashes forward first then cracks behind `0.16s` later with `flip_h` + `flip_v`.
  - **Fireball**: Burning trail now uses orange-red `demon_flames` (`Proj_Demon_Flames.png`); evo **Inferno** scales to a colossal `1.85×` fireball (`area ×1.75`, `85px` AoE) leaving a wider, longer-lasting fire trail.
  - **Boomerang evo (`Twin Fangs`)**: Extended outbound range to >2× base (`speed ×1.45`, `lifetime ×1.3`).
  - **Sacred Orb evo (`Guardian Angels`)**: Trimmed `area` multiplier (`1.4 → 1.05`) so evolved orbs stay compact.
- **Verification**: `--smoketest` → `SMOKE_OK`, `--weapontest` → `WEAPON_OK (138 checks)`, `--uitest` → `UI_OK (50 checks)`.

### 2026-12-05 — Holy Water rework, Whip/Axe/Orbs balance & visuals, Dungeon boss pacing, HUD/flyby fixes

- **Holy Water rework (`scripts/data/db.gd`, `scripts/main.gd`, `scripts/entities/ground_pool.gd`, `scripts/tools/weapon_mechanic_test.gd`)**: Replaced Lv6 `pool_creep` with **Sanctified Chill** (`slow: 0.72` — stationary pools slow enemies by 28%). Replaced the Deluge evolution with **Blessed Font** (`damage * 1.6`, `area * 1.55`, `interval * 0.5`, `duration - 2.0`, `slow: 0.62`, `blessed_font: 1`), rendering clean low-opacity consecrated ground rings with 3 subtle rim flames and gently pulling enemies inward.
- **Whip visual & lifesteal nerf (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/core/fx.gd`, `scripts/tools/weapon_mechanic_test.gd`)**: Added `tint` support to `Fx.play_strip()` so evolved Whip (**Bloody Tear**) slashes blood red (`Color(1.0, 0.16, 0.2, 1.0)`). Reduced Whip `lifesteal` from `0.08` to `0.02` (Lv6) / `0.03` (evolved) and capped healing per swing (`2.5 HP` Lv6 / `4.0 HP` evolved).
- **Axe & Orbs evolution fixes (`scripts/weapons/weapon.gd`)**: Scaled Axe projectile sprites by `stats["area"]` in `_fire_axes()` so **Reaper's Edge** visibly grows to match its hitbox; multiplied Sacred Orb hit radius by `stats["area"]` in `_orbit_tick()` so **Guardian Angels** hit with their larger size.
- **Dungeon boss schedule (`scripts/data/db.gd`)**: Moved Dungeon's boss schedule from `12:00 / 13:00 / 15:00` to `5:00` (`300s`, Vampire Lord) → `11:00` (`660s`, Reaper) → `15:00` (`900s`, Demon Lord) to match the other maps.
- **Flyby despawn & off-screen boss marker (`scripts/main.gd`, `scripts/entities/enemy.gd`, `scripts/ui/hud.gd`)**: Added `Main.is_in_camera_view()` so `flyby` enemies never despawn while still visible on screen; enlarged the off-screen boss indicator in `HUD.IndicatorOverlay` (`scale: 1.85`, larger label font).
- **Verification**: `--smoketest` → `weapon mechanics ok=true`, `--weapontest` → `WEAPON_OK (139 checks)`, `--enemytest` → `ENEMY_OK (283 checks)`.

### 2026-12-04 — Stone Golem lag fix & Pharaoh Lich, Crystal Titan, Crystal Crab boss upgrades

- **Stone Golem `seismic_slam` optimization (`scripts/entities/boss.gd`, `scripts/entities/boss_hazard.gd`)**: Throttled `BossHazard` telegraph/zone `queue_redraw()` to ~20 Hz (`0.05s` interval) and trimmed arc tessellation segments (`18`/`16`), added per-hazard `erupt_fx`/`erupt_sfx` flags, reduced slam telegraphs from `5–6` to `3–4` (slightly larger `27 px` radius) with staggered delays (`+0.06s` each) and throttled eruption poofs/SFX to eliminate frame spikes while keeping the multi-slam dodge feel.
- **Pharaoh Lich `tomb_curse` buff (`scripts/entities/boss.gd`)**: Upgraded to 2 staggered waves of faster, tighter-homing golden orbs (`7` total normal: 4+3; `10` total enraged: 5+5) alongside the `6–8` Mummy summon.
- **Crystal Titan `shatter_spires` upgrade (`scripts/entities/boss.gd`)**: Extended the cascading crystal spire line to `8–9` spires (`368–414 px`, reaching screen edge) flanked by `4–6` magenta crystal shards, alternating with a 4-way X-shaped cascading crystal barrage (`5–6` spires/arm, `320–384 px` reach, plus an expanding shockwave ring when enraged).
- **Crystal Crab `shell_spin` & attack sprite rework (`scripts/entities/boss.gd`, `assets/sprites/Bosses/Boss_Crystal_Crab.png`)**: Added a glowing charge ring + opening radial shard burst (`6–8` shards), increased spin volley density to `3–4` alternating cyan/magenta spiral arms at a tighter cadence (`0.21s` / `0.16s` enraged) with a glowing crystal vortex aura and an enraged 8-shard finish burst, and redrew all 4 Attack animation frames (Row 1) in `Boss_Crystal_Crab.png` with a crouched charge, tucked flared-crystal spin, peak cyan-white crystal nova, and wrap-around recoil.
- **Verification**: `--smoketest` → `SMOKE_OK`.

### 2026-12-04 — Vampire Lord Blood Nova & Bat Swarm upgrade

- **Stronger Blood Nova (`scripts/entities/boss.gd`, `scripts/data/db.gd`)**: Upgraded Vampire Lord's `blood_nova` signature attack using `DB.VAMPIRE_NOVA` tuning — after its invulnerable crimson mist vanish, it now unleashes a **2-ring staggered crimson orb wave** (`18` orbs/ring normal = `36` total, `24` orbs/ring enraged = `48` total, second ring angularly offset by half a step and faster) with camera shake and attack SFX.
- **Silent Bat Flyby Swarm (`scripts/main.gd`, `scripts/entities/boss.gd`)**: Extracted `Main.spawn_flyby_flock()` from `Main.spawn_event_flyby()` so Vampire Lord alternates its 2-ring Blood Nova with a dense **Bat flyby swarm** (`30` Bats normal, `36` enraged, `Enemy.make_flyby()` straight cross-arena swoop with automatic far-side despawn and `DB.MAX_ENEMIES` cap respect) fired silently with boss roar/attack SFX and no random-event HUD banner.
- **Verification**: `--smoketest` → `SMOKE_OK`, `--weapontest` → `WEAPON_OK (138 checks)`, `--enemytest` → `ENEMY_OK (283 checks)`, `--uitest` → `UI_OK (50 checks)`.

### 2026-12-04 — Unique signature attacks for all 15 bosses

- **Boss hazard system (`scripts/entities/boss_hazard.gd`, `scripts/entities/player.gd`)**: Added `BossHazard` supporting enemy orbs (with optional homing, edge ricochet, and landing pools), pulsing ground telegraphs, damaging/slowing hazard zones, and expanding shockwave rings, plus `Player.apply_slow()` for frost/root effects.
- **15 unique boss attacks (`scripts/data/db.gd`, `scripts/entities/boss.gd`)**: Added `State.SPECIAL` to `Boss` with a dedicated signature pattern for every boss (scaling up when enraged): Slime Slam (`Slime_King`), Grasping Roots (`Treant`), Venom Volley (`Sylvan_Hydra`), Blink Slash (`Reaper`), Hellfire Cross (`Demon_Lord`), Blood Nova (`Vampire_Lord`), Triple Pounce (`Wendigo`), Ice Breath (`Frost_Wyrm`), Glacial Barrage (`Ice_Queen`), Venom Lob (`Giant_Scorpion`), Seismic Slam (`Stone_Golem`), Tomb Curse (`Pharaoh_Lich`), Prism Ricochet (`Crystal_Wyrm`), Shatter Spires (`Crystal_Titan`), and Shell Spin (`Crystal_Crab`).
- **Verification**: `--weapontest` → `WEAPON_OK (138 checks)`, `--enemytest` → `ENEMY_OK (283 checks)`, `--uitest` → `UI_OK (50 checks)`, `--smoketest` → `SMOKE_OK`.

### 2026-12-03 — Random events (per-map Flyby Flocks, Pincer Ambush, Blood Moon) & off-screen enemy wrapping

- **Periodic random events (`scripts/data/db.gd`, `scripts/entities/enemy.gd`, `scripts/main.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/ui/loc.gd`)**:
  - Every `55–80s` (deferred during active boss fights), `EnemySpawner` rolls one of three random events:
	- **Per-map Flyby Flock (50%)**: Tightly bunched cluster charging straight across the screen (`1.45×` speed, no separation/wrapping, despawns off the far edge): **Bats** (Dungeon), **Crows** (Grass), **Frost Wolves** (Snow), **Jackal Raiders** (Sand), **Glow Bats** (Crystal Caves).
	- **Pincer Ambush (30%)**: Two parallel walls of `8` current-era enemies closing in from opposite sides.
	- **Blood Moon (20%)**: `18s` crimson world tint — `+18%` enemy speed, `15%` tighter wave cadence, and **2× XP & gold** drops.
- **Off-screen enemy wrapping (`scripts/main.gd`, `scripts/entities/enemy.gd`)**: Non-goblin enemies that fall `> 560 px` behind the player seamlessly wrap to the screen edge ahead of the player so slow mobs never clog `MAX_ENEMIES` and stall spawns.
- **Verification**: `--weapontest` → `WEAPON_OK (138 checks)`, `--enemytest` → `ENEMY_OK (283 checks; 300 enemies at 4.85 ms/tick, 420 at 5.81 ms/tick)`, `--uitest` → `UI_OK (50 checks)`, `--smoketest` → `SMOKE_OK`.

### 2026-12-03 — Holy Water Lv6 rework (Creeping Flames) & clump/Aura performance fixes

- **Holy Water Lv6 replaced (`scripts/data/db.gd`, `scripts/entities/projectile.gd`, `scripts/entities/ground_pool.gd`, `scripts/main.gd`)**: Removed the `splash_ignite` explosion on flask landing (no more bomb SFX/explosion FX/camera shake) and replaced it with **Creeping Flames** (`pool_creep`: `"Burning pools creep toward nearby foes"`), causing burning pools to slowly glide toward nearby enemies (`32 px/s`, `220 px` seek range) while they burn.
- **Clump & Aura performance pass (`scripts/core/spatial_grid.gd`, `scripts/entities/enemy.gd`, `scripts/entities/pickup.gd`, `scripts/core/damage_number.gd`, `scripts/main.gd`)**:
  - Reused `SpatialGrid` cell arrays with packed `int` keys, capped separation queries at `6` neighbors (`O(1)` inside dense clumps), and updated `nearest_into()` to scan only occupied buckets.
  - Kept pooled `Enemy`, `PickupEnt`, and `DamageNumber` nodes in-tree (`hide()` + disabled processing) with `O(1)` swap-and-pop removals, throttled normal/crit `DamageNumber` spawns to `8/frame`, and merged clustered XP gem drops (`<= 26 px`) on spawn.
- **Verification**: `--weapontest` → `WEAPON_OK (138 checks)`, `--enemytest` → `ENEMY_OK (283 checks)`, `--uitest` → `UI_OK (50 checks)`, `--smoketest` → `SMOKE_OK`.

### 2026-12-03 — Vampire Survivors–style game pacing pass

- **Player movement speed (`scripts/autoload/game.gd`, `scripts/entities/player.gd`)**: Lowered base player speed from `130` to `108` (~17% reduction). Percentage-based modifiers (`Move Speed` passive `+8%/rank`, Ranger `+10%`, `Swiftness` meta `+3%/rank`) remain proportional.
- **Enemy, elite & boss speeds (`scripts/data/db.gd`, `scripts/entities/boss.gd`)**:
  - Scaled all `DB.ENEMIES` (55 types), `DB.ELITES` (10 champions), and `DB.BOSSES` (15 bosses) base `spd` values down by ~20% so crowds march steadily instead of sprinting.
  - Lowered boss lunge multiplier from `4.5×` to `3.8×` (and boss knockback decay from `400` to `350`) so telegraphed lunges remain dodgeable at the calmer player speed.
- **Weapon projectile speeds, cadence & knockback (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `scripts/entities/projectile.gd`, `scripts/entities/enemy.gd`)**:
  - Relaxed projectile/dash speeds and matched lifetimes/arcs so range stays consistent: Knife `520 → 440` (`life 1.25s`), Axe `420 → 360` (softer gravity `880` & launch arc, `lob_return` `360`), Boomerang `460 → 390` (softer decel/return), Magic Bolt `330 → 285` (shards `260`), Fireball `380 → 325` (`life 1.85s`), Javelin `260 → 230` (`dash_t 0.90s`), Sacred Orb spin `2.4 → 2.05`.
  - Gently relaxed weapon cooldowns and tick intervals (~7–12%) across the roster, softened enemy knockback decay (`700 → 580`) for weightier shoves, and bumped enemy contact cooldown (`0.55s → 0.60s`).
- **Spawn pacing (`scripts/data/db.gd`)**: Kept early/mid intervals unchanged so slower walk-ins build a steady Vampire Survivors tide, and lightly eased `late_b` (`0.70s → 0.75s`, `5.33/s`) and `endgame` (`0.55s → 0.60s`, `8.33/s`) across all maps so late-game crowds don't saturate the 300-enemy cap prematurely.
- **Verification**: `--weapontest` → `WEAPON_OK (136 checks)`, `--enemytest` → `ENEMY_OK (283 checks)`, `--uitest` → `UI_OK (50 checks)`, `--smoketest` → `SMOKE_OK`.

### 2026-12-03 — Javelin weapon added & Fireball Lv4/Lv7 milestone swap

- **Fireball milestone rebalance (`scripts/data/db.gd`)**: Swapped **Explosive Impact** (`aoe: 60`) from Lv 6 to **Lv 4**, shifted `area ×1.3` to **Lv 6**, and pushed **Burning Trail** (`trail`) back from Lv 4 to **Lv 7**.
- **Javelin weapon ported from Survivors Clone (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`, `assets/sprites/Weapons/`)**:
  - Imported both 32×32 phase sprites (`Proj_Javelin.png` idle/follow and `Proj_Javelin_Attack.png` glowing cyan attack) and created a matching 16×16 pixel-art HUD/menu icon (`Icon_Javelin.png`).
  - Implemented persistent two-phase hover-and-dash behavior (`behavior: "javelin"`): hovers around the player in idle phase, then switches to its glowing attack phase to dash in straight piercing lines through `paths` on-screen targets before returning.
  - Balanced Lv 1–8 progression (`18 dmg`, `3.8s cd`, `260 speed`, `100 kb`; Lv2/Lv3/Lv7 `+1 dash`, Lv4 `speed ×1.2`, Lv5 `+1 javelin`, Lv6 `jav_burst` shockwave when changing targets, Lv8 `damage ×1.25`) + **Valkyrie Lance** evolution (Move Speed passive: `dmg ×1.4`, `+1 javelin`, `+2 dashes`, `speed ×1.25`).
  - Wired into HUD top-left loadout icons, hover tooltips (`Javelins`, `Dashes`, `Speed`, `Knockback`), and level-up cards.
- **Verification**: `--weapontest` → `WEAPON_OK (136 checks)`, `--uitest` → `UI_OK (50 checks)`, `--smoketest` → `SMOKE_OK`.

### 2026-12-03 — Aura rework (Holy Burst, compact sizing, layering) & rarer health drops

- **Aura Lv3 mechanic replaced (`scripts/data/db.gd`, `scripts/weapons/weapon.gd`)**: Removed the `pulse_kb` knockback shockwave and replaced it with **Holy Burst** (`holy_burst`: `"Unleashes periodic holy bursts"`), dealing `1.6×` Aura damage every `2.0s` to all foes (and breakables) inside the field with sparkle FX and holy chime SFX — no knockback, pairing cleanly with Lv5 slow and Sanctuary.
- **Compact Aura & 3-step growth cap (`scripts/data/db.gd`)**: Reduced Aura base `radius` from `52` to `38`, disabled generic `+6%/lvl` automatic area scaling for Aura in `DB.weapon_stats()` (and updated `DB.weapon_upgrade_desc()` and `DB.weapon_stat_lines()` accordingly), tuned its 3 area milestones (Lv2/Lv4/Lv8) from `×1.2` to `×1.12` (max 3 size growths across Lv1–8: `38 → 42.6 → 47.7 → 53.4 px`), and reduced Sanctuary's area multiplier from `×1.6` to `×1.25` (`66.7 px`).
- **Aura layering (`scripts/weapons/weapon.gd`, `scripts/world/ground.gd`)**: Set `Ground.z_index = -2` and `_aura_sprite.z_as_relative = false` with `_aura_sprite.z_index = -1`, ensuring the Aura renders strictly above ground/trail tiles and strictly beneath enemies (`z = 0`), pickups (`z = 1`), and the player/bosses/props (`z = 2`).
- **Rarer health pickups (`scripts/main.gd`)**: Lowered enemy drop rates for `heart` (`1.2% + 0.4%/Luck` → `0.4% + 0.12%/Luck`) and `meat` (`0.8% + 0.2%/Luck` → `0.2% + 0.06%/Luck`), and cut breakable-prop healing drops from `15%` to `6%` (70% heart / 30% meat).
- **Tests & docs (`scripts/tools/weapon_mechanic_test.gd`, `GAMEDATA.md`, `PROGRESS.md`)**: Updated `--weapontest` for `holy_burst`, the 3-step Aura growth cap, and z-layering; verified `--weapontest` (`WEAPON_OK`, 124 checks), `--uitest` (`UI_OK`, 46 checks), and `--smoketest` (`SMOKE_OK`).

### 2026-12-03 — Per-map F3 boss summon & repeatable F6 +2:00 time skip

- **Per-map F3 boss hotkey (`scripts/main.gd`)**: `F3` now pulls from `DB.boss_schedule_for_map(G.current_map_id())` instead of cycling all global `DB.BOSSES` keys, so each arena summons only its own scheduled bosses (and only advances the cycle when no boss is currently active).
- **Repeatable F6 +2:00 time skip (`scripts/main.gd`, `scripts/systems/enemy_spawner.gd`, `scripts/ui/loc.gd`)**: Replaced the F6 5s freeze hotkey with `debug_advance_time(120.0)` + `EnemySpawner.sync_to_time(G.run_time)`. Each press adds 2 minutes to `G.run_time`, shows a `TIME +2:00 (MM:SS)` toast, updates the current spawn era / carry-over elapsed time / wave & elite cadence / global difficulty scaling to match normal progression at that timestamp, fast-forwards past skipped one-shot events and mid-bosses, and keeps the map's final boss eligible when reaching 15:00+.
- **Docs (`GAMEDATA.md`, `PROGRESS.md`)**: Updated section 15 dev hotkeys table and progress log.

### 2026-12-01 — Custom animated Bat spritesheet, 32×32 golden Aura, VFX & UI polish

- **Biome world details & breakables (`ground.gd`, `breakable_prop.gd`,
  `assets/sprites/Props/`)**:
  - Added gently curving trails (`frequency = 0.0085`, `octaves = 1`) and
	subtle floor patches on a dedicated `_trail_layer` (`TileMapLayer`) using a
	16-tile rounded-edge autotile with alpha-feathered edges so paths blend
	smoothly over the ground without sharp corners.
  - Added 12 crisp pixel-art biome prop sprites and sparse Y-sorted placement
	(2–3 props per 24×24 chunk, minimum 88 px apart, never on trails): oak trees
	& bushes (Grass), stone pillars & boulders (Dungeon), snow pines & ice spires
	(Snow), cacti & sandstone obelisks (Sand).
  - Added sparse breakable props (0–1 per chunk: lantern posts, braziers, ice
	crystals, sand urns, crystal caches) that break on weapon hits to drop coins,
	heals, or rare pickups.
- **Orbit Orb sprite & icon (`Proj_Orbit_Orb.png`, `Icon_Orbit_Orb.png`,
  `Icons_All_16px.png`)**: Replaced the `64×16` (4 frames of `16×16`) orbiting
  orb spritesheet with a deeper-toned purple-violet runic orb design (dark
  indigo-purple sphere, muted lavender rim, top-left specular highlight, and
  shimmering white center rune), and updated `Icon_Orbit_Orb.png` plus the
  matching `orbit` cell in `Icons_All_16px.png`.
- **Gold runic Aura circle & level-up shockwave (`Proj_Aura.png`,
  `FX_Level_Up_Wave.png`, `scripts/data/db.gd`, `scripts/weapons/weapon.gd`,
  `scripts/core/fx.gd`, `scripts/main.gd`)**: Redrew `Proj_Aura.png` (`384×96`,
  4 frames of `96×96`) as a crisp pixel-art 4-band concentric golden runic
  magic circle with thinner rings (keeping the `#d4780e`–`#fffac3` gold
  palette) scaled to `DB.PROJ_SHEETS["aura"][1]`; added a dedicated `FX_Level_Up_Wave.png` (`256×64`, 4 frames of
  `64×64`) runic magic-circle spritesheet matching `FX_Level_Up.png`'s `#ffe25a`
  / `#ffffff` palette, and updated `Fx.shockwave()` on level-up to expand it to
  a tighter `100 px` radius while pushing nearby enemies back (`320` knockback).
- **Player i-frames reduced (`scripts/entities/player.gd`)**: Lowered post-hit
  invulnerability from `0.45s` to `0.18s` (with a tighter `0.10s` flicker cycle)
  so enemy swarms and bosses punish contact more decisively.
- **Dark blue Magic Missile & Holy Water blue flames**: Recolored
  `assets/sprites/Effects/pvfx/magic_missile.png` to a deep royal/cobalt blue
  palette; redrew `assets/sprites/Weapons/Projectiles/Proj_Holy_Water_Flames.png`
  (`96×24`, 6 frames of `16×24`) as bright, luminous 5-tone cyan/azure/blue
  pixel flames with varied shapes and floating sparks; updated `GroundPool`
  (`scripts/entities/ground_pool.gd`) to scatter flames organically with random
  sizes, speeds, and spacing inside the AoE (no floor circle).
- **Custom Bat spritesheet (`assets/sprites/Enemies/Enemy_Bat.png`)**: Built a
  full 96×48 (`6×3` grid of `16×16` cells) animated spritesheet from `bat.png`
  matching `DB.ENEMY_ANIMS` — 4-frame wing-flap `Move` cycle, 2-frame `Hit`
  (white flash + hurt recoil), and 6-frame `Death` (shrinking flash into
  purple/white poof burst).
- **32×32 Golden Aura (`assets/sprites/Weapons/Projectiles/Proj_Aura.png`)**:
  Replaced the old aura with a 4-frame `32×32` golden-amber radial sunburst
  (rotating outer rays, two counter-rotating dotted inner rings, soft radial
  center glow).
- **Whip slash (`assets/sprites/Weapons/Projectiles/Proj_Whip.png`)**: Replaced
  with an 8-frame `96×32` translucent white/silver hooked-crescent slash wave.
- **Selective `pvfx_foundry` VFX**: Kept `time_stop` (Clock), `vacuum_pull`
  (Magnet), `big_explosion` (Boss death), `fireball_flight`, and `magic_missile`
  with multi-row grid support in `SpriteLib.strip_frames()`.
- **Combat clarity & UI polish**: Added off-screen Boss/Chest edge arrows in
  `hud.gd`, per-weapon damage & DPS breakdown on `end_screen.gd`, persistent
  `SettingsScreen` (Music/SFX toggles & volume sliders, Screen Shake, Damage
  Numbers) on Title & Pause, 16 px crisp font sizing across descriptions/HUD,
  5-slice stretched blue button crest aligned with adjacent buttons, uniform
  hero-card heights when selecting Ranger, and fixed infinite-ground chunk
  streaming + culling in `ground.gd`.

### 2026-12-01 — Renamed to Bit Survivor; Icon_Might game icon

- Project folder renamed to `Bit Survivor`; `project.godot` `config/name` →
  "Bit Survivor".
- Every remaining reference updated: README, PROGRESS, GAMEDATA, AGENTS, the
  DB header comment, the title-screen logo (`loc.gd` `title.name` →
  "BIT SURVIVOR") and the export presets.
- Game icon set to `res://assets/sprites/Weapons/Icons/Icon_Might.png`
  (`config/icon`). The source art is 16×16, so Godot scales it for the window
  and executable icon.
- Windows/Linux export names are now `build/BitSurvivor.exe` and
  `build/BitSurvivor.x86_64`, product name "Bit Survivor".
- `config/name` determines the per-project user-data folder, so the existing
  `savegame.cfg` (best time, gold, shop ranks) was copied into the new
  "Bit Survivor" user-data folder; the old folder is left untouched as a
  backup.
- Verified headless: the renamed project imports and boots with no script
  errors after the move.

### 2026-12-01 — Per-map 8-bit soundtrack; no music before the map pick

- Replaced the single menu/run loop with five looping tracks from the
  **10 8 Bit Music Loops** pack (encoded to OGG by `tools/import_music.py`):
  `dungeon.ogg` (Dungeon, Track 1), `frozen_wastes.ogg` (Frozen Wastes,
  Track 2), `crystal_caves.ogg` (Crystal Caves, Track 3), `grasslands.ogg`
  (Grasslands, Track 4), `scorched_sands.ogg` (Scorched Sands, Track 5).
- New files: the five OGGs + import sidecars (~31 MB total, libvorbis q4,
  44.1 kHz stereo) and `tools/import_music.py`, which re-encodes the pack from
  its source folder with ffmpeg.
- `Sfx.MAP_MUSIC` / `Sfx.music_for_map()` map a map id to its track. The run
  starts with `G.current_map_id()`, so direct launches and headless tests
  fall back to the rolled biome's track (Grasslands as the last resort).
- Title and map-select screens now call `Sfx.stop_music()`: silence until the
  player commits to a map. Boss fights still swap to `boss.wav`, and return to
  the current map's track when the fight ends.
- `Sfx.music()` now loops both `AudioStreamWAV` and `AudioStreamOggVorbis`
  (`_enable_loop`).
- `main.wav` and its `MUSIC["main"]` entry are left in place but are no longer
  played by any screen.
- Verified: `-- --uitest` → **UI_OK**; `-- --smoketest` → **SMOKE_OK** (exit 0
  when run through `cmd`, PowerShell reports stderr as an error); a temporary
  load check confirmed all five tracks resolve, load as `AudioStreamOggVorbis`
  and loop (376.6 s each).

### 2026-11-30 — Blue-button crest verified on map select; uishot covers every screen

- `-- --uishot` now also captures the **map select** screen (shots 07–09:
  `mapselect`, `mapselect_hover`, `mapselect_press`) — the last screen whose
  blue button had never been pixel-checked.
- Verified against the crest fix (gold top bar on `button_blue.png` row 11 +
  `PatchButton.crest` stamp): START RUN line **236/236 px** continuous, crest
  centered above with clean background beside it, and **height parity** with
  the dark BACK button (tops and bottoms both on rows 564/616).
- Hover state verified pixel-exact: body ×(1.18, 1.16, 1.06) = (76,125,154),
  crest brightens with the same tint, BACK untouched, no vertical drop.
- Pressed state verified pixel-exact: 2 px drop, body ×0.8 = (51,86,122),
  crest drops and darkens with the patch, label flips to gold.
- Regression on the existing captures: title 226/226, pause 448/448,
  end-win 128/128 — all still framed with the crest above.
- Input-simulation notes baked into the uishot helpers: the OS cursor is
  parked in a screen corner before launch (a stale cursor poisoned the first
  normal shot with the hover tint); GUI mouse moves go through
  `Input.parse_input_event` (Viewport.push_input does not drive root-window
  GUI hover, and `Input.warp_mouse` no-ops when the window is unfocused);
  the pressed look is forced with `set_pressed_no_signal` so the run never
  actually starts.

### 2026-11-30 — Hover tooltips for weapons/passives, map-select crash fix, uniform map cards

**Hover tooltips (new)**
- New `scripts/ui/ui_tooltip.gd` (`UiTooltip`): a floating panel that follows
  the pointer and shows the item's **current level**, its **description** and
  its **live stat block**. It is clamped to the viewport and every part of it
  ignores mouse events, so it can never swallow the click meant for the icon.
- Wired into the **HUD loadout** (top-left weapon and passive rows): hovering
  a weapon icon shows `Lv 3 / 8`, the behaviour, the flavour text, the stats
  the weapon actually uses right now (damage, cooldown, area, count, pierce,
  radius, re-hit interval, …) and the **level milestones it has unlocked**
  (e.g. `Lv4: Strikes both sides at once`). Hovering a passive icon shows
  `Rank 2 / 5`, its description and what that rank is worth (`+24% damage`).
  Evolved weapons show the evolution name and its own stats.
- Wired into the **title screen** hero cards as well: hovering a hero's
  starter-weapon icon shows that weapon at Lv 1 with its stats.
- New DB helpers: `DB.weapon_stat_lines()` (live stat block),
  `DB.weapon_milestone_lines()` (unlocked mechanics),
  `DB.passive_value_text()` (what a rank is worth), `DB.BEHAVIOR_DESC`.

**Map-select crash (bug fix)**
- **Symptom:** picking a hero, entering the map screen and pressing ESC (or
  exiting the screen) crashed the game.
- **Root cause:** `change_scene_to_file()` detaches the current scene from
  the tree immediately. `MapSelectScreen._unhandled_key_input()` called
  `_go_back()` (the scene change) and *then* `get_viewport()
  .set_input_as_handled()` — by then `get_viewport()` returned **null**, so
  the script died with *"Cannot call method 'set_input_as_handled' on a null
  value"*.
- **Fix:** capture the viewport first and mark the event handled *before*
  changing the scene, with a null guard.

**Map card frame (bug fix)**
- **Symptom:** clicking a map whose description wrapped to more than two
  lines made the card frame resize — the cards changed height under the
  pointer and the text could spill out of the frame.
- **Root cause:** the description is an autowrap `Label`, and an autowrap
  label reports a minimum height that depends on the width it currently has.
  The card therefore had two different minimum heights depending on when the
  container measured it, so the frame grew and shrank between layout passes.
- **Fix:** the description now lives in a **fixed-height, clipped box** (3
  lines, `clip_text` + `max_lines_visible` + ellipsis) and every card is
  pinned to `CARD_SIZE = (218, 288)`. All five cards are now pixel-identical
  and never resize, whatever their description says.

**Regression test**
- New `scripts/tools/ui_test.gd` + `-- --uitest` flag (`UI_OK`, 46 checks):
  covers the title ↔ map-select round trip, the map-card geometry and the
  tooltip content, so both bugs and the tooltip stay fixed.

**Verification:** `-- --uitest` → **UI_OK** (46 checks), `-- --smoketest` →
**SMOKE_OK**, `-- --weapontest` → **WEAPON_OK** (118 checks), `-- --enemytest`
→ **ENEMY_OK** (84 checks, 4 consecutive runs). Screenshots of the tooltip,
the HUD and the map screen inspected.

### 2026-11-30 — Crystal Caves rock dressing + emission
- **tools/gen_crystal_assets.py**: added `build_rocks()` baking the 4 rock assets (cleft boulder, open geode, quartz scatter, riverstone pair) across all 8 rotations into `assets/sprites/rocks/` with matching `emission/` glow layers, plus `.import` sidecars so they load as textures.
- **scripts/world/ground.gd**: Crystal Caves now scatters rocks alongside crystals and decals. Each type rolls independently per tile with a neighbour-based cluster boost so they form veins/patches; per-instance scale jitter keeps each prop unique. Rocks render with a CanvasItemMaterial BLEND_MODE_ADD glow on top (like crystals). No collision/static body/navigation on any decoration; `_clear_chunk()` queue_free()s all spawned rocks/crystals/decals; TEXTURE_FILTER_NEAREST retained.
- **Y-sort depth (player behind/in front of props)**: decorations are added to `world` (Main's `y_sort_enabled` layer, the same parent as the player) and share the player's `z_index` (read from `Player.z_index` at setup). Both parts are required — Godot only interleaves y-sorted children within the **same z-index band**, so props at the default `z_index = 0` would always draw behind the player at `z_index = 2`. Result: a prop below the player draws over them, a prop above them draws behind.
- **Density reduced** after the first pass looked cluttered: crystal chance 0.012 → 0.005, rock 0.015 → 0.006, decal 0.024 → 0.012, cluster boost 3.0 → 2.0.
- Verification: `-- --smoketest` → SMOKE_OK, `-- --weapontest` → WEAPON_OK (118 checks), `-- --enemytest` → ENEMY_OK. Crystal Caves code path also exercised headless (chunks fill, no crash).

### 2026-11-29 — Spawn density rebalance: ~2× the enemies, cap 180 → 300

**Problem**: the first pass of the sectioned-spawn rework was too thin — the
late game felt empty and the run was too easy. Measured with a full
end-to-end run it showed only 34 enemies alive at minute 9 and 117 at
minute 14:30.

**What changed**
- **Spawn rates roughly doubled** per era (`interval × batch`):
  early 1.1 s × 3 (2.73/s), mid_a 1.0 × 3 (3.00/s), mid_b 0.9 × 3 (3.33/s),
  late_a 0.8 × 4 (5.00/s), late_b 0.7 × 4 (5.71/s), endgame 0.55 × 5
  (9.09/s) — previously 1.5 × 2 … 0.8 × 3 (1.33/s … 5.33/s).
- **`MAX_ENEMIES` 180 → 300** and `GEM_SOFT_CAP` stays 220. The cap was
  chosen from the measured cost curve (below), not by feel.
- Event counts scaled up (ring 12 → 18 bats, rush 16 → 22 zombies, …) and
  the post-final-boss pressure went from 3 enemies / 20 s to 5 / 15 s.
- **Per-era XP multipliers lowered** (×1 → ×4 became ×1 → ×2.5): with the
  higher enemy count the raw XP income no longer needs the old boost, and
  the player now levels into the later eras on schedule.

**How the cap was picked** (maxed late-game build, physics tick cost with the
tick rate at 1000 Hz so the engine cannot hide the work):

| Enemies | ms/tick | % of a 16.7 ms frame |
|---:|---:|---:|
| 180 | 2.4–2.9 | 14–17 % |
| 240 | 3.4–4.3 | 20–26 % |
| **300 (the new cap)** | **3.5–6.6** | **21–40 %** |
| 360 | 4.4–5.3 | 27–32 % |
| 420 (the old cap) | 5.8–6.2 | 35–37 % |

The per-enemy cost was roughly halved by the lag work, so the same 420
enemies that used to eat 64 % of the frame now cost ~37 %. 300 keeps a
comfortable margin for rendering, damage numbers and pickups.

**Measured result** (full run, god mode, starting weapon only, every level-up
taken as it comes):

| Time | Era | Enemies alive | Player level |
|---|---|---:|---:|
| 0:30 | early | 40 | 3 |
| 1:30 | early | 93 | 6 |
| 3:00 | mid_a | 47 | 10 |
| 4:30 | mid_a | 83 | 12 |
| 6:00 | mid_b | 108 | 15 |
| 9:00 | late_a | 142 | 23 |
| 10:00 | late_a | 115 | 29 |
| 12:00 | late_b | 142 | 37 |
| 13:30 | endgame | 167 | 44 |
| 14:00 | endgame | 176 | 47 |

The crowd ramps up through the run, peaks at ~176 (≈ 4 ms/tick, 24 % of the
frame) and never reaches the cap — the cap only bites for a player who is
already losing. A frozen-build stress run (every weapon maxed) fills the
field to the cap and still holds ~5–6.6 ms/tick.

**Verification**: `-- --enemytest` → **ENEMY_OK** (84 checks, prints the
capacity curve), `-- --smoketest` → **SMOKE_OK**, `-- --weapontest` →
**WEAPON_OK** (118 checks), `-- --uishot` → all 7 PNGs.

### 2026-11-29 — Sectioned spawn eras + lag fix: fewer, tougher enemies

**Problem**
- The late game spawned a **wall of weak mobs**: the timeline kept the **4 most
  recent wave lines active at once**, so minute 14 alone produced
  `8/0.65 + 7/0.70 + 6/0.75 + 5/0.80` ≈ **36 enemies/second**, capped at
  **420 simultaneous enemies**. Bat/Rat/Slime were still in the pool at minute
  13 next to Crystal Golems, so the field looked random and the frame rate
  collapsed.
- The roster was a per-minute grab bag (34 enemy types, 16 timeline lines),
  not an *era*: there was no point in the run where the game changed character.

**Profile (before the change, headless, ms per physics tick; 60 Hz budget = 16.7 ms)**

| Load | Before |
|---|---:|
| empty field | 0.98 ms |
| 100 enemies | 2.06 ms |
| 200 enemies | 4.25 ms |
| 300 enemies | 7.40 ms |
| **420 enemies (old cap)** | **10.64 ms (64 % of the frame, script side only)** |
| 420 enemies, separation disabled | 9.25 ms |
| 420 enemies + all weapons | 11.01 ms |
| 340 loose gems | +1.05 ms |

**Hot path**: every enemy ran `grid.query_circle()` *every* tick (≈ 9 cell
lookups + neighbour scans each) → 420 queries per tick, and the per-enemy cost
grew with crowd density (0.012 ms/enemy at 100 → 0.025 ms/enemy at 420).
Separation steering was only ~1.4 ms of that; the rest was the query plus the
per-enemy movement/sprite work. The weapons added ~0.5–2 ms (one grid query
per projectile / orb / aura tick), and the 36 spawns/s churned nodes
(spawn → death → drop → pickup) on top of it. Rendering (420 animated sprites,
hundreds of pickups) is not even visible in these numbers, so the real game
lagged harder than the table shows.

**Plan (as implemented)**

1. **Spawn eras instead of a per-minute grab bag** — `DB.SPAWN_SECTIONS`
   replaces `DB.TIMELINE`. Each era owns a roster, a spawn cadence, a tier
   multiplier and an elite cadence:

   | Era | Minutes | Roster | interval × batch | rate | hp × | dmg × | spd × | xp × | elite |
   |---|---|---|---|---:|---:|---:|---:|---:|---|
   | **early** | 0–3 | Bat, Rat, Slime, Skull, Shroom | 1.5 s × 2 | 1.33/s | 1.00 | 1.00 | 1.00 | 1.0 | every 75 s, hp ×8 |
   | **mid_a** | 3–5 | Zombie, Skeleton, Imp, Crab (+ carry Slime, Skull, Shroom for 60 s) | 1.35 s × 3 | 2.22/s | 1.10 | 1.05 | 1.00 | 1.4 | every 60 s, hp ×7 |
   | **mid_b** | 5–8 | Zombie, Skeleton, Ghost, Imp, Crab, Wisp | 1.2 s × 3 | 2.50/s | 1.20 | 1.10 | 1.00 | 1.8 | every 55 s, hp ×6 |
   | **late_a** | 8–10.5 | Mummy, Toad, Cactus, Mimic, Beetle, Biter_Plant | 1.05 s × 3 | 2.86/s | 1.30 | 1.15 | 1.02 | 2.5 | every 50 s, hp ×5 |
   | **late_b** | 10.5–13 | + Crystal_Golem, Magma_Slime | 0.9 s × 3 | 3.33/s | 1.40 | 1.20 | 1.03 | 3.5 | every 45 s, hp ×4.5 |
   | **endgame** | 13+ | Crystal_Golem, Magma_Slime, Mummy, Mimic, Biter_Plant, Beetle | 0.75 s × 4 | 5.33/s | 1.50 | 1.25 | 1.05 | 4.0 | every 35 s, hp ×4 |

   - The **weakest ids phase out**: Bat/Rat stop at minute 3, Slime/Skull/Shroom
	 at minute 5, every weak id is gone by minute 8. The late game is only
	 tough enemies; the endgame only the strongest.
   - **Returning ids scale up**: the tier multipliers stack on the existing
	 global curve (`DB.difficulty()`), so a Mummy seen in `late_a` and again in
	 `endgame` comes back with more HP/damage/speed. Carry-over ids (the
	 previous era's leftovers during the first 60 s of `mid_a`) are spawned
	 with the **new** era's multipliers.
   - Spawn rate target: **1.33/s → 5.33/s** (the old stacked timeline reached
	 36/s). The interval also tightens by up to 15 % inside an era so the
	 pressure keeps rising. *(These rates were doubled again in the
	 "Spawn density rebalance" entry above — 1.33/s turned out to be too
	 thin.)*
   - **XP per kill scales with the era** (×1 → ×4): with ~10× fewer enemies
	 the raw XP income would collapse and the level-up curve would stall, so
	 every later era pays out more per kill. *(Later lowered to ×2.5 once the
	 enemy count went back up.)*

2. **Vampire-Survivors-style waves** — one wave line per era (the 4-line
   stacking is gone); each wave enters from **one side of the screen**, spread
   along an arc just outside the view edge (so the walk-in stays short).
   Elites are drawn from the current era's roster (with the era's elite
   multipliers), and the post-final-boss pressure uses the strongest ids only.

3. **Lag budget**
   - `MAX_ENEMIES` 420 → **180**, `GEM_SOFT_CAP` 340 → **220**.
   - Separation steering is refreshed at ~8 Hz (staggered per enemy, 3 Hz for
	 enemies far off-screen) instead of every tick; the steering vector is
	 reused between refreshes, so the crowd still spreads out.
   - Grid queries reuse buffers instead of allocating an `Array` per query
	 per frame (projectiles, weapons, lightning, bomb, nearest-target lookups).

4. **Events re-tiered** so an event never introduces a mob from another era
   (ring/rush/swarm ids and counts follow the roster; elite waves use the
   current era's roster and elite multipliers).

**Profile (after the change)**

| Load | Before | After | Δ |
|---|---:|---:|---:|
| 100 enemies | 2.06 ms | 1.16 ms | −44 % |
| 200 enemies | 4.25 ms | 2.61 ms | −39 % |
| 300 enemies | 7.40 ms | 3.53 ms | −52 % |
| 420 enemies | 10.64 ms | 5.78 ms | −46 % |
| 420 enemies + all weapons | 11.01 ms | 5.39 ms | −51 % |
| live late-game wave | 3.52 ms | 1.42 ms | −60 % |
| **cap at the time (180 enemies) + all weapons** | — | **≈ 2.4 ms/tick** | vs 10.6 ms before |

*(The cap was raised from 180 to 300 afterwards — see the "Spawn density
rebalance" entry above.)* The crowd that a real run actually reaches
peaks at ~176 enemies (≈ 4 ms/tick, 24 % of the frame), so the cap only
matters for a player who is already losing.

**Verification**
- New `scripts/tools/enemy_spawn_test.gd` — `-- --enemytest` → **ENEMY_OK**
  (84 checks): every era only spawns ids from its own roster, no weak id after
  minute 8, returning ids scale up, the XP multipliers never drop, the rate
  stays inside the per-era target, the count never passes the cap, and the
  physics tick stays under 10 ms with a full field. The test also prints the
  **capacity curve** (120/180/240/300/360/420 enemies) so a regression in the
  per-enemy cost shows up as a number, not as a vague "it feels laggy".
- `-- --smoketest` → **SMOKE_OK**; `-- --weapontest` → **WEAPON_OK** (118 checks).
- `-- --uishot` still writes all 7 PNGs to `%TEMP%\ui_shots`.
- **End-to-end density run** (temporary harness, god mode, starting weapon
  only, every level-up taken as it comes, player walking a circle): the field
  now ramps up instead of staying nearly empty, and the rosters read exactly
  as designed:

  | Time | Era | Enemies alive | Player level | Roster on screen |
  |---|---|---:|---:|---|
  | 0:30 | early | 40 | 3 | Slime, Shroom, Skull, Rat, Bat |
  | 1:30 | early | 93 | 6 | Slime, Shroom, Skull, Bat |
  | 3:00 | mid_a | 47 | 10 | Shroom, Slime, Bat, Rat, Skull |
  | 4:30 | mid_a | 83 | 12 | Zombie, Crab, Imp, Skeleton |
  | 6:00 | mid_b | 108 | 15 | Imp, Zombie, Crab, Ghost, Wisp |
  | 9:00 | late_a | 142 | 23 | Mummy, Cactus, Biter_Plant, Beetle, Mimic, Toad |
  | 10:00 | late_a | 115 | 29 | Beetle, Biter_Plant, Cactus, Mummy, Toad |
  | 12:00 | late_b | 142 | 37 | Magma_Slime, Crystal_Golem, Mummy, Cactus, Beetle |
  | 13:30 | endgame | 167 | 44 | Magma_Slime, Crystal_Golem, Biter_Plant, Beetle |
  | 14:00 | endgame | 176 | 47 | Crystal_Golem, Magma_Slime, Beetle, Mummy |

  No weak id appears after minute 5, the late game is made of tough enemies
  only, and the peak crowd (176) stays well under the 300 cap.

### 2026-11-29 — Enemy movement slowed to Vampire Survivors-style pacing

**Root cause**: base enemy speeds in `DB.ENEMIES` (34–112 px/s) plus a
difficulty speed multiplier growing to 1.32× made enemies close the gap too
quickly, leaving the player little breathing room.

**Changes**
- Scaled every enemy/boss base `spd` down by ~30% (×0.7): bats now ~52 px/s,
  crows ~78 px/s, golems ~22–32 px/s.
- Flattened the difficulty speed curve: `minf(1.2, 1.0 + 0.008 * minute)`
  instead of `minf(1.32, 1.0 + 0.012 * minute)`, so late-game speed pressure
  builds more gradually and caps lower.

**Verification**: smoke test still prints `SMOKE_OK`, exit 0.

### 2026-11-29 — Weapon level mechanics actually fire (bug fix)

**Root causes**
- `Weapon.lvl` was only ever assigned in `setup()`. `Main.apply_choice()` bumped
  `G.weapons[id]` and then called `refresh()`, which rebuilt the stats from the
  **stale** `lvl` — so a weapon never actually changed level in gameplay and
  **no** level-specific mechanic (both_sides, chain, ricochet, split, trail,
  nova, pulse_kb, slow, lob_return, splash_ignite, lifesteal, aoe) could ever
  reach `weapon.stats`. `refresh()` now re-reads the level from `G.weapons`
  (the run state is the single source of truth) and `apply_choice()` also
  pushes the new level into the node.
- `DB.weapon_upgrade_desc()` looked the milestone up with
  `w["levels"].has(str(to_lvl))`, but the `levels` tables use **integer** keys
  (`4: {...}`), so the lookup never matched and every level-up card fell back
  to the generic stat text. The lookup now accepts either key type.
- The Aura's Holy Pulse pushed foes with `stats["knockback"] * 2.5`, but the
  aura's knockback stat is **0** (it deals no knockback damage), so the pulse
  shoved nothing. It now uses its own shove value.
- Whip lifesteal healed a flat 2 HP on an 8% roll instead of a share of the
  damage dealt. It now heals `damage_dealt × lifesteal` on every hit.
- `Projectile.setup_proj()` did not reset `ricochet` / `lob_return` / `trail` /
  `weapon`. Since projectiles are pooled and reused across weapons, a recycled
  projectile kept the previous weapon's mechanic (a knife's ricochet on a
  fireball, a stale `weapon` reading another weapon's stats).

**Cards**
- Level-up cards now spell out the mechanic in words (e.g. *"Damage +18%,
  cooldown -5%, area +6%, Strikes both sides at once"*), including the
  percentage for slow/lifesteal and the pixel radius for explosions.
- Non-flag milestones get readable labels too: *"Attack area ×1.3, Re-hit
  interval ×0.75"* for the Boomerang's Lv6, *"Tick interval ×0.85"* for the
  Aura's Lv6, *"Orb radius ×1.2"* for the Sacred Orb's Lv5.
- Whip `whip_sides()` was extracted so the two-way lash is directly testable.

**Verification**
- New `scripts/tools/weapon_mechanic_test.gd` — a live-run harness that checks
  all 10 weapons on three layers: the flag reaches `DB.weapon_stats()` at the
  stated level (and not one level earlier), the live weapon node reports the
  same level, the card names the mechanic, and the mechanic **actually fires**
  in gameplay (whip slashes both sides, lightning chains, the axe explodes,
  the bolt splits, the fireball leaves a trail, ...).
- Run it with `godot --headless --path . -- --weapontest` → `WEAPON_OK`.
  The smoke test runs it too, so a regression fails the smoke test.
  **Verified: 118 checks pass, smoke test still prints SMOKE_OK, exit 0.**

### 2026-11-29 — Dedicated item icons, whip-crack sheet, smoke-test flake fixed

**Item icons (bug fix)**
- `DB.passive_icon_index()` returned 0–9 (row 0 = weapon art) instead of 10–19
  (row 1 = passive art), so every passive drew the weapon icon from the same
  column. It now offsets by the weapon row length.
- Added explicit id → file maps (`DB.WEAPON_ICON_FILES` / `DB.PASSIVE_ICON_FILES`)
  pointing at dedicated 16×16 PNGs in `assets/sprites/Weapons/Icons/`, plus
  `SpriteLib.icon_texture()` / `weapon_icon()` / `passive_icon()` helpers.
- HUD, level-up menu, shop and title screen now render the dedicated PNGs with
  `TEXTURE_FILTER_NEAREST`. All 20 icons verified pixel-identical to their
  `Icons_All_16px.png` atlas cell.

**Whip visual**
- Replaced the whip projectile art with a whip-crack sheet (768×40, 8×96×40);
  `PROJ_SHEETS["whip"]` now runs at 30 fps (267 ms total).
- `Fx.play_strip()` gained a `pivot_offset` parameter so the whip can be
  anchored at the player: handle sits on the body and the arc sweeps outward
  symmetrically (offset ±43, −2).
- **Whip now attacks where the player is facing**: `_fire_whip()` derives its
  slash side from `player.aim_dir.x` instead of the auto-alternating
  `_whip_side`. The whip rect and the sheet's `flip_h` pivot both follow the
  aim direction (right by default when aiming straight up/down). The
  `_whip_side` member was removed.

**Smoke-test flake (real bug, unrelated to the art work)**
- The boss-damage check in `--smoketest` was flaky (~50% failure). Root cause:
  the `clock` pickup collected in the pickups phase calls `freeze_all(5.0)`, and
  `Weapon._physics_process` returns early while frozen — so no weapon fired and
  the check reported `weapon_dmg=false` → `[smoke] FAIL` → **exit 1**.
- Fix: `Main.clear_freeze()` added; the smoke test clears the freeze before
  measuring weapon damage, and the wait is now condition-based (waits for the
  boss HP to actually drop) instead of a fixed 60-physics-frame count, which
  was also frame-rate dependent.
- **Verified: 8/8 consecutive `--smoketest` runs print `SMOKE_OK` and exit 0.**
  `--uishot` still writes all 7 PNGs to `%TEMP%\ui_shots` and exits 0.

**Level-up upgrade descriptions (bug fix)**
- `choice_desc()` returned the weapon's base flavor text (e.g. "Quick blades fly
  at the nearest foe.") for weapon upgrades, so the card never said what the
  level-up actually did — upgrades felt invisible, especially on levels with no
  explicit `levels` bonus (only the subtle +18% dmg / -5% cd / +6% area base
  scaling). Whip, knife and magic bolt were the most noticeable, but the issue
  affected every weapon.
- Added `DB.weapon_upgrade_desc(id, from_lvl)` which describes the benefit of
  upgrading to the next level (base scaling plus the explicit `levels` bonus,
  e.g. "Damage +18%, cooldown -5%, area +6%, Count +1"). `choice_desc()` now
  returns that for `"weapon"` kind; `"new_weapon"` still shows the base flavor
  text. All 10 weapons now communicate their upgrade benefit on the card.

**Exciting weapon upgrades (level 2–8 rework)**
- `weapon_stats()` now supports `flags` inside `levels`, so new mechanics can be
  granted by level-ups (previously only evolutions could grant flags).
- Added `DB.FLAG_DESC` — human-readable text for each behaviour flag, used by
  `weapon_upgrade_desc()` so level-up cards explain what a new mechanic does.
- **Whip**: Lv2 wider arc (area ×1.2) · Lv4 **Two-Way Lash** (slashes both
  sides at once, on top of the aim-direction change) · Lv5 area ×1.3 · Lv6
  **lifesteal** · Lv7 area ×1.3.
- **Lightning**: Lv4 **Double Strike** (every bolt hits twice) · Lv5 **Chain
  Lightning** (arcs to a 2nd nearby foe for 70% damage) · Lv6 +1 bolt · Lv8 +1
  bolt.
- **Aura**: Lv2 area ×1.2 · Lv3 **Holy Pulse** (2s shockwave that knocks foes
  back) · Lv4 area ×1.2 · Lv5 **Holy Ground** (slows foes inside by 30%) ·
  Lv6 faster ticks · Lv8 area ×1.2.
- **Sacred Orb**: Lv2/4/6/8 +1 orb · Lv5 **Wider Halo** (orbit radius ×1.2) ·
  Lv7 **Nova Pulse** (every 2.5s each orb bursts outward for 60% orb damage).
- **Knife**: Lv3 +1 blade (wider cone) · Lv5 **Ricochet** (blades bounce off the
  arena edges once) · Lv7 +2 blades.
- **Axe**: Lv3 +1 axe · Lv5 **Boomerang Return** (axes steer back to you after
  the apex for a second hit) · Lv6 **Explosive Impact** (60px blast on contact) ·
  Lv8 area ×1.4 + 2 pierce.
- **Holy Water**: Lv3 +1 flask · Lv5 **Longer Burn** (+1.5s pool duration) ·
  Lv6 **Splash Ignition** (burst scorches the impact point before the pool
  forms) · Lv7 area ×1.35.
- **Boomerang**: Lv3/5/8 +1 boomerang · Lv6 **Spiral Throw** (wider hit arc,
  re-hits 25% faster so it connects on both passes). Also made every
  projectile scale its hit radius with the owning weapon's `area`, so area
  upgrades now visibly widen projectiles.
- **Magic Bolt**: Lv2/4/8 +1 bolt · Lv5 **Split Bolt** (breaks into 2 seeking
  shards for 45% damage on the first hit) · Lv6 +1 pierce.
- **Fireball**: Lv3 +1 fireball · Lv4 **Burning Trail** (short fire patches
  along its flight path) · Lv5 +1 pierce · Lv6 **Firebomb** (60px blast on
  impact) · Lv7 area ×1.3.
- New behaviour flags added to `weapon.gd` / `projectile.gd`: `ricochet`,
  `lob_return`, `double_strike`, `chain`, `both_sides`, `split`, `nova`,
  `pulse_kb`, `trail`, `splash_ignite`. `aoe` and `slow` are now grantable by
  level-ups too. Trail patches use pooled-style `GroundPool` (self-freeing).
- Added `Enemy.apply_knockback()` / `Boss.apply_knockback()` so the aura's Holy
  Pulse shoves foes without dealing 0 damage or flashing them white.

> Note: Godot still prints `ObjectDB instances were leaked` / `resources still
> in use` warnings at exit in headless runs. These are pre-existing (present
> before this session), do not affect the exit code, and are not caused by the
> icon or whip changes.

### 2026-11-28 — Rename, balance pass, meta shop, events, localization

**Rename**
- Project renamed to **Bit Survivor**: `project.godot` config/name,
  title screen logo, PROGRESS.md, AGENTS.md, DB header. Folder/scene paths kept.

**Balance pass (from playtest review)**
- Spawn timeline re-paced: early minutes thinned out (minute 0 rate 1.25→1.11/s),
  minute-5 surge cut from ~12.4/s to ~11.4/s effective, smoother ramp after;
  late game keeps pressure (minute 14 ~35.7/s effective, capped by MAX_ENEMIES).
- Global difficulty: HP scaling 0.55/min → 0.50/min (after-10 spike 0.6 → 0.55),
  damage scaling 0.07/min → 0.06/min, speed cap 1.35 → 1.32. Minute-15 trash HP
  multiplier drops from ~12.25× to ~11.25×.
- Event density trimmed: rings 16→14/20→18, rushes 30→26/24→22, swarms 40→36/44→40.
- Bosses: per-boss enrage thresholds added (Slime King 120s … Reaper 75s,
  Vampire Lord 95s; was a flat 150s for everyone); Demon Lord HP 4400→4800,
  Vampire Lord 7500→9000 so the finale lasts.
- Weapons: Knife cooldown 0.9→0.85; Lightning damage 30→34, cooldown 2.2→2.0;
  Holy Water tick damage 7→8; Aura tick damage 6→6.5; Boomerang damage 15→13
  (hits everything twice per throw).

**Meta-progression shop**
- New shop screen (UPGRADES button on the title screen): `total_gold` buys
  6 permanent upgrades × 5 ranks with escalating costs (DB.META_UPGRADES).
- Effects wired into `G.recalc_stats()` (Vigor/Power/Plating/Swiftness) and
  `G.new_run()` (Greed starting gold, Mastery starting weapon level).
- Purchases persist in the save file (`meta/upgrades`), `meta_changed` signal
  refreshes the shop live.

**New events & secret pickups**
- Treasure goblin event (4:45 and 13:30): gold Mimic that flees, harmless,
  escapes after 25s; killing it showers coins + 2 coin bags.
- Healing fountain event (5:30): one-use static pickup, heals 60% max HP,
  dries up after 45s.
- Elite wave event (12:30): 4 elites of the current minute's pool close in.
- Secret pickups as rare enemy drops (Luck-scaled): Golden Idol (+150 gold),
  Cursed Skull (50%: +300 gold / 50%: −20 HP).
- Smoke test hardening (found while verifying): fixed frame-count waits were
  flaky in headless (high FPS) and a queued level-up pausing the tree could
  freeze boss death animations and deadlock the win path. Waits are now
  condition-based (boss released / won / game over), level-up drains run
  before and during boss phases, god mode covers the exercise phases, and a
  meta-shop buy round-trip is verified (state restored afterwards so smoke
  runs never leave a purchase in the real save).

**Localization-ready strings**
- New `scripts/ui/loc.gd` (`L` class): single string table + `L.t()` / `L.f()`.
- All fixed UI strings (title, HUD, level-up, pause, end screen, shop, banners,
  toasts, choice texts) routed through it. DB item names/descriptions remain
  content data; swapping in Godot TranslationServer later won't touch call sites.

**Export**
- `export_presets.cfg` added: Windows Desktop (x86_64, embedded PCK, product
  name "Bit Survivor") and Linux (x86_64). Outputs to `build/`. Web preset
  intentionally deferred (backlog).

**Documentation**
- Added `GAMEDATA.md`: full data handbook transcribed 1:1 from `db.gd` —
  heroes, all 34 enemies, spawn timeline + effective rates, events, bosses,
  10 weapons + evolutions, passives, meta shop costs, pickups/drop rates,
  XP curve, projectile/FX sheets, controls and key constants.

### 2026-11-28 — Project kickoff
- Created the `Bit Survivor` Godot 4.7 project.
- Imported Survivors Starter Kit assets (101 files) with nearest-neighbour pipeline.
- Studied `animations.json`: hero/enemy/boss sheet layouts, projectile strips,
  pickup strips, FX strips, icon atlas grid, tilesets.
- Defined architecture: autoloads (`G`, `Sfx`), static `DB` for all balance data,
  spatial-hash combat, pooled entities, code-built UI, procedural audio.
- Wrote this PROGRESS.md with the full feature checklist.
