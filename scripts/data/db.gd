class_name DB
## Static database for Bit Survivors.
## Every balance number, sprite-sheet layout, spawn timeline and upgrade lives here,
## so the rest of the code stays logic-only. Derived from the Survivors Starter Kit
## `animations.json` (cell sizes, frame counts, suggested FPS).

# ---------------------------------------------------------------------------
# Sprite sheet layouts (characters face RIGHT; flip_h for left)
# ---------------------------------------------------------------------------
const SPRITES_DIR := "res://assets/sprites"

const HERO_CELL := 16
const ENEMY_CELL := 16
const BOSS_CELL := 32

const HERO_ANIMS := [
	{"anim": "Idle", "frames": 4, "fps": 6, "loop": true},
	{"anim": "Walk", "frames": 4, "fps": 10, "loop": true},
	{"anim": "Hit", "frames": 2, "fps": 12, "loop": false},
	{"anim": "Death", "frames": 6, "fps": 12, "loop": false},
]

const ENEMY_ANIMS := [
	{"anim": "Move", "frames": 4, "fps": 8, "loop": true},
	{"anim": "Hit", "frames": 2, "fps": 12, "loop": false},
	{"anim": "Death", "frames": 6, "fps": 12, "loop": false},
]

const BOSS_ANIMS := [
	{"anim": "Move", "frames": 4, "fps": 6, "loop": true},
	{"anim": "Attack", "frames": 4, "fps": 8, "loop": false},
	{"anim": "Hit", "frames": 2, "fps": 12, "loop": false},
	{"anim": "Death", "frames": 8, "fps": 12, "loop": false},
]

# Horizontal strips: key -> [file, cell_w, cell_h, frames, fps]
const PROJ_SHEETS := {
	"knife": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Knife.png", 16, 16, 4, 10],
	"knife_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Knife_Evo.png", 24, 16, 4, 18],
	"bow": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Bow_Arrow.png", 32, 16, 4, 14.0],
	"bow_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Arrow_Storm.png", 48, 24, 4, 18.0],
	"axe": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Axe.png", 16, 16, 4, 10],
	"axe_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Axe_Evo.png", 20, 20, 4, 14],
	"boomerang": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Boomerang.png", 16, 16, 4, 10],
	"boomerang_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Boomerang_Evo.png", 24, 24, 4, 14],
	"flask": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Holy_Water_Flask.png", 16, 16, 4, 10],
	"holy_flames": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Holy_Water_Flames.png", 16, 24, 6, 10],
	"holy_flames_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Holy_Water_Flames_Evo.png", 16, 24, 6, 12],
	"demon_flames": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Demon_Flames.png", 16, 24, 6, 10],
	"lightning": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Sword_Of_Heaven.png", 48, 64, 4, 11.0],
	"lightning_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Judgment.png", 64, 72, 4, 11.0],
	"whip": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Crescent_Blade.png", 48, 48, 4, 26.0],
	"whip_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Crimson_Rend.png", 48, 48, 4, 24.0],
	"orbit": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Orbit_Base.png", 16, 16, 4, 8],
	"orbit_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Orbit_Orb.png", 16, 16, 4, 10],
	"bolt": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Magic_Bolt.png", 16, 16, 4, 10],
	"bolt_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Magic_Bolt_Evo.png", 16, 16, 4, 14],
	"aura": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Shuriken.png", 32, 32, 4, 18.0],
	"aura_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Tempest_Star.png", 32, 32, 4, 22.0],
	"fireball": [SPRITES_DIR + "/Effects/pvfx/fireball_flight.png", 72, 32, 6, 14.3],
	"fireball_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Fireball_Evo.png", 44, 32, 4, 14],
	"runestone": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Runestone.png", 16, 16, 4, 12],
	"runestone_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Runestone_Evo.png", 24, 24, 4, 14],
	"storm_orb": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Storm_Orb.png", 48, 48, 4, 10.0],
	"void_rift": [SPRITES_DIR + "/Effects/FX_Elem_Void_Well.png", 32, 32, 6, 18.0],
	"void_rift_evo": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Event_Horizon.png", 32, 32, 6, 12.0],
	"javelin": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Javelin.png", 32, 32, 1, 1],
	"javelin_attack": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Javelin_Attack.png", 32, 32, 1, 1],
	"javelin_evo_attack": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Javelin_Evo_Attack.png", 32, 32, 1, 1],
	"sandstorm": [SPRITES_DIR + "/Weapons/Projectiles/Proj_Sandstorm.png", 24, 24, 4, 12],
	"bone_hand": [SPRITES_DIR + "/Bosses/dungeon/Effect_Skeleton_Hand.png", 32, 32, 6, 10],
	"fire_pillar": [SPRITES_DIR + "/Bosses/the_pyre/Effect_Fire_Pillar.png", 32, 64, 6, 9],
	"grasping_roots": [SPRITES_DIR + "/Bosses/grasslands/Effect_Grasping_Roots.png", 32, 32, 6, 10],
}

const FX_SHEETS := {
	"hit_spark": [SPRITES_DIR + "/Effects/FX_Hit_Spark.png", 16, 16, 4, 12],
	"poof": [SPRITES_DIR + "/Effects/FX_Poof.png", 16, 16, 5, 12],
	"explosion": [SPRITES_DIR + "/Effects/FX_Explosion.png", 32, 32, 6, 12],
	"level_up": [SPRITES_DIR + "/Effects/FX_Level_Up.png", 32, 32, 6, 12],
	"level_up_wave": [SPRITES_DIR + "/Effects/FX_Level_Up_Wave.png", 64, 64, 4, 10],
	"heal": [SPRITES_DIR + "/Effects/FX_Heal.png", 16, 16, 4, 12],
	"sparkle": [SPRITES_DIR + "/Effects/FX_Sparkle.png", 16, 16, 4, 12],
	"big_explosion": [SPRITES_DIR + "/Effects/pvfx/big_explosion.png", 128, 128, 18, 14.3],
	"time_stop": [SPRITES_DIR + "/Effects/pvfx/time_stop.png", 144, 144, 28, 16.7],
	"vacuum_pull": [SPRITES_DIR + "/Effects/pvfx/vacuum_pull.png", 112, 90, 17, 16.7],
	"elem_fire_burn": [SPRITES_DIR + "/Effects/FX_Elem_Fire_Burn.png", 16, 16, 4, 10],
	"elem_fire_ring": [SPRITES_DIR + "/Effects/FX_Elem_Fire_Ring.png", 48, 48, 6, 16],
	"elem_frost_ice": [SPRITES_DIR + "/Effects/FX_Elem_Frost_Ice.png", 16, 16, 4, 8],
	"elem_poison_cloud": [SPRITES_DIR + "/Effects/FX_Elem_Poison_Cloud.png", 32, 32, 4, 6],
	"elem_void_well": [SPRITES_DIR + "/Effects/FX_Elem_Void_Well.png", 32, 32, 6, 18],
	"syn_shatter": [SPRITES_DIR + "/Effects/FX_Syn_Shatter.png", 32, 32, 6, 14],
	"syn_combust": [SPRITES_DIR + "/Effects/FX_Syn_Combust.png", 32, 32, 6, 14],
	"syn_melt": [SPRITES_DIR + "/Effects/FX_Syn_Melt.png", 32, 32, 6, 14],
	"syn_singularity": [SPRITES_DIR + "/Effects/FX_Syn_Singularity.png", 32, 32, 6, 14],
	"syn_blight": [SPRITES_DIR + "/Effects/FX_Syn_Blight.png", 32, 32, 6, 14],
	"syn_overload": [SPRITES_DIR + "/Effects/FX_Syn_Overload.png", 32, 32, 6, 14],
	"stag_stomp_ring": [SPRITES_DIR + "/Effects/FX_Stag_Stomp_Ring.png", 48, 32, 8, 16],
	"glacier_quake_ring": [SPRITES_DIR + "/Effects/FX_Glacier_Quake_Ring.png", 128, 128, 8, 15],
}

const PICKUP_SHEETS := {
	"gem_blue": [SPRITES_DIR + "/Pickups/Pickup_XP_Blue.png", 16, 16, 4, 6],
	"gem_green": [SPRITES_DIR + "/Pickups/Pickup_XP_Green.png", 16, 16, 4, 6],
	"gem_red": [SPRITES_DIR + "/Pickups/Pickup_XP_Red.png", 16, 16, 4, 6],
	"gem_purple": [SPRITES_DIR + "/Pickups/Pickup_XP_Purple_Big.png", 16, 16, 4, 6],
	"coin": [SPRITES_DIR + "/Pickups/Pickup_Coin.png", 16, 16, 4, 6],
	"coin_bag": [SPRITES_DIR + "/Pickups/Pickup_Coin_Bag.png", 16, 16, 4, 6],
	"heart": [SPRITES_DIR + "/Pickups/Pickup_Heart.png", 16, 16, 4, 6],
	"meat": [SPRITES_DIR + "/Pickups/Pickup_Meat.png", 16, 16, 4, 6],
	"chest": [SPRITES_DIR + "/Pickups/Pickup_Chest.png", 16, 16, 4, 6],
	"magnet": [SPRITES_DIR + "/Pickups/Pickup_Magnet.png", 16, 16, 4, 6],
	"bomb": [SPRITES_DIR + "/Pickups/Pickup_Bomb.png", 16, 16, 4, 6],
	"clock": [SPRITES_DIR + "/Pickups/Pickup_Clock.png", 16, 16, 4, 6],
	# Secret / event pickups. "fountain" reuses the Heart sheet,
	# "idol" the Coin Bag tinted gold, "skull" (Arcane Relic) the Purple Gem tinted violet.
	"fountain": [SPRITES_DIR + "/Pickups/Pickup_Heart.png", 16, 16, 4, 6],
	"idol": [SPRITES_DIR + "/Pickups/Pickup_Coin_Bag.png", 16, 16, 4, 6],
	"skull": [SPRITES_DIR + "/Pickups/Pickup_XP_Purple_Big.png", 16, 16, 4, 6],
}

# Icons_All_16px.png grid: 10 columns, row 0 weapons, row 1 passives.
# The UI renders the dedicated 16x16 PNGs in Icons/ (see *_ICON_FILES below);
# the sheet is kept for SpriteLib.icon(index) and as the packed fallback.
const ICON_SHEET := SPRITES_DIR + "/Weapons/Icons_All_16px.png"
const ICON_DIR := SPRITES_DIR + "/Weapons/Icons"
const WEAPON_ICON_ORDER := ["knife", "axe", "lightning", "whip", "holy_water", "boomerang", "orbit", "bolt", "aura", "fireball"]
const PASSIVE_ICON_ORDER := ["might", "armor", "max_hp", "regen", "move_speed", "magnet", "cooldown", "area", "luck", "growth", "duration", "echo"]

# Explicit id -> dedicated icon file. Each file was verified pixel-identical to
# the atlas cell at the same flat index (row 0 for weapons, row 1 for passives).
const WEAPON_ICON_FILES := {
	"knife": ICON_DIR + "/Icon_Knife.png",
	"bow": ICON_DIR + "/Icon_Bow.png",
	"axe": ICON_DIR + "/Icon_Axe.png",
	"lightning": ICON_DIR + "/Icon_Sword_Of_Heaven.png",
	"whip": ICON_DIR + "/Icon_Crescent_Blade.png",
	"holy_water": ICON_DIR + "/Icon_Holy_Water.png",
	"boomerang": ICON_DIR + "/Icon_Boomerang.png",
	"orbit": ICON_DIR + "/Icon_Orbit_Base.png",
	"bolt": ICON_DIR + "/Icon_Magic_Bolt.png",
	"aura": ICON_DIR + "/Icon_Shuriken.png",
	"fireball": ICON_DIR + "/Icon_Fireball.png",
	"javelin": ICON_DIR + "/Icon_Javelin.png",
	"runestone": ICON_DIR + "/Icon_Runestone.png",
	"chain_lightning": ICON_DIR + "/Icon_Lightning.png",
	"void_rift": ICON_DIR + "/Icon_Core_Void.png",
}
const WEAPON_EVO_ICON_FILES := {
	"knife": ICON_DIR + "/Icon_Knife_Evo.png",
	"bow": ICON_DIR + "/Icon_Arrow_Storm.png",
	"axe": ICON_DIR + "/Icon_Axe_Evo.png",
	"lightning": ICON_DIR + "/Icon_Judgment.png",
	"whip": ICON_DIR + "/Icon_Crimson_Rend.png",
	"holy_water": ICON_DIR + "/Icon_Holy_Water_Evo.png",
	"boomerang": ICON_DIR + "/Icon_Boomerang_Evo.png",
	"orbit": ICON_DIR + "/Icon_Orbit_Orb.png",
	"bolt": ICON_DIR + "/Icon_Magic_Bolt_Evo.png",
	"aura": ICON_DIR + "/Icon_Tempest_Star.png",
	"fireball": ICON_DIR + "/Icon_Fireball_Evo.png",
	"javelin": ICON_DIR + "/Icon_Javelin_Evo.png",
	"runestone": ICON_DIR + "/Icon_Runestone_Evo.png",
	"chain_lightning": ICON_DIR + "/Icon_Lightning_Evo.png",
	"void_rift": ICON_DIR + "/Icon_Event_Horizon.png",
}
const PASSIVE_ICON_FILES := {
	"might": ICON_DIR + "/Icon_Might.png",
	"armor": ICON_DIR + "/Icon_Armor.png",
	"max_hp": ICON_DIR + "/Icon_Max_HP.png",
	"regen": ICON_DIR + "/Icon_Regen.png",
	"move_speed": ICON_DIR + "/Icon_Move_Speed.png",
	"magnet": ICON_DIR + "/Icon_Magnet.png",
	"cooldown": ICON_DIR + "/Icon_Cooldown.png",
	"area": ICON_DIR + "/Icon_Area.png",
	"luck": ICON_DIR + "/Icon_Luck.png",
	"growth": ICON_DIR + "/Icon_Growth.png",
	"duration": ICON_DIR + "/Icon_Duration.png",
	"echo": ICON_DIR + "/Icon_Echo.png",
}

const ELEMENT_ICON_FILES := {
	"void": ICON_DIR + "/Icon_Core_Void.png",
}

const SHRINE_SPRITE_FILES := {
	"blood_altar": SPRITES_DIR + "/Props/Shrine_Blood_Altar.png",
	"greed_obelisk": SPRITES_DIR + "/Props/Shrine_Greed_Obelisk.png",
	"forge_anvil": SPRITES_DIR + "/Props/Shrine_Forge_Anvil.png",
}

const MONOLITH_SPRITE_FILES := {
	"Grass": SPRITES_DIR + "/Props/Monolith_Grass.png",
	"Dungeon": SPRITES_DIR + "/Props/Monolith_Dungeon.png",
	"Snow": SPRITES_DIR + "/Props/Monolith_Snow.png",
	"Sand": SPRITES_DIR + "/Props/Monolith_Sand.png",
	"CrystalCaves": SPRITES_DIR + "/Props/Monolith_CrystalCaves.png",
	"Hell": SPRITES_DIR + "/Props/Monolith_Hell.png",
}

const MONOLITH_COLORS := {
	"Grass": Color(0.32, 0.92, 0.48),
	"Dungeon": Color(0.95, 0.24, 0.36),
	"Snow": Color(0.45, 0.88, 1.0),
	"Sand": Color(1.0, 0.72, 0.24),
	"CrystalCaves": Color(0.78, 0.42, 1.0),
	"Hell": Color(1.0, 0.34, 0.14),
}


static func element_icon_path(id: String) -> String:
	return str(ELEMENT_ICON_FILES.get(id, ""))


static func shrine_sprite_path(id: String) -> String:
	return str(SHRINE_SPRITE_FILES.get(id, ""))


static func monolith_sprite_path(map_id: String) -> String:
	return str(MONOLITH_SPRITE_FILES.get(map_id, MONOLITH_SPRITE_FILES["Dungeon"]))


static func monolith_color(map_id: String) -> Color:
	return MONOLITH_COLORS.get(map_id, Color(0.95, 0.24, 0.36))

# ---------------------------------------------------------------------------
# Heroes — start weapon + small stat bonus each
# ---------------------------------------------------------------------------
const HEROES := {
	"Knight": {
		"file": SPRITES_DIR + "/Heroes/Hero_Knight.png",
		"weapon": "whip",
		"color": Color(0.65, 0.78, 1.0),
		"desc": "Sturdy frontliner. Starts with the Crescent Blade.",
		"mods": {"max_hp": 110, "armor": 1},
	},
	"Wizard": {
		"file": SPRITES_DIR + "/Heroes/Hero_Wizard.png",
		"weapon": "bolt",
		"color": Color(0.72, 0.6, 1.0),
		"desc": "Glass cannon. +10% area, Magic Bolt start.",
		"mods": {"max_hp": 90, "area_mult": 1.10},
	},
	"Ranger": {
		"file": SPRITES_DIR + "/Heroes/Hero_Ranger.png",
		"weapon": "bow",
		"color": Color(0.65, 1.0, 0.72),
		"desc": "Speedy skirmisher. +10% move speed, Hunter's Bow start.",
		"mods": {"max_hp": 100, "speed_mult": 1.10},
	},
	"Cleric": {
		"file": SPRITES_DIR + "/Heroes/Hero_Cleric.png",
		"weapon": "holy_water",
		"color": Color(1.0, 0.9, 0.6),
		"desc": "Holy support. +0.3 HP/s regen, Holy Water start.",
		"mods": {"max_hp": 105, "regen_add": 0.3},
	},
}

const HERO_EXCLUSIVE_WEAPONS := {
	"whip": "Knight",
	"bolt": "Wizard",
	"bow": "Ranger",
	"holy_water": "Cleric",
}

static func weapon_allowed_for_hero(wid: String, hero_id: String) -> bool:
	if not HERO_EXCLUSIVE_WEAPONS.has(wid):
		return true
	return str(HERO_EXCLUSIVE_WEAPONS[wid]) == hero_id

# ---------------------------------------------------------------------------
# Maps — the arenas a run can take place in. `tiles` is the floor tilesheet
# and `preview` the thumbnail shown on the map-select screen. Map ids double
# as biome ids for the legacy ground tiles (Grass/Dungeon/Snow/Sand).
# ---------------------------------------------------------------------------
const MAPS := {
	"Grass": {
		"name": "Grasslands",
		"desc": "Rolling green meadows. Open ground and gentle tides of foes.",
		"tiles": SPRITES_DIR + "/Tiles/Tiles_Grass_16px.png",
		"preview": SPRITES_DIR + "/Maps/preview_Grass.png",
	},
	"Dungeon": {
		"name": "Sunken Dungeon",
		"desc": "Cold flagstones under torchlight. Tight, grim and echoing.",
		"tiles": SPRITES_DIR + "/Tiles/Tiles_Dungeon_16px.png",
		"preview": SPRITES_DIR + "/Maps/preview_Dungeon.png",
	},
	"Snow": {
		"name": "Frozen Wastes",
		"desc": "A white silence that hides everything but the cold.",
		"tiles": SPRITES_DIR + "/Tiles/Tiles_Snow_16px.png",
		"preview": SPRITES_DIR + "/Maps/preview_Snow.png",
	},
	"Sand": {
		"name": "Scorched Sands",
		"desc": "Dunes under a burning sun. No shade, no rest.",
		"tiles": SPRITES_DIR + "/Tiles/Tiles_Sand_16px.png",
		"preview": SPRITES_DIR + "/Maps/preview_Sand.png",
	},
	"CrystalCaves": {
		"name": "Crystal Caves",
		"desc": "Glowing crystal clusters light a deep, violet cavern.",
		"tiles": SPRITES_DIR + "/Tiles/caverns_starter_16x16.png",
		"preview": SPRITES_DIR + "/Maps/preview_CrystalCaves.png",
	},
	"Hell": {
		"name": "The Pyre",
		"desc": "Charred volcanic ash, glowing magma fissures, and gilded infernal ruins.",
		"tiles": SPRITES_DIR + "/Tiles/Tiles_Hell_16px.png",
		"preview": SPRITES_DIR + "/Maps/preview_Hell.png",
	},
}

## Display order of the map-select screen.
const MAP_ORDER := ["Grass", "Dungeon", "Snow", "Sand", "CrystalCaves", "Hell"]

## Sectioned progression for Gauntlet (Objective-Driven) mode:
## Section 1: Grasslands <-> Sunken Dungeon (strictly random start between these two, clear both)
## Section 2: Frozen Wastes <-> Scorched Sands (random start between these two, clear both)
## Section 3: Crystal Caves
## Section 4 (Finale): Ember Grounds (Hell)
const GAUNTLET_SECTIONS := [
	["Grass", "Dungeon"],
	["Snow", "Sand"],
	["CrystalCaves"],
	["Hell"],
]

const MONOLITH_COUNT := 3
const MONOLITH_RADIUS := 42.0
const MONOLITH_SPAWN_MIN_DIST := 1150.0
const MONOLITH_SPAWN_MAX_DIST := 1500.0
const PORTAL_RADIUS := 44.0


static func gauntlet_section_of_map(map_id: String) -> int:
	for i in GAUNTLET_SECTIONS.size():
		if map_id in GAUNTLET_SECTIONS[i]:
			return i + 1
	return 1


# ---------------------------------------------------------------------------
# Enemies — 34 existing + 21 map-specific types, absolute stats.
# hp/dmg scale with run time in the spawner.
# ---------------------------------------------------------------------------
const ENEMIES := {
	"Bat": {"hp": 8.0, "spd": 42.0, "dmg": 5.0, "xp": 1},
	"Rat": {"hp": 5.0, "spd": 49.5, "dmg": 4.0, "xp": 1},
	"Slime": {"hp": 12.0, "spd": 27.0, "dmg": 6.0, "xp": 1},
	"Skull": {"hp": 8.0, "spd": 38.0, "dmg": 6.0, "xp": 1},
	"Shroom": {"hp": 14.0, "spd": 23.5, "dmg": 7.0, "xp": 1},
	"Bee": {"hp": 4.0, "spd": 56.0, "dmg": 4.0, "xp": 1},
	"Wisp": {"hp": 5.0, "spd": 53.0, "dmg": 5.0, "xp": 1},
	"Worm": {"hp": 6.0, "spd": 45.0, "dmg": 5.0, "xp": 1},
	"Spider": {"hp": 6.0, "spd": 51.5, "dmg": 6.0, "xp": 1},
	"Zombie": {"hp": 22.0, "spd": 32.5, "dmg": 9.0, "xp": 2},
	"Skeleton": {"hp": 20.0, "spd": 37.0, "dmg": 8.0, "xp": 2},
	"Goblin": {"hp": 18.0, "spd": 43.5, "dmg": 9.0, "xp": 2},
	"Ghost": {"hp": 20.0, "spd": 33.5, "dmg": 10.0, "xp": 3, "alpha": 0.75},
	"Imp": {"hp": 10.0, "spd": 60.5, "dmg": 7.0, "xp": 2},
	"Crow": {"hp": 8.0, "spd": 62.5, "dmg": 6.0, "xp": 2},
	"Eyeball": {"hp": 10.0, "spd": 54.0, "dmg": 8.0, "xp": 2},
	"Flame_Skull": {"hp": 12.0, "spd": 50.5, "dmg": 11.0, "xp": 3},
	"Jellyfish": {"hp": 11.0, "spd": 48.0, "dmg": 8.0, "xp": 2},
	"Crab": {"hp": 12.0, "spd": 29.0, "dmg": 8.0, "xp": 2},
	"Jelly_Cube": {"hp": 16.0, "spd": 22.5, "dmg": 8.0, "xp": 2},
	"Candle": {"hp": 10.0, "spd": 32.5, "dmg": 7.0, "xp": 2},
	"Snowman": {"hp": 15.0, "spd": 26.0, "dmg": 9.0, "xp": 2},
	"Pumpkin": {"hp": 14.0, "spd": 28.0, "dmg": 9.0, "xp": 2},
	"Snake": {"hp": 20.0, "spd": 41.5, "dmg": 9.0, "xp": 3},
	"Cultist": {"hp": 26.0, "spd": 34.5, "dmg": 11.0, "xp": 3},
	"Grimoire": {"hp": 28.0, "spd": 31.0, "dmg": 10.0, "xp": 3},
	"Toad": {"hp": 40.0, "spd": 27.0, "dmg": 12.0, "xp": 4},
	"Cactus": {"hp": 44.0, "spd": 20.0, "dmg": 12.0, "xp": 4},
	"Mimic": {"hp": 35.0, "spd": 39.0, "dmg": 13.0, "xp": 4},
	"Biter_Plant": {"hp": 48.0, "spd": 19.0, "dmg": 13.0, "xp": 4},
	"Mummy": {"hp": 70.0, "spd": 22.5, "dmg": 14.0, "xp": 6},
	"Beetle": {"hp": 84.0, "spd": 24.5, "dmg": 13.0, "xp": 6},
	"Crystal_Golem": {"hp": 112.0, "spd": 18.0, "dmg": 18.0, "xp": 8, "scale": 1.4},
	"Magma_Slime": {"hp": 98.0, "spd": 26.0, "dmg": 16.0, "xp": 8},
	# Grass new
	"Briar_Boar": {"hp": 68.0, "spd": 35.0, "dmg": 14.0, "xp": 6},
	"Moss_Golem": {"hp": 105.0, "spd": 18.5, "dmg": 17.0, "xp": 8, "scale": 1.4},
	# Dungeon new
	"Crypt_Ghoul": {"hp": 11.0, "spd": 56.0, "dmg": 7.0, "xp": 2},
	"Soul_Lantern": {"hp": 12.0, "spd": 50.5, "dmg": 11.0, "xp": 3},
	"Gargoyle": {"hp": 78.0, "spd": 28.0, "dmg": 15.0, "xp": 6},
	"Bone_Hulk": {"hp": 110.0, "spd": 19.0, "dmg": 18.0, "xp": 8},
	# Snow new
	"Ice_Mite": {"hp": 5.0, "spd": 49.5, "dmg": 4.0, "xp": 1},
	"Frost_Wisp": {"hp": 6.0, "spd": 54.5, "dmg": 5.0, "xp": 1},
	"Rime_Slime": {"hp": 13.0, "spd": 25.5, "dmg": 6.0, "xp": 1},
	"Frost_Wolf": {"hp": 18.0, "spd": 53.0, "dmg": 9.0, "xp": 2},
	"Frozen_Draugr": {"hp": 26.0, "spd": 33.5, "dmg": 10.0, "xp": 3},
	"Ice_Banshee": {"hp": 22.0, "spd": 38.5, "dmg": 11.0, "xp": 3, "alpha": 0.8},
	"Yeti": {"hp": 76.0, "spd": 27.0, "dmg": 15.0, "xp": 6, "scale": 1.4},
	"Ice_Golem": {"hp": 116.0, "spd": 17.5, "dmg": 18.0, "xp": 8, "scale": 1.4},
	# Sand new
	"Dust_Sprite": {"hp": 5.0, "spd": 53.5, "dmg": 4.0, "xp": 1},
	"Scorpion": {"hp": 11.0, "spd": 43.0, "dmg": 7.0, "xp": 2},
	"Jackal_Raider": {"hp": 21.0, "spd": 45.0, "dmg": 9.0, "xp": 2},
	"Sun_Idol": {"hp": 34.0, "spd": 29.0, "dmg": 11.0, "xp": 3},
	# CrystalCaves new
	"Crystal_Mite": {"hp": 6.0, "spd": 48.0, "dmg": 5.0, "xp": 1},
	"Glow_Bat": {"hp": 8.0, "spd": 45.0, "dmg": 5.0, "xp": 1},
	"Spore_Puff": {"hp": 13.0, "spd": 24.0, "dmg": 6.0, "xp": 1},
	"Amethyst_Spider": {"hp": 18.0, "spd": 49.5, "dmg": 9.0, "xp": 2},
	"Prism_Wraith": {"hp": 52.0, "spd": 41.5, "dmg": 14.0, "xp": 5, "alpha": 0.85},
	"Geode_Ooze": {"hp": 98.0, "spd": 26.0, "dmg": 16.0, "xp": 8},
	# Hell (The Pyre) new
	"Ashen_Thrall": {"hp": 20.0, "spd": 37.0, "dmg": 8.0, "xp": 2},
	"Ash_Hound": {"hp": 14.0, "spd": 55.0, "dmg": 7.0, "xp": 2},
	"Cinder_Cultist": {"hp": 26.0, "spd": 36.0, "dmg": 10.0, "xp": 3},
	"Hell_Fiend": {"hp": 48.0, "spd": 42.0, "dmg": 13.0, "xp": 5},
	"Chained_Tormentor": {"hp": 110.0, "spd": 19.0, "dmg": 18.0, "xp": 8},
	"Obsidian_Golem": {"hp": 112.0, "spd": 19.5, "dmg": 18.0, "xp": 8, "scale": 1.4},
	"Brimstone_Knight": {"hp": 88.0, "spd": 31.0, "dmg": 17.0, "xp": 7},
}

# ---------------------------------------------------------------------------
# Dedicated Elite Champions — 2 per map, custom sprites under assets/sprites/Elites.
# Their base stats already reflect elite tier (multiplied by difficulty & section
# scale, NOT double-multiplied by elite_hp/elite_dmg).
# ---------------------------------------------------------------------------
const ELITES := {
	# Grass
	"Alpha_Goblin": {"hp": 180.0, "spd": 45.0, "dmg": 15.0, "xp": 55, "scale": 1.45},
	"Elder_Stag": {"hp": 420.0, "spd": 33.5, "dmg": 22.0, "xp": 75, "scale": 2.05},
	# Dungeon
	"Blood_Acolyte": {"hp": 210.0, "spd": 37.0, "dmg": 16.0, "xp": 60, "scale": 1.45},
	"Dread_Knight": {"hp": 480.0, "spd": 27.0, "dmg": 24.0, "xp": 80, "scale": 1.75},
	# Snow
	"Frost_Warchief": {"hp": 220.0, "spd": 35.0, "dmg": 17.0, "xp": 60, "scale": 1.45},
	"Glacier_Brute": {"hp": 500.0, "spd": 22.5, "dmg": 25.0, "xp": 85, "scale": 2.0},
	# Sand
	"Scarab_Champion": {"hp": 230.0, "spd": 30.5, "dmg": 16.0, "xp": 60, "scale": 1.45},
	"Anubis_Guard": {"hp": 470.0, "spd": 29.0, "dmg": 24.0, "xp": 80, "scale": 1.5},
	# CrystalCaves
	"Geode_Shell": {"hp": 240.0, "spd": 27.0, "dmg": 16.0, "xp": 65, "scale": 1.45},
	"Prism_Sentinel": {"hp": 520.0, "spd": 24.0, "dmg": 25.0, "xp": 85, "scale": 1.5},
	# Hell (Ember Grounds)
	"Hellfire_Executioner": {"hp": 260.0, "spd": 38.0, "dmg": 18.0, "xp": 70, "scale": 2.0},
	"Brimstone_Behemoth": {"hp": 550.0, "spd": 23.0, "dmg": 26.0, "xp": 90, "scale": 2.3},
}

# ---------------------------------------------------------------------------
# Bosses — 6 existing + 9 map-specific bosses. "final": killing it wins the run.
# ---------------------------------------------------------------------------
const BOSSES := {
	"Slime_King": {"hp": 900.0, "spd": 26.0, "dmg": 14.0, "xp": 60, "scale": 1.6, "r": 12.0, "title": "SLIME KING", "enrage": 120.0, "special": "slime_slam"},
	"Treant": {"hp": 2400.0, "spd": 22.5, "dmg": 18.0, "xp": 80, "scale": 1.7, "r": 13.0, "title": "ANCIENT TREANT", "enrage": 115.0, "special": "grasping_roots"},
	"Sand_Golem": {"hp": 3200.0, "spd": 19.0, "dmg": 22.0, "xp": 100, "scale": 1.8, "r": 14.0, "title": "SAND GOLEM", "enrage": 110.0, "special": "seismic_slam"},
	"Demon_Lord": {"hp": 8200.0, "spd": 29.0, "dmg": 34.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "DEMON LORD", "final": true, "enrage": 95.0, "special": "hellfire_cross"},
	"Dread_Skull": {"hp": 6000.0, "spd": 30.0, "dmg": 34.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "DREAD SKULL", "final": true, "enrage": 95.0, "special": "skull_inferno"},
	"Reaper": {"hp": 1100.0, "spd": 40.0, "dmg": 16.0, "xp": 65, "scale": 1.5, "r": 12.0, "title": "THE REAPER", "enrage": 115.0, "special": "blink_slash"},
	"Vampire_Lord": {"hp": 2900.0, "spd": 33.5, "dmg": 26.0, "xp": 130, "scale": 1.8, "r": 14.0, "title": "VAMPIRE LORD", "enrage": 100.0, "special": "blood_nova"},
	# Grass
	"Sylvan_Hydra": {"hp": 5200.0, "spd": 32.0, "dmg": 32.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "SYLVAN HYDRA", "final": true, "enrage": 95.0, "special": "venom_volley"},
	# Snow
	"Wendigo": {"hp": 1250.0, "spd": 35.0, "dmg": 15.0, "xp": 65, "scale": 1.6, "r": 12.0, "title": "THE WENDIGO", "enrage": 115.0, "special": "triple_pounce"},
	"Frost_Wyrm": {"hp": 3200.0, "spd": 30.5, "dmg": 23.0, "xp": 110, "scale": 1.8, "r": 14.0, "title": "FROST WYRM", "enrage": 105.0, "special": "ice_breath"},
	"Ice_Queen": {"hp": 6600.0, "spd": 32.0, "dmg": 33.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "ICE QUEEN", "final": true, "enrage": 95.0, "special": "glacial_barrage"},
	# Sand
	"Giant_Scorpion": {"hp": 1250.0, "spd": 30.5, "dmg": 15.0, "xp": 65, "scale": 2.15, "r": 16.0, "title": "GIANT SCORPION", "enrage": 115.0, "special": "venom_lob"},
	"Pharaoh_Lich": {"hp": 6600.0, "spd": 30.5, "dmg": 34.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "PHARAOH LICH", "final": true, "enrage": 95.0, "special": "tomb_curse"},
	# CrystalCaves
	"Crystal_Wyrm": {"hp": 1550.0, "spd": 33.5, "dmg": 19.0, "xp": 85, "scale": 1.7, "r": 13.0, "title": "CRYSTAL WYRM", "enrage": 110.0, "special": "prism_ricochet"},
	"Crystal_Titan": {"hp": 3700.0, "spd": 24.0, "dmg": 26.0, "xp": 120, "scale": 1.8, "r": 14.0, "title": "CRYSTAL TITAN", "enrage": 100.0, "special": "shatter_spires"},
	"Crystal_Crab": {"hp": 7400.0, "spd": 33.5, "dmg": 35.0, "xp": 200, "scale": 2.0, "r": 15.0, "title": "CRYSTAL CRAB", "final": true, "enrage": 95.0, "special": "shell_spin"},
	# Hell (The Pyre)
	"Cerberus": {"hp": 1750.0, "spd": 36.0, "dmg": 20.0, "xp": 90, "scale": 1.7, "r": 13.0, "title": "CERBERUS", "enrage": 110.0, "special": "cerberus_tri"},
	"Buer": {"hp": 4100.0, "spd": 28.0, "dmg": 26.0, "xp": 125, "scale": 1.85, "r": 14.0, "title": "BUER", "enrage": 100.0, "special": "buer_wheel"},
}

const BOSS_SCHEDULE := [
	{"t": 300.0, "id": "Slime_King"},
	{"t": 480.0, "id": "Treant"},
	{"t": 660.0, "id": "Sand_Golem"},
	{"t": 780.0, "id": "Vampire_Lord"},
	{"t": 900.0, "id": "Demon_Lord"},
]

const MAP_BOSS_SCHEDULES := {
	"Grass": [
		{"t": 300.0, "id": "Slime_King"},
		{"t": 480.0, "id": "Treant"},
		{"t": 900.0, "id": "Sylvan_Hydra"},
	],
	"Dungeon": [
		{"t": 300.0, "id": "Reaper"},
		{"t": 660.0, "id": "Vampire_Lord"},
		{"t": 900.0, "id": "Dread_Skull"},
	],
	"Snow": [
		{"t": 300.0, "id": "Wendigo"},
		{"t": 660.0, "id": "Frost_Wyrm"},
		{"t": 900.0, "id": "Ice_Queen"},
	],
	"Sand": [
		{"t": 300.0, "id": "Giant_Scorpion"},
		{"t": 660.0, "id": "Sand_Golem"},
		{"t": 900.0, "id": "Pharaoh_Lich"},
	],
	"CrystalCaves": [
		{"t": 300.0, "id": "Crystal_Wyrm"},
		{"t": 660.0, "id": "Crystal_Titan"},
		{"t": 900.0, "id": "Crystal_Crab"},
	],
	"Hell": [
		{"t": 300.0, "id": "Cerberus"},
		{"t": 660.0, "id": "Buer"},
		{"t": 900.0, "id": "Demon_Lord"},
	],
}

# One-shot timed events:
#   ring        — enemies surround the player
#   rush        — a line charges in from one side
#   swarm       — field of enemies around the player
#   boss        — spawn a boss (Reaper hunts)
#   goblin      — treasure goblin (flees; big gold if killed, escapes after a while)
#   fountain    — one-use healing fountain appears nearby for a limited time
#   elite_wave  — several elites of the current section's roster close in
# The ids follow the spawn sections: an event never introduces a mob that is
# not part of the current era, and the counts stay small enough to keep the
# frame budget intact.
const EVENTS := [
	{"t": 120.0, "type": "ring", "id": "Bat", "count": 18},
	{"t": 240.0, "type": "rush", "id": "Zombie", "count": 22},
	{"t": 330.0, "type": "fountain"},
	{"t": 360.0, "type": "ring", "id": "Skeleton", "count": 16},
	{"t": 420.0, "type": "rush", "id": "Ghost", "count": 20},
	{"t": 445.0, "type": "goblin"},
	{"t": 540.0, "type": "swarm", "id": "Mummy", "count": 14},
	{"t": 600.0, "type": "ring", "id": "Mimic", "count": 14},
	{"t": 690.0, "type": "rush", "id": "Crystal_Golem", "count": 12},
	{"t": 720.0, "type": "boss", "id": "Reaper"},
	{"t": 750.0, "type": "elite_wave", "count": 4},
	{"t": 810.0, "type": "goblin"},
	{"t": 840.0, "type": "boss", "id": "Reaper"},
	{"t": 870.0, "type": "swarm", "id": "Magma_Slime", "count": 12},
]

# Per-map signature random flyby flocks (bunched-up cluster swooping across the arena).
const MAP_FLYBY_EVENTS := {
	"Grass": {"id": "Crow", "count": 36, "banner": "banner.flyby_crows"},
	"Dungeon": {"id": "Bat", "count": 48, "banner": "banner.flyby_bats"},
	"Snow": {"id": "Frost_Wolf", "count": 26, "banner": "banner.flyby_wolves"},
	"Sand": {"id": "Jackal_Raider", "count": 26, "banner": "banner.flyby_jackals"},
	"CrystalCaves": {"id": "Glow_Bat", "count": 48, "banner": "banner.flyby_glow_bats"},
	"Hell": {"id": "Flame_Skull", "count": 48, "banner": "banner.flyby_flame_skulls"},
}

# Vampire Lord signature attack tuning (staggered Blood Nova + silent Bat flyby swarm).
const VAMPIRE_NOVA := {
	"orbs": 12,
	"orbs_enraged": 16,
	"rings": 2,
	"bat_swarm": 30,
	"bat_swarm_enraged": 36,
}

# ---------------------------------------------------------------------------
# Spawn sections (eras). The run moves through eras -- early trash, mid
# roster, tough late game, endgame -- and each era owns its own roster.
# Weak trash drops out as the run progresses, so the late game is a handful
# of tough enemies instead of a wall of bats and rats.
#
#   start/end   — run minute the section covers (the last one repeats forever)
#   pool        — enemy ids that spawn in this section
#   carry       — ids carried over from the previous section; they keep
#                 spawning for `carry_time` seconds, scaled up by this
#                 section's multipliers (a returning id comes back tougher)
#   carry_time  — seconds the carry-over roster stays active
#   interval    — seconds between spawn ticks
#   batch       — enemies per tick
#   hp/dmg/spd  — tier scaling applied ON TOP of the global difficulty curve
#   xp          — tier XP multiplier: fewer enemies have to be worth more,
#                 otherwise the level-up curve stalls
#   elite_every — seconds between elite spawns (0 disables elites)
#   elite_hp    — elite HP multiplier for this section
#   elite_dmg   — elite damage multiplier for this section
# ---------------------------------------------------------------------------
const SPAWN_SECTIONS := [
	{
		"id": "early", "start": 0.0, "end": 3.0,
		"pool": ["Bat", "Rat", "Slime", "Skull", "Shroom"],
		"carry": [], "carry_time": 0.0,
		"interval": 1.1, "batch": 3,
		"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
		"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
	},
	{
		"id": "mid_a", "start": 3.0, "end": 5.0,
		"pool": ["Zombie", "Skeleton", "Imp", "Crab"],
		"carry": ["Slime", "Skull", "Shroom"], "carry_time": 60.0,
		"interval": 1.0, "batch": 3,
		"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
		"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
	},
	{
		"id": "mid_b", "start": 5.0, "end": 8.0,
		"pool": ["Zombie", "Skeleton", "Ghost", "Imp", "Crab", "Wisp"],
		"carry": [], "carry_time": 0.0,
		"interval": 0.9, "batch": 3,
		"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
		"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
	},
	{
		"id": "late_a", "start": 8.0, "end": 10.5,
		"pool": ["Mummy", "Toad", "Cactus", "Mimic", "Beetle", "Biter_Plant"],
		"carry": [], "carry_time": 0.0,
		"interval": 0.8, "batch": 4,
		"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
		"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
	},
	{
		"id": "late_b", "start": 10.5, "end": 13.0,
		"pool": ["Mummy", "Toad", "Cactus", "Crystal_Golem", "Magma_Slime",
			"Mimic", "Biter_Plant", "Beetle"],
		"carry": [], "carry_time": 0.0,
		"interval": 0.75, "batch": 4,
		"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
		"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
	},
	{
		"id": "endgame", "start": 13.0, "end": 999.0,
		"pool": ["Crystal_Golem", "Magma_Slime", "Mummy", "Mimic",
			"Biter_Plant", "Beetle"],
		"carry": [], "carry_time": 0.0,
		"interval": 0.60, "batch": 5,
		"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
		"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
	},
]

## Per-map spawn sections (eras) matching each map's roster.
const MAP_SPAWN_SECTIONS := {
	"Grass": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Rat", "Bee", "Slime", "Shroom", "Crow"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Slime", "Shroom", "Crow", "Goblin", "Pumpkin"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Goblin", "Pumpkin", "Wisp"],
			"dedicated_elites": ["Alpha_Goblin"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Toad", "Biter_Plant", "Briar_Boar"],
			"dedicated_elites": ["Alpha_Goblin"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Toad", "Biter_Plant", "Briar_Boar", "Moss_Golem"],
			"dedicated_elites": ["Elder_Stag"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Biter_Plant", "Briar_Boar", "Moss_Golem"],
			"dedicated_elites": ["Elder_Stag"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
	"Dungeon": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Bat", "Skull", "Spider"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Skull", "Spider", "Candle", "Zombie", "Skeleton", "Crypt_Ghoul"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Zombie", "Skeleton", "Crypt_Ghoul", "Ghost", "Cultist", "Grimoire"],
			"dedicated_elites": ["Blood_Acolyte"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Cultist", "Grimoire", "Soul_Lantern", "Mimic", "Gargoyle"],
			"dedicated_elites": ["Blood_Acolyte"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Soul_Lantern", "Mimic", "Gargoyle", "Bone_Hulk"],
			"dedicated_elites": ["Dread_Knight"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Mimic", "Gargoyle", "Bone_Hulk"],
			"dedicated_elites": ["Dread_Knight"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
	"Snow": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Ice_Mite", "Frost_Wisp", "Rime_Slime"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Frost_Wisp", "Rime_Slime", "Snowman", "Frost_Wolf", "Frozen_Draugr"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Snowman", "Frost_Wolf", "Frozen_Draugr", "Ice_Banshee"],
			"dedicated_elites": ["Frost_Warchief"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Frozen_Draugr", "Ice_Banshee", "Yeti"],
			"dedicated_elites": ["Frost_Warchief"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Yeti", "Ice_Golem"],
			"dedicated_elites": ["Glacier_Brute"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Yeti", "Ice_Golem"],
			"dedicated_elites": ["Glacier_Brute"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
	"Sand": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Worm", "Dust_Sprite", "Scorpion"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Scorpion", "Crab", "Jackal_Raider"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Crab", "Jackal_Raider", "Snake", "Sun_Idol"],
			"dedicated_elites": ["Scarab_Champion"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Snake", "Sun_Idol", "Cactus", "Mummy", "Beetle"],
			"dedicated_elites": ["Scarab_Champion"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Cactus", "Mummy", "Beetle"],
			"dedicated_elites": ["Anubis_Guard"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Mummy", "Beetle"],
			"dedicated_elites": ["Anubis_Guard"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
	"CrystalCaves": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Crystal_Mite", "Glow_Bat", "Spore_Puff"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Glow_Bat", "Spore_Puff", "Amethyst_Spider", "Eyeball", "Jellyfish", "Jelly_Cube"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Amethyst_Spider", "Eyeball", "Jellyfish", "Jelly_Cube"],
			"dedicated_elites": ["Geode_Shell"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Prism_Wraith"],
			"dedicated_elites": ["Geode_Shell"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Prism_Wraith", "Geode_Ooze", "Crystal_Golem"],
			"dedicated_elites": ["Prism_Sentinel"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Prism_Wraith", "Geode_Ooze", "Crystal_Golem"],
			"dedicated_elites": ["Prism_Sentinel"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
	"Hell": [
		{
			"id": "early", "start": 0.0, "end": 3.0,
			"pool": ["Imp", "Ashen_Thrall", "Ash_Hound"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.1, "batch": 3,
			"hp": 1.0, "dmg": 1.0, "spd": 1.0, "xp": 1.0,
			"elite_every": 75.0, "elite_hp": 8.0, "elite_dmg": 1.3,
		},
		{
			"id": "mid_a", "start": 3.0, "end": 5.0,
			"pool": ["Imp", "Ashen_Thrall", "Ash_Hound", "Cinder_Cultist", "Flame_Skull"],
			"dedicated_elites": [],
			"carry": [], "carry_time": 0.0,
			"interval": 1.0, "batch": 3,
			"hp": 1.1, "dmg": 1.05, "spd": 1.0, "xp": 1.2,
			"elite_every": 60.0, "elite_hp": 7.0, "elite_dmg": 1.35,
		},
		{
			"id": "mid_b", "start": 5.0, "end": 8.0,
			"pool": ["Ashen_Thrall", "Ash_Hound", "Cinder_Cultist", "Flame_Skull", "Hell_Fiend"],
			"dedicated_elites": ["Hellfire_Executioner"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.9, "batch": 3,
			"hp": 1.2, "dmg": 1.1, "spd": 1.0, "xp": 1.4,
			"elite_every": 55.0, "elite_hp": 6.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_a", "start": 8.0, "end": 10.5,
			"pool": ["Cinder_Cultist", "Flame_Skull", "Hell_Fiend", "Magma_Slime", "Chained_Tormentor"],
			"dedicated_elites": ["Hellfire_Executioner"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.8, "batch": 4,
			"hp": 1.3, "dmg": 1.15, "spd": 1.02, "xp": 1.8,
			"elite_every": 50.0, "elite_hp": 5.0, "elite_dmg": 1.4,
		},
		{
			"id": "late_b", "start": 10.5, "end": 13.0,
			"pool": ["Hell_Fiend", "Magma_Slime", "Chained_Tormentor", "Obsidian_Golem", "Brimstone_Knight"],
			"dedicated_elites": ["Brimstone_Behemoth"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.75, "batch": 4,
			"hp": 1.4, "dmg": 1.2, "spd": 1.03, "xp": 2.2,
			"elite_every": 45.0, "elite_hp": 4.5, "elite_dmg": 1.45,
		},
		{
			"id": "endgame", "start": 13.0, "end": 999.0,
			"pool": ["Magma_Slime", "Chained_Tormentor", "Obsidian_Golem", "Brimstone_Knight"],
			"dedicated_elites": ["Brimstone_Behemoth"],
			"carry": [], "carry_time": 0.0,
			"interval": 0.60, "batch": 5,
			"hp": 1.5, "dmg": 1.25, "spd": 1.05, "xp": 2.5,
			"elite_every": 35.0, "elite_hp": 4.0, "elite_dmg": 1.5,
		},
	],
}

## The weakest ids in the game: they only ever spawn in the first sections.
const WEAK_IDS := [
	"Bat", "Rat", "Slime", "Skull", "Shroom", "Bee",
	"Ice_Mite", "Frost_Wisp", "Rime_Slime",
	"Worm", "Dust_Sprite",
	"Crystal_Mite", "Glow_Bat", "Spore_Puff",
]

# Hard cap on simultaneous enemies. Chosen from the measured cost curve:
# with the throttled separation steering the script side of a tick costs
# ~2.6 ms at 180 enemies and ~5-6.6 ms at 300 (a maxed late-game build),
# i.e. 16 % -> 40 % of a 16.7 ms frame. 300 keeps enough headroom for
# rendering, damage numbers and pickups while letting the late game fill
# the screen.
const MAX_ENEMIES := 300
const GEM_SOFT_CAP := 220

# ---------------------------------------------------------------------------
# Weapons — 10, levels 1..8. `levels` = per-level bonuses:
#   count/pierce/duration are ADDED, everything else MULTIPLIES.
# `evo` = evolution at level 8 when the linked passive is owned (any level).
# ---------------------------------------------------------------------------
const WEAPONS := {
	"knife": {
		"name": "Knife", "desc": "Throws a rapid line of 3 blades where you face.",
		"behavior": "nearest", "damage": 9.0, "cooldown": 1.05, "count": 3,
		"speed": 480.0, "pierce": 2, "lifetime": 1.25, "knockback": 35.0,
		"levels": {3: {"count": 1}, 5: {"pierce": 1, "speed": 1.15}, 7: {"count": 2}},
		"evo": {"passive": "might", "name": "Blade Storm", "desc": "A relentless rapid-fire barrage of blades where you face.",
			"mult": {"damage": 1.0, "count": 2, "pierce": 2, "cooldown": 0.62}},
	},
	"bow": {
		"name": "Hunter's Bow", "desc": "Fires piercing arrows directly at the nearest foe.",
		"behavior": "bow", "damage": 16.0, "cooldown": 0.95, "count": 1,
		"speed": 540.0, "pierce": 2, "lifetime": 1.25, "knockback": 45.0,
		"levels": {2: {"count": 1}, 3: {"cooldown": 0.88, "speed": 1.15}, 4: {"pierce": 1},
			5: {"count": 1}, 6: {"damage": 1.25}, 7: {"cooldown": 0.88, "pierce": 1}, 8: {"count": 1}},
		"evo": {"passive": "might", "name": "Arrow Storm", "desc": "Rapid sniper volley that rains falling energy arrows on impact.",
			"mult": {"damage": 1.18, "cooldown": 0.84, "pierce": 2, "speed": 1.15},
			"flags": {"arrow_rain": 1}},
	},
	"axe": {
		"name": "Axe", "desc": "Heavy axes arc overhead, piercing foes.",
		"behavior": "lob", "damage": 24.0, "cooldown": 1.75, "count": 1,
		"speed": 360.0, "pierce": 3, "lifetime": 2.4, "knockback": 130.0,
		"levels": {3: {"count": 1}, 5: {"count": 1},
			6: {"flags": {"aoe": 60.0}}, 8: {"damage": 1.2, "pierce": 2}},
		"evo": {"passive": "luck", "name": "Reaper's Edge", "desc": "Fires spinning axes in all directions.",
			"mult": {"damage": 1.25, "count": 6, "pierce": 4}},
	},
	"lightning": {
		"name": "Sword of Heaven", "desc": "Shines heavenly light on random foes, then drops spectral blades.",
		"behavior": "strike", "damage": 34.0, "cooldown": 2.15, "count": 1,
		"area": 1.0, "knockback": 100.0,
		"levels": {4: {"flags": {"double_strike": 1}}, 5: {"flags": {"chain": 1}},
			6: {"count": 1}, 8: {"count": 1}},
		"evo": {"passive": "cooldown", "name": "Judgment", "desc": "Golden angelic blades crash down in blinding pillars of light.",
			"mult": {"damage": 1.5, "count": 2, "area": 1.5}},
	},
	"whip": {
		"name": "Crescent Blade", "desc": "Sweeps a wide arc toward the nearest foe in any direction.",
		"behavior": "whip", "damage": 16.0, "cooldown": 1.25, "count": 1,
		"area": 1.0, "knockback": 150.0,
		"levels": {2: {"area": 1.18}, 3: {"cooldown": 0.92}, 4: {"area": 1.18},
			5: {"cooldown": 0.90}, 6: {"area": 1.20}, 7: {"cooldown": 0.90}, 8: {"area": 1.20}},
		"evo": {"passive": "armor", "name": "Crimson Rend", "desc": "Wide red double-fan cleave that rends foes and drinks their blood.",
			"mult": {"damage": 1.65, "area": 1.35, "cooldown": 0.85}, "flags": {"lifesteal": 0.03}},
	},
	"holy_water": {
		"name": "Holy Water", "desc": "Flasks burst into burning ground around you.",
		"behavior": "pool", "damage": 8.0, "cooldown": 3.6, "count": 1,
		"area": 1.0, "duration": 3.5, "interval": 0.45, "lifetime": 0.65, "knockback": 0.0,
		"levels": {3: {"count": 1}, 5: {"count": 1, "duration": 1.2}, 6: {"flags": {"slow": 0.82}},
			7: {"count": 1}},
		"evo": {"passive": "max_hp", "name": "Blessed Font", "desc": "A wide ring of consecrated pools that slow and rapidly sear foes.",
			"mult": {"damage": 1.5, "count": 3, "interval": 0.55, "duration": -1.5},
			"flags": {"blessed_font": 1, "slow": 0.75}},
	},
	"boomerang": {
		"name": "Boomerang", "desc": "Flies out and carves its way back.",
		"behavior": "boomerang", "damage": 13.0, "cooldown": 1.65, "count": 1,
		"speed": 390.0, "pierce": 99, "lifetime": 3.3, "interval": 0.5, "knockback": 60.0,
		"levels": {3: {"count": 1}, 5: {"count": 1}, 6: {"area": 1.3, "interval": 0.75},
			8: {"count": 1}},
		"evo": {"passive": "move_speed", "name": "Twin Fangs", "desc": "Far-reaching blades that carve through crowds and back.",
			"mult": {"damage": 1.4, "count": 3, "speed": 1.45, "lifetime": 1.3}},
	},
	"orbit": {
		"name": "Aether Orb", "desc": "Orbs circle you, striking foes.",
		"behavior": "orbit", "damage": 11.0, "cooldown": 0.0, "count": 2,
		"area": 1.0, "interval": 0.6, "radius": 56.0, "spin": 2.05, "knockback": 70.0,
		"levels": {2: {"count": 1}, 4: {"count": 1}, 5: {"radius": 1.2},
			6: {"count": 1}, 7: {"flags": {"nova": 1}}, 8: {"count": 1}},
		"evo": {"passive": "magnet", "name": "Sacred Orb", "desc": "A hallowed ring of sigil-carved orbs.",
			"mult": {"damage": 1.30, "interval": 0.80, "count": 2, "area": 1.05, "spin": 1.4}},
	},
	"bolt": {
		"name": "Magic Bolt", "desc": "Arcane bolts fire at the nearest foe.",
		"behavior": "homing", "damage": 16.0, "cooldown": 0.90, "count": 1,
		"speed": 250.0, "pierce": 2, "lifetime": 2.2, "knockback": 45.0,
		"levels": {2: {"count": 1}, 4: {"count": 1}, 5: {"flags": {"split": 1}},
			6: {"pierce": 1}, 8: {"count": 1}},
		"evo": {"passive": "growth", "name": "Arcane Torrent", "desc": "Continuous overlapping stream of bolts at the nearest foe.",
			"mult": {"damage": 1.05, "cooldown": 0.25, "pierce": 2, "speed": 1.12}},
	},
	"aura": {
		"name": "Shuriken", "desc": "Launches spinning shurikens that hover and slice nearby foes.",
		"behavior": "sawblade", "damage": 10.0, "cooldown": 3.2, "count": 2,
		"area": 1.0, "duration": 2.6, "interval": 0.35, "radius": 16.0, "knockback": 35.0,
		"levels": {2: {"count": 1}, 3: {"duration": 0.8}, 4: {"damage": 1.2},
			5: {"count": 1}, 6: {"interval": 0.80}, 7: {"duration": 0.8}, 8: {"count": 2}},
		"evo": {"passive": "regen", "name": "Tempest Star", "desc": "Glowing vortex stars that slow, pull, and shred foes.",
			"mult": {"damage": 1.5, "count": 2, "interval": 0.65, "duration": 1.2},
			"flags": {"slow": 0.55}},
	},
	"fireball": {
		"name": "Fireball", "desc": "A roaring bolt of flame that pierces.",
		"behavior": "linear", "damage": 32.0, "cooldown": 2.15, "count": 1,
		"speed": 325.0, "pierce": 2, "lifetime": 1.85, "area": 1.0, "knockback": 110.0, "aoe": 0.0,
		"levels": {3: {"count": 1}, 4: {"flags": {"aoe": 60.0}}, 5: {"pierce": 1},
			6: {"area": 1.3}, 7: {"flags": {"trail": 1}}},
		"evo": {"passive": "area", "name": "Inferno", "desc": "A colossal fireball that blazes a scorching trail and ignites foes.",
			"mult": {"damage": 1.65, "area": 1.75, "pierce": 3}, "flags": {"aoe": 85.0, "trail": 1, "ignite": 1}},
	},
	"javelin": {
		"name": "Javelin", "desc": "A magic javelin hovers nearby, then dashes through foes.",
		"behavior": "javelin", "damage": 18.0, "cooldown": 2.8, "count": 1,
		"paths": 1, "speed": 230.0, "area": 1.0, "knockback": 100.0,
		"levels": {2: {"paths": 1}, 3: {"paths": 1}, 4: {"speed": 1.2},
			5: {"count": 1}, 6: {"flags": {"jav_burst": 1}}, 7: {"paths": 1}, 8: {"damage": 1.25}},
		"evo": {"passive": "echo", "name": "Valkyrie Lance", "desc": "Blinding lances that streak across the arena like lasers.",
			"mult": {"damage": 1.15, "count": 1, "paths": 1, "speed": 3.8, "cooldown": 0.75},
			"flags": {"laser_dash": 1}},
	},
	"runestone": {
		"name": "Runestone", "desc": "Fires at a foe, then ricochets randomly off enemies and screen edges.",
		"behavior": "ricochet", "damage": 13.0, "cooldown": 1.75, "count": 1,
		"speed": 340.0, "pierce": 3, "lifetime": 3.4, "area": 1.0, "knockback": 75.0,
		"levels": {2: {"pierce": 1}, 3: {"count": 1}, 4: {"speed": 1.18, "pierce": 1},
			5: {"damage": 1.25}, 6: {"flags": {"overcharge": 1}}, 7: {"count": 1}, 8: {"pierce": 2, "damage": 1.2}},
		"evo": {"passive": "duration", "name": "Prism Shatter", "desc": "Prismatic crystals that chain-bounce and split into mini shards.",
			"mult": {"damage": 1.45, "count": 1, "pierce": 4, "speed": 1.25},
			"flags": {"overcharge": 1, "prism_split": 1}},
	},
	"chain_lightning": {
		"name": "Arc Lightning", "desc": "Conjures a bolt at the nearest foe. Gains chain jumps as it levels up.",
		"behavior": "chain_lightning", "damage": 16.0, "cooldown": 1.05, "count": 1,
		"chains": 0, "radius": 240.0, "speed": 60.0, "duration": 4.0, "interval": 0.30,
		"area": 1.0, "knockback": 35.0,
		"levels": {2: {"damage": 1.25}, 3: {"chains": 1}, 4: {"chains": 1, "area": 1.15},
			5: {"cooldown": 0.88, "damage": 1.20}, 6: {"chains": 1},
			7: {"chains": 1, "area": 1.15}, 8: {"chains": 1, "cooldown": 0.86}},
		"evo": {"passive": "echo", "name": "Storm Orb", "desc": "Conjures a slow-moving ball of lightning that zaps nearby foes.",
			"mult": {"damage": 1.35, "cooldown": 4.6, "duration": 0.8, "chains": 2},
			"flags": {"storm_orb": 1}},
	},
	"void_rift": {
		"name": "Void Rift", "desc": "Briefly opens a rift that pulls foes in, marks them (+15% dmg taken), and deals light damage.",
		"behavior": "void_rift", "damage": 16.0, "cooldown": 3.2, "count": 1,
		"radius": 72.0, "duration": 0.65, "interval": 0.40, "speed": 70.0,
		"area": 1.0, "knockback": 0.0,
		"levels": {2: {"area": 1.18}, 3: {"cooldown": 0.88}, 4: {"speed": 1.25, "damage": 1.20},
			5: {"count": 1}, 6: {"area": 1.18, "cooldown": 0.90},
			7: {"damage": 1.25}, 8: {"count": 1, "flags": {"implode": 1}}},
		"evo": {"passive": "magnet", "name": "Event Horizon", "desc": "A sustained singularity that pulses, drags packs inward, and implodes on collapse.",
			"mult": {"damage": 1.35, "area": 1.18, "count": -1, "cooldown": 1.65, "duration": 1.15, "interval": 0.78, "speed": 0.95},
			"flags": {"implode": 1}},
	},
}

# Weapon id -> projectile sheet key used for its visuals.
const WEAPON_SHEET := {
	"knife": "knife", "axe": "axe", "lightning": "lightning", "whip": "whip",
	"holy_water": "flask", "boomerang": "boomerang", "orbit": "orbit",
	"bolt": "bolt", "aura": "aura", "fireball": "fireball", "javelin": "javelin",
	"runestone": "runestone",
	"bow": "bow",
	"chain_lightning": "storm_orb",
	"void_rift": "void_rift",
}

# Human-readable text for behaviour flags, shown on level-up cards so the
# player can tell what a new mechanic actually does.
const FLAG_DESC := {
	"ricochet": "Ricochets off the arena edges",
	"double_strike": "Each bolt strikes twice",
	"chain": "Chains to a 2nd nearby foe",
	"both_sides": "Fires a wave forward and behind you",
	"lifesteal": "Heals you for a share of damage dealt",
	"blessed_font": "Spreads in a wide ring and ticks faster",
	"split": "Splits into shards on the first hit",
	"nova": "Orbs emit periodic nova pulses",
	"holy_burst": "Unleashes periodic holy bursts",
	"jav_burst": "Emits a shockwave when changing targets",
	"laser_dash": "Streaks at laser speed, leaving a searing beam",
	"trail": "Leaves a burning trail behind it",
	"overcharge": "Final bounce bursts in a shockwave",
	"prism_split": "Bounces split off mini ricochet shards",
	"arrow_rain": "First hit rains 3 falling energy arrows",
	"storm_orb": "Conjures a drifting ball of lightning that zaps nearby foes",
	"ignite": "Ignites foes; killed burning foes explode in a fiery blast",
	"implode": "Collapses in a gravity burst when it expires",
	"slow": "Slows foes inside",
	"aoe": "Explodes on impact",
}

# Human-readable names for the non-flag level bonuses (the ones that are a
# plain multiplier rather than a behaviour flag), so the level-up card can name
# the mechanic instead of showing a raw dictionary key.
const LEVEL_BONUS_DESC := {
	"area": "Area",
	"radius": "Orb radius",
	"chains": "Chain jumps",
	"speed": "Projectile speed",
	"interval": "Interval",
	"knockback": "Knockback",
	"lifetime": "Flight time",
}

# ---------------------------------------------------------------------------
# Global Elemental Cores & Reactions (Phase 1 — 2 dedicated slots, all weapons)
# ---------------------------------------------------------------------------
const ELEMENT_CORE_MAX := 2
const ELEMENT_ORDER := ["fire", "frost", "lightning", "poison", "void"]

const ELEMENTS := {
	"fire": {
		"name": "Fire Core", "short": "FIR", "element": true,
		"color": Color(1.0, 0.45, 0.15),
		"desc": "Ignites foes; killed burning foes explode in a fiery blast that chains through packs.",
	},
	"frost": {
		"name": "Frost Core", "short": "FRS", "element": true,
		"color": Color(0.45, 0.85, 1.0),
		"desc": "Chills & flash-freezes foes; killing frosted foes shatters them into 4 piercing ice shards.",
	},
	"lightning": {
		"name": "Lightning Core", "short": "LTN", "element": true,
		"color": Color(1.0, 0.92, 0.30),
		"desc": "Shocks foes and arcs a jagged lightning bolt to +1 nearby enemy for 55% damage.",
	},
	"poison": {
		"name": "Poison Core", "short": "PSN", "element": true,
		"color": Color(0.42, 0.92, 0.32),
		"desc": "Poisons foes; killed poisoned foes burst into a lingering toxic plague cloud.",
	},
	"void": {
		"name": "Void Core", "short": "VOD", "element": true,
		"color": Color(0.72, 0.38, 1.0),
		"desc": "Marks foes (+15% dmg taken) and periodically spawns a Gravity Well that clumps enemies.",
	},
}

const ELEMENT_REACTIONS := {
	"frost+lightning": {
		"id": "shatter", "name": "SHATTER", "radius": 75.0, "mult": 1.8,
		"color": Color(0.55, 0.92, 1.0),
		"desc": "Frost + Lightning: 75px AoE shatter burst with heavy knockback.",
	},
	"fire+poison": {
		"id": "combust", "name": "COMBUST", "radius": 68.0, "mult": 1.2,
		"color": Color(1.0, 0.52, 0.18),
		"desc": "Fire + Poison: fiery blast scaling with Poison stacks that spreads Burn.",
	},
	"fire+frost": {
		"id": "melt", "name": "MELT", "radius": 0.0, "mult": 2.2,
		"color": Color(1.0, 0.72, 0.45),
		"desc": "Fire + Frost: 2.2x single-target burst damage.",
	},
	"lightning+void": {
		"id": "singularity", "name": "SINGULARITY", "radius": 90.0, "mult": 1.1,
		"color": Color(0.78, 0.50, 1.0),
		"desc": "Void + Lightning: pulls nearby foes inward and zaps them.",
	},
	"poison+void": {
		"id": "blight", "name": "BLIGHT", "radius": 80.0, "mult": 1.0,
		"color": Color(0.50, 0.95, 0.55),
		"desc": "Void + Poison: spreads active Poison stacks to nearby enemies.",
	},
	"fire+lightning": {
		"id": "overload", "name": "OVERLOAD", "radius": 65.0, "mult": 1.5,
		"color": Color(1.0, 0.80, 0.25),
		"desc": "Fire + Lightning: explosive shock blast with massive knockback.",
	},
}


static func reaction_for(a: String, b: String) -> Dictionary:
	if a.is_empty() or b.is_empty() or a == b:
		return {}
	var key := (a + "+" + b) if a < b else (b + "+" + a)
	return ELEMENT_REACTIONS.get(key, {})

# ---------------------------------------------------------------------------
# World Shrines (Phase 2 — Touch-to-Activate Risk / Reward Events)
# ---------------------------------------------------------------------------
const SHRINE_CAPTURE_TIME := 0.0
const SHRINE_RADIUS := 36.0
const SHRINE_DECAY_RATE := 0.0
const SHRINE_DESPAWN_TIME := 75.0
const SHRINE_SPAWN_MIN_DIST := 560.0
const SHRINE_SPAWN_MAX_DIST := 760.0
const SHRINE_ORDER := ["blood_altar", "greed_obelisk", "forge_anvil"]

const SHRINES := {
	"blood_altar": {
		"name": "Blood Altar",
		"indicator": "ALTAR",
		"color": Color(0.95, 0.22, 0.28),
		"capture_time": SHRINE_CAPTURE_TIME,
		"radius": SHRINE_RADIUS,
		"hp_cost_ratio": 0.25,
		"might_bonus": 0.18,
		"desc": "Sacrifice 25% current HP (min 1) for +18% permanent Might.",
	},
	"greed_obelisk": {
		"name": "Greed Obelisk",
		"indicator": "OBELISK",
		"color": Color(1.0, 0.85, 0.22),
		"capture_time": SHRINE_CAPTURE_TIME,
		"radius": SHRINE_RADIUS,
		"elite_count": 3,
		"gold_mult": 3,
		"desc": "Summons 3 Elites with 3x Gold drops and a guaranteed Chest on the last.",
	},
	"forge_anvil": {
		"name": "Forge Anvil",
		"indicator": "FORGE",
		"color": Color(1.0, 0.58, 0.20),
		"capture_time": SHRINE_CAPTURE_TIME,
		"radius": SHRINE_RADIUS,
		"swarm_count": 10,
		"desc": "Survive a fast swarm ring to forge a Global Elemental Core (max 2).",
	},
}

# ---------------------------------------------------------------------------
# Passives — max level 5 each
# ---------------------------------------------------------------------------
const WEAPON_MAX := 50
const PASSIVE_MAX := 25
const PASSIVES := {
	"might": {"name": "Might", "desc": "+12% damage per rank."},
	"armor": {"name": "Armor", "desc": "Reduce damage taken by 1 per rank."},
	"max_hp": {"name": "Max HP", "desc": "+25 max health per rank."},
	"regen": {"name": "Regen", "desc": "Recover +0.3 HP/s per rank."},
	"move_speed": {"name": "Move Speed", "desc": "+8% movement speed per rank."},
	"magnet": {"name": "Magnet", "desc": "+25% pickup range per rank."},
	"cooldown": {"name": "Cooldown", "desc": "-6% weapon cooldowns per rank."},
	"area": {"name": "Area", "desc": "+10% attack area per rank."},
	"luck": {"name": "Luck", "desc": "+3% crit chance and better drops per rank."},
	"growth": {"name": "Growth", "desc": "+8% experience gained per rank."},
	"duration": {"name": "Sun Dial", "desc": "+15% effect and pool duration per rank."},
	"echo": {"name": "Echo Ring", "desc": "+1 projectile/attack count at ranks 2 and 5 (max +2)."},
}

const MAX_WEAPONS := 6
const MAX_PASSIVES := 6

# ---------------------------------------------------------------------------
# Meta-progression — permanent upgrades bought with total_gold in the shop.
# "icon" is a passive id whose icon is reused in the shop UI.
# Next-rank cost = base_cost + cost_step * current_rank.
# ---------------------------------------------------------------------------
const META_UPGRADES := {
	"vigor": {"name": "Vigor", "desc": "+10 max health per rank.", "max": 5, "base_cost": 40, "cost_step": 45, "icon": "max_hp"},
	"power": {"name": "Power", "desc": "+4% damage per rank.", "max": 5, "base_cost": 60, "cost_step": 60, "icon": "might"},
	"plating": {"name": "Plating", "desc": "+1 armor per rank.", "max": 5, "base_cost": 80, "cost_step": 70, "icon": "armor"},
	"swiftness": {"name": "Swiftness", "desc": "+3% move speed per rank.", "max": 5, "base_cost": 50, "cost_step": 50, "icon": "move_speed"},
	"greed": {"name": "Greed", "desc": "+15 starting gold per rank.", "max": 5, "base_cost": 30, "cost_step": 35, "icon": "luck"},
	"mastery": {"name": "Mastery", "desc": "Start with your weapon +1 level per rank.", "max": 5, "base_cost": 100, "cost_step": 90, "icon": "cooldown"},
}

# ---------------------------------------------------------------------------
# Pickups / gems
# ---------------------------------------------------------------------------
const GEM_TIERS := [
	{"type": "gem_blue", "value": 1},
	{"type": "gem_green", "value": 3},
	{"type": "gem_red", "value": 10},
	{"type": "gem_purple", "value": 50},
]
const HEART_HEAL := 30.0
const MEAT_HEAL := 60.0

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
const MAP_SPRITE_FOLDERS := {
	"Grass": "grasslands",
	"Dungeon": "dungeon",
	"Snow": "frozen_wastes",
	"Sand": "scorched_sands",
	"CrystalCaves": "crystal_caves",
	"Hell": "the_pyre",
}
static var _unit_folder_cache: Dictionary = {}


static func _ensure_unit_folder_cache() -> void:
	if not _unit_folder_cache.is_empty():
		return
	for map_id in MAP_SPRITE_FOLDERS:
		var folder: String = MAP_SPRITE_FOLDERS[map_id]
		for sec in MAP_SPAWN_SECTIONS.get(map_id, []):
			for eid in sec.get("pool", []):
				_unit_folder_cache["e:" + str(eid)] = folder
			for elid in sec.get("dedicated_elites", []):
				_unit_folder_cache["el:" + str(elid)] = folder
		for b in MAP_BOSS_SCHEDULES.get(map_id, []):
			_unit_folder_cache["b:" + str(b.get("id", ""))] = folder


static func enemy_sheet_path(id: String) -> String:
	_ensure_unit_folder_cache()
	if ELITES.has(id):
		var folder: String = str(_unit_folder_cache.get("el:" + id, "grasslands"))
		return SPRITES_DIR + "/Elites/%s/Elite_%s.png" % [folder, id]
	var folder: String = str(_unit_folder_cache.get("e:" + id, "grasslands"))
	return SPRITES_DIR + "/Enemies/%s/Enemy_%s.png" % [folder, id]


## Lookup stats for either an ordinary enemy or a dedicated elite champion.
static func enemy_data(id: String) -> Dictionary:
	if ELITES.has(id):
		var d: Dictionary = ELITES[id].duplicate()
		d["dedicated_elite"] = true
		return d
	return ENEMIES[id].duplicate()


static func boss_sheet_path(id: String) -> String:
	_ensure_unit_folder_cache()
	var folder: String = str(_unit_folder_cache.get("b:" + id, "grasslands"))
	return SPRITES_DIR + "/Bosses/%s/Boss_%s.png" % [folder, id]


static func hero_sheet_path(id: String) -> String:
	return HEROES[id]["file"]


## Index of a map id in MAP_ORDER (-1 when the id is unknown).
static func map_index(map_id: String) -> int:
	return MAP_ORDER.find(map_id)


static func weapon_icon_index(id: String) -> int:
	return WEAPON_ICON_ORDER.find(id)


## Flat index into ICON_SHEET. Passives live on row 1, so they are offset by the
## weapon row length — returning 0..9 here used to make every passive draw the
## weapon icon at the same column.
static func passive_icon_index(id: String) -> int:
	var i := PASSIVE_ICON_ORDER.find(id)
	return -1 if i < 0 else WEAPON_ICON_ORDER.size() + i


## Dedicated 16x16 PNG for a weapon id ("" when unknown).
static func weapon_icon_path(id: String, evolved := false) -> String:
	if evolved and WEAPON_EVO_ICON_FILES.has(id):
		return str(WEAPON_EVO_ICON_FILES[id])
	return str(WEAPON_ICON_FILES.get(id, ""))


## Dedicated 16x16 PNG for a passive id ("" when unknown).
static func passive_icon_path(id: String) -> String:
	return str(PASSIVE_ICON_FILES.get(id, ""))


## Final stats for a weapon at a given level (pre global-stat multipliers).
## Level scaling: +18% damage, -5% cooldown, +6% area per level beyond 1.
static func weapon_stats(id: String, lvl: int, evo: bool) -> Dictionary:
	var w: Dictionary = WEAPONS[id]
	var base_steps := mini(maxi(lvl - 1, 0), 7)
	var over := maxi(0, lvl - 8)
	# Aura grows only on its explicit area milestones (at most 3 steps while
	# leveling) so the field stays compact and readable.
	var auto_area := 1.0 if str(w["behavior"]) == "aura" else ((1.0 + 0.06 * float(base_steps)) * minf(1.65, 1.0 + 0.03 * float(over)))
	var cd_mult := maxf(0.30, (1.0 - 0.05 * float(base_steps)) * pow(0.97, float(over)))
	var dmg_mult := (1.0 + 0.18 * float(base_steps)) * pow(1.12, float(over))
	var s := {
		"behavior": w["behavior"],
		"damage": float(w["damage"]) * dmg_mult,
		"cooldown": float(w["cooldown"]) * cd_mult,
		"count": int(w.get("count", 1)),
		"paths": int(w.get("paths", 1)),
		"area": float(w.get("area", 1.0)) * auto_area,
		"speed": float(w.get("speed", 400.0)),
		"pierce": int(w.get("pierce", 1)),
		"chains": int(w.get("chains", 0)),
		"knockback": float(w.get("knockback", 60.0)),
		"lifetime": float(w.get("lifetime", 1.5)),
		"interval": float(w.get("interval", 0.5)),
		"radius": float(w.get("radius", 50.0)),
		"spin": float(w.get("spin", 2.5)),
		"duration": float(w.get("duration", 3.0)),
		"aoe": float(w.get("aoe", 0.0)),
	}
	if over >= 5:
		var over_tier := mini(int(over / 5.0), 3)
		var beh := str(w["behavior"])
		if beh in ["nearest", "linear", "lob", "homing"]:
			s["pierce"] = int(s["pierce"]) + over_tier
		elif beh != "aura" and beh != "orbit":
			s["count"] = int(s["count"]) + over_tier
	for key in w.get("levels", {}):
		if lvl >= int(key):
			var bonus: Dictionary = w["levels"][key]
			for k in bonus:
				var v = bonus[k]
				match k:
					"count", "pierce", "paths", "chains":
						s[k] = int(s[k]) + int(v)
					"duration":
						s[k] = float(s[k]) + float(v)
					# Behaviour flags granted by a level-up (ricochet, chain,
					# lifesteal, ...). Merged into the top-level stats so the
					# existing `stats.has("lifesteal")` style checks just work.
					# Evolution flags are applied afterwards and win.
					"flags":
						for fk in v:
							s[fk] = v[fk]
					_:
						s[k] = float(s[k]) * float(v)
	if evo:
		var e: Dictionary = w["evo"]
		for k in e.get("mult", {}):
			var v = e["mult"][k]
			match k:
				"count", "pierce", "paths", "chains":
					s[k] = int(s[k]) + int(v)
				"duration":
					s[k] = float(s[k]) + float(v)
				_:
					s[k] = float(s[k]) * float(v)
		for k in e.get("flags", {}):
			s[k] = e["flags"][k]
	return s


## Describe what upgrading `id` from `from_lvl` to `from_lvl + 1` gives, so the
## level-up card can communicate the upgrade benefit instead of just repeating
## the weapon's flavor description. Combines the per-level base scaling with any
## explicit `levels` bonus at the target level.
static func weapon_upgrade_desc(id: String, from_lvl: int) -> String:
	var w: Dictionary = WEAPONS[id]
	var to_lvl := from_lvl + 1
	var parts := PackedStringArray()
	if to_lvl > 8:
		var beh := str(w["behavior"])
		if beh == "aura":
			parts.append("Damage +12%")
		else:
			parts.append("Damage +12%, cooldown -3%, area +3%")
		var over := to_lvl - 8
		if over % 5 == 0 and over <= 15:
			if beh in ["nearest", "linear", "lob", "homing"]:
				parts.append("Pierce +1")
			elif beh != "aura" and beh != "orbit":
				parts.append("Count +1")
	elif to_lvl >= 2:
		if str(w["behavior"]) == "aura":
			parts.append("Damage +18%")
		else:
			parts.append("Damage +18%, cooldown -5%, area +6%")
	var bonus := _level_bonus(w, to_lvl)
	for k in bonus:
		var v = bonus[k]
		match k:
			"count": parts.append("Count +%d" % v)
			"pierce": parts.append("Pierce +%d" % v)
			"paths": parts.append("Dashes +%d" % v)
			"duration": parts.append("Duration +%ss" % _fmt_secs(v))
			"area": parts.append("Attack area ×%s" % _fmt_mult(v))
			"damage": parts.append("Damage ×%s" % _fmt_mult(v))
			"cooldown": parts.append("Cooldown ×%s" % _fmt_mult(v))
			"flags":
				for fk in v:
					parts.append(_flag_desc(str(fk), v[fk]))
			_: parts.append("%s ×%s" % [_level_bonus_label(w, str(k)), _fmt_mult(v)])
	if parts.is_empty():
		return str(w["desc"])
	var out := ""
	for i in parts.size():
		if i > 0:
			out += ", "
		out += parts[i]
	return out


## Short, readable names for the weapon behaviours. Used by the hover
## tooltip so the player can read what a weapon does at a glance.
const BEHAVIOR_DESC := {
	"nearest": "Rapid line where you face",
	"lob": "Lobbed arc",
	"strike": "Random strikes on screen",
	"whip": "Sweeping crescent arc toward nearest foe",
	"pool": "Burning ring around you",
	"boomerang": "Out and back",
	"orbit": "Orbiting shields",
	"homing": "Targets the nearest foe",
	"aura": "Damage field around you",
	"linear": "Piercing bolt",
	"javelin": "Hovers nearby, then dashes through foes",
}


## The live stat block of a weapon at `lvl` (and evolution state), as short
## readable lines. The hover tooltip shows these so the player can read the
## numbers the weapon actually uses right now, not just its flavour text.
static func weapon_stat_lines(id: String, lvl: int, evo: bool) -> Array:
	var w: Dictionary = WEAPONS[id]
	var s := weapon_stats(id, lvl, evo)
	var behavior := str(w["behavior"])
	var lines: Array = []

	lines.append("Damage: %s" % _fmt_num(s["damage"]))
	if float(s["cooldown"]) > 0.0:
		lines.append("Cooldown: %ss" % _fmt_secs(s["cooldown"]))
	if not is_equal_approx(float(s["area"]), 1.0):
		lines.append("Area: x%s" % _fmt_mult(s["area"]))

	match behavior:
		"nearest", "linear":
			lines.append("Speed: %d" % int(s["speed"]))
			lines.append("Pierce: %d" % int(s["pierce"]))
			lines.append("Lifetime: %ss" % _fmt_secs(s["lifetime"]))
			lines.append("Knockback: %d" % int(s["knockback"]))
		"lob":
			lines.append("Pierce: %d" % int(s["pierce"]))
			lines.append("Lifetime: %ss" % _fmt_secs(s["lifetime"]))
			lines.append("Knockback: %d" % int(s["knockback"]))
		"strike":
			lines.append("Radius: %dpx" % int(round(26.0 * float(s["area"]))))
			lines.append("Knockback: %d" % int(s["knockback"]))
		"chain_lightning":
			lines.append("Chains: %d" % int(s["chains"]))
			lines.append("Range: %dpx" % int(round(float(s["radius"]) * minf(1.4, float(s["area"])))))
			lines.append("Knockback: %d" % int(s["knockback"]))
		"void_rift":
			lines.append("Rifts: %d" % int(s["count"]))
			lines.append("Radius: %dpx" % int(round(float(s["radius"]) * float(s["area"]))))
			lines.append("Duration: %ss" % _fmt_secs(s["duration"]))
			lines.append("Tick interval: %ss" % _fmt_secs(s["interval"]))
		"whip":
			lines.append("Knockback: %d" % int(s["knockback"]))
		"pool":
			lines.append("Burn duration: %ss" % _fmt_secs(s["duration"]))
			lines.append("Tick interval: %ss" % _fmt_secs(s["interval"]))
		"boomerang":
			lines.append("Speed: %d" % int(s["speed"]))
			lines.append("Re-hit interval: %ss" % _fmt_secs(s["interval"]))
			lines.append("Lifetime: %ss" % _fmt_secs(s["lifetime"]))
		"orbit":
			lines.append("Orbs: %d" % int(s["count"]))
			lines.append("Orbit radius: %dpx" % int(s["radius"]))
			lines.append("Spin: %s" % _fmt_num(s["spin"]))
			lines.append("Re-hit interval: %ss" % _fmt_secs(s["interval"]))
		"homing":
			lines.append("Speed: %d" % int(s["speed"]))
			lines.append("Pierce: %d" % int(s["pierce"]))
			lines.append("Lifetime: %ss" % _fmt_secs(s["lifetime"]))
		"aura":
			lines.append("Radius: %dpx" % int(round(float(s["radius"]) * float(s["area"]))))
			lines.append("Tick interval: %ss" % _fmt_secs(s["interval"]))
		"javelin":
			lines.append("Javelins: %d" % int(s["count"]))
			lines.append("Dashes: %d" % int(s["paths"]))
			lines.append("Speed: %d" % int(s["speed"]))
			lines.append("Knockback: %d" % int(s["knockback"]))

	# Behaviour flags (ricochet, chain, lifesteal, ...). A flag that is
	# present but zero (the base `aoe` slot, an unset slow) is not a
	# mechanic and must not show up as "Explodes on impact (0px)".
	for fk in FLAG_DESC:
		if not s.has(fk):
			continue
		var v = s[fk]
		if float(v) == 0.0:
			continue
		lines.append(_flag_desc(str(fk), v))
	return lines


## The level milestones a weapon has unlocked by `lvl`, as readable lines.
## The hover tooltip shows these so the player can see which mechanics are
## currently active, not only the raw numbers.
static func weapon_milestone_lines(id: String, lvl: int) -> Array:
	var w: Dictionary = WEAPONS[id]
	var lines: Array = []
	if not w.has("levels"):
		return lines
	var levels: Dictionary = w["levels"]
	for key in levels:
		var l := int(key)
		if l > lvl:
			continue
		var bonus: Dictionary = levels[key]
		for k in bonus:
			var v = bonus[k]
			match k:
				"count":
					lines.append("Lv%d: Count +%d" % [l, int(v)])
				"pierce":
					lines.append("Lv%d: Pierce +%d" % [l, int(v)])
				"paths":
					lines.append("Lv%d: Dashes +%d" % [l, int(v)])
				"duration":
					lines.append("Lv%d: Duration +%ss" % [l, _fmt_secs(v)])
				"flags":
					for fk in v:
						lines.append("Lv%d: %s" % [l, _flag_desc(str(fk), v[fk])])
				_:
					lines.append("Lv%d: %s x%s" % [l, _level_bonus_label(w, str(k)), _fmt_mult(v)])
	return lines


## What a passive does at the given rank, as one readable line. Mirrors the
## per-rank values in PASSIVES so the tooltip never drifts from the data.
static func passive_value_text(id: String, rank: int) -> String:
	match id:
		"might": return "+%d%% damage" % int(round(12.0 * rank))
		"armor": return "-%d damage taken" % rank
		"max_hp": return "+%d max health" % int(25.0 * rank)
		"regen": return "+%.1f HP/s" % (0.3 * float(rank))
		"move_speed": return "+%d%% movement speed" % int(round(8.0 * rank))
		"magnet": return "+%d%% pickup range" % int(round(25.0 * rank))
		"cooldown": return "-%d%% weapon cooldowns" % int(round(6.0 * rank))
		"area": return "+%d%% attack area" % int(round(10.0 * rank))
		"luck": return "+%d%% crit chance" % int(round(3.0 * rank))
		"growth": return "+%d%% experience gained" % int(round(8.0 * rank))
	return ""


## The explicit `levels` bonus granted when reaching `lvl`, or an empty
## dictionary. GDScript keeps the literal key type of a dictionary, so the
## tables use integer keys while some lookups arrive as strings -- accept
## both, otherwise the level-up card silently drops every milestone.
static func _level_bonus(w: Dictionary, lvl: int) -> Dictionary:
	if not w.has("levels"):
		return {}
	var levels: Dictionary = w["levels"]
	if levels.has(lvl):
		return levels[lvl]
	if levels.has(str(lvl)):
		return levels[str(lvl)]
	return {}


## Readable one-liner for a behaviour flag, with the value spelled out where
## it matters (slow %, lifesteal %, explosion radius).
static func _flag_desc(fk: String, value) -> String:
	var base: String = str(FLAG_DESC.get(fk, fk))
	match fk:
		"slow":
			return "%s %d%%" % [base, int(round((1.0 - float(value)) * 100.0))]
		"lifesteal":
			return "%s (%d%%)" % [base, int(round(float(value) * 100.0))]
		"aoe":
			return "%s (%dpx)" % [base, int(value)]
	return base


## Human-readable name for a non-flag level bonus (area, interval, radius...).
static func _level_bonus_label(w: Dictionary, key: String) -> String:
	match key:
		"interval":
			match str(w.get("behavior", "")):
				"boomerang": return "Re-hit interval"
				"aura": return "Tick interval"
			return "Interval"
		"radius": return "Orb radius"
	return str(LEVEL_BONUS_DESC.get(key, key.capitalize()))


## "1.30" -> "1.3", "1.00" -> "1" (trim the noise from multiplier labels).
static func _fmt_mult(v) -> String:
	return ("%.2f" % float(v)).trim_suffix("0").trim_suffix(".")


## Duration label: whole seconds without the ".0".
static func _fmt_secs(v) -> String:
	var f := float(v)
	if is_equal_approx(f, round(f)):
		return "%d" % int(f)
	return "%.1f" % f


## Number label for stat lines: whole numbers stay whole, the rest get one
## decimal ("12", "12.3").
static func _fmt_num(v) -> String:
	var f := float(v)
	if absf(f - roundf(f)) < 0.05:
		return "%d" % int(roundf(f))
	return "%.1f" % f


const EVO_PASSIVE_MIN := 3

static func evolution_ready(id: String, weapons: Dictionary, evolved: Dictionary, passives: Dictionary) -> bool:
	if evolved.has(id):
		return false
	if int(weapons.get(id, 0)) < 8:
		return false
	var e: Dictionary = WEAPONS[id]["evo"]
	return int(passives.get(e["passive"], 0)) >= EVO_PASSIVE_MIN


## XP needed to go from `level` to `level + 1`.
static func xp_for_level(level: int) -> int:
	return int(5.0 + 8.0 * float(level - 1) + 1.25 * pow(float(level - 1), 2.20))


## Best gem tier for a raw xp value.
static func gem_tier_for(value: int) -> String:
	var best: String = "gem_blue"
	for t in GEM_TIERS:
		if value >= int(t["value"]):
			best = t["type"]
	return best


static func gem_value_of(type: String) -> int:
	for t in GEM_TIERS:
		if t["type"] == type:
			return int(t["value"])
	return 1


## Split a raw xp amount into gem drops (largest tiers first, max 6 gems).
static func split_gems(xp: int) -> Array:
	var out: Array = []
	var remaining := xp
	var tiers := [50, 10, 3, 1]
	for v in tiers:
		while remaining >= v and out.size() < 6:
			out.append(gem_tier_for(v))
			remaining -= v
	if remaining > 0 and not out.is_empty():
		out.append(gem_tier_for(mini(remaining, 1)))
	return out


## Global difficulty multipliers at a given run time (seconds).
## Tuned so trash stays killable mid-run and the late spike lands after
## minute 10: minute 5 ~x3.5 HP, minute 10 ~x6, minute 15 ~x11.25.
## These multiply the BASE stat of every enemy; the per-section tier
## multipliers from `section_scale()` stack on top of them, so an id that
## returns in a later era comes back tougher.
static func difficulty(minute: float) -> Dictionary:
	var hp := 1.0 + 0.5 * minute + maxf(0.0, (minute - 10.0)) * 0.55
	var dmg := 1.0 + 0.06 * minute
	var spd := minf(1.2, 1.0 + 0.008 * minute)
	if minute > 15.0:
		var overtime := minute - 15.0
		hp *= pow(1.18, overtime)
		dmg *= pow(1.08, overtime)
		spd = minf(1.45, 1.0 + 0.008 * minute + 0.012 * overtime)
	return {"hp": hp, "dmg": dmg, "spd": spd}


## Spawn sections for a map id (falls back to default SPAWN_SECTIONS).
static func sections_for_map(map_id: String) -> Array:
	if MAP_SPAWN_SECTIONS.has(map_id):
		return MAP_SPAWN_SECTIONS[map_id]
	return SPAWN_SECTIONS


## Boss schedule for a map id (falls back to default BOSS_SCHEDULE).
static func boss_schedule_for_map(map_id: String) -> Array:
	if MAP_BOSS_SCHEDULES.has(map_id):
		return MAP_BOSS_SCHEDULES[map_id]
	return BOSS_SCHEDULE


## Timed events tailored to the map's roster at each event timestamp.
static func events_for_map(map_id: String) -> Array:
	if not MAP_SPAWN_SECTIONS.has(map_id):
		return EVENTS.duplicate(true)
	var out: Array = []
	for ev in EVENTS:
		var copy: Dictionary = ev.duplicate(true)
		var etype := str(copy["type"])
		var t := float(copy["t"])
		if etype == "ring" or etype == "rush" or etype == "swarm":
			var sec: Dictionary = section_for_minute(t / 60.0, map_id)
			var pool: Array = sec.get("pool", [])
			if not pool.is_empty():
				# Deterministic thematic pick from the current era's pool.
				copy["id"] = str(pool[int(t / 60.0) % pool.size()])
		elif etype == "boss":
			# Only Dungeon uses the extra Reaper hunts; other maps already have
			# dedicated 3-boss schedules and get an elite wave instead.
			if map_id != "Dungeon":
				copy = {"t": t, "type": "elite_wave", "count": 3}
		out.append(copy)
	return out


## Index of the spawn section that covers `minute`.
static func section_index_for_minute(minute: float, map_id := "") -> int:
	var sections := sections_for_map(map_id)
	for i in sections.size():
		var s: Dictionary = sections[i]
		if minute < float(s["end"]):
			return i
	return sections.size() - 1


## The spawn section that covers `minute`.
static func section_for_minute(minute: float, map_id := "") -> Dictionary:
	var sections := sections_for_map(map_id)
	return sections[section_index_for_minute(minute, map_id)]


## Seconds since the section started (used for the carry-over roster).
static func section_elapsed(section: Dictionary, t: float) -> float:
	return t - float(section.get("start", 0.0)) * 60.0


## Roster of a section: its own pool plus the carry-over ids while those are
## still active. `elapsed` is the number of seconds since the section began.
static func section_pool(section: Dictionary, elapsed: float) -> Array:
	var pool: Array = []
	for id in section.get("pool", []):
		pool.append(str(id))
	var carry_time := float(section.get("carry_time", 0.0))
	if carry_time > 0.0 and elapsed < carry_time:
		for id in section.get("carry", []):
			var sid := str(id)
			if not pool.has(sid):
				pool.append(sid)
	return pool


## Full roster (pool + carry-over) without the time filter -- used for
## elite picks, which may always use the previous era's leftovers.
static func section_roster(section: Dictionary) -> Array:
	var pool: Array = []
	for id in section.get("pool", []):
		pool.append(str(id))
	for id in section.get("carry", []):
		var sid := str(id)
		if not pool.has(sid):
			pool.append(sid)
	return pool


## Per-tier stat multipliers of a section (hp/dmg/spd/xp).
static func section_scale(section: Dictionary) -> Dictionary:
	return {
		"hp": float(section.get("hp", 1.0)),
		"dmg": float(section.get("dmg", 1.0)),
		"spd": float(section.get("spd", 1.0)),
		"xp": float(section.get("xp", 1.0)),
	}


## Elite multipliers of a section (hp/dmg).
static func section_elite_scale(section: Dictionary) -> Dictionary:
	return {
		"hp": float(section.get("elite_hp", 12.0)),
		"dmg": float(section.get("elite_dmg", 1.5)),
	}


## Is this one of the weakest enemy ids? They may only spawn in the first
## sections -- the late game is made of tougher foes.
static func is_weak_id(id: String) -> bool:
	return WEAK_IDS.has(id)


## Enemies per second a section aims for (batch / interval).
static func section_rate(section: Dictionary) -> float:
	return float(section.get("batch", 1)) / maxf(0.05, float(section.get("interval", 1.0)))


static func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]
