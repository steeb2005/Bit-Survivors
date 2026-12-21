class_name Ground
extends TileMapLayer
## Infinite scrolling ground: fills chunk windows around the player with
## random seamless ground variants + noise-placed decoration tiles.
##
## Most biomes use a plain 4x2 tilesheet (row 0 = ground, row 1 = decor).
## Crystal Caves is different: its floor sheet is a single row of 8 slate
## variants with no decor row, so the cavern is dressed with standalone
## crystal and speckle sprites instead of tiles. Those sprites are pure
## decoration -- no collision shape, no static body, no navigation -- so the
## player roams the caves freely.

const CHUNK := 24          # tiles per chunk side
const FILL_RADIUS := 2     # chunks filled around the player's chunk
const CULL_RADIUS := FILL_RADIUS + 1  # chunks beyond this distance are unloaded
const CHUNKS_PER_FRAME := 2           # max off-screen chunks generated per physics tick
const CHUNK_FRAME_BUDGET_MSEC := 4    # time budget for incremental chunk streaming
const DECOR_CHANCE := 0.032
const PROPS_DIR := "res://assets/sprites/Props/"
const BreakablePropScript = preload("res://scripts/entities/breakable_prop.gd")

const BIOME_PROPS := {
	"Grass": [
		PROPS_DIR + "grass_tree_oak.png",
		PROPS_DIR + "grass_tree_round.png",
		PROPS_DIR + "grass_tree_pine.png",
		PROPS_DIR + "grass_sapling.png",
		PROPS_DIR + "grass_stump.png",
		PROPS_DIR + "grass_log.png",
		PROPS_DIR + "grass_bush.png",
		PROPS_DIR + "grass_berry_bush.png",
		PROPS_DIR + "grass_flower_white.png",
		PROPS_DIR + "grass_flower_pink.png",
		PROPS_DIR + "grass_flower_yellow.png",
		PROPS_DIR + "grass_flower_blue.png",
		PROPS_DIR + "grass_mushroom.png",
		PROPS_DIR + "grass_mushrooms.png",
		PROPS_DIR + "grass_rock_small.png",
		PROPS_DIR + "grass_rock_med.png",
		PROPS_DIR + "grass_rock_moss.png",
		PROPS_DIR + "grass_sign.png",
	],
	"Dungeon": [
		PROPS_DIR + "dungeon_altar.png",
		PROPS_DIR + "dungeon_slime_puddle.png",
		PROPS_DIR + "dungeon_skull.png",
		PROPS_DIR + "dungeon_bones.png",
		PROPS_DIR + "dungeon_bone_pile.png",
		PROPS_DIR + "dungeon_skeleton.png",
	],
	"Snow": [
		PROPS_DIR + "snow_pine_sm.png",
		PROPS_DIR + "snow_pine_lg.png",
		PROPS_DIR + "snow_tree_bare.png",
		PROPS_DIR + "snow_stump.png",
		PROPS_DIR + "snow_log.png",
		PROPS_DIR + "snow_bush.png",
		PROPS_DIR + "snow_ice_chip.png",
		PROPS_DIR + "snow_snowman.png",
		PROPS_DIR + "snow_sign.png",
		PROPS_DIR + "snow_rock_sm.png",
		PROPS_DIR + "snow_rock_md.png",
		PROPS_DIR + "snow_rock_lg.png",
		PROPS_DIR + "snow_bone.png",
		PROPS_DIR + "snow_skull.png",
		PROPS_DIR + "snow_bone_pile.png",
	],
	"Sand": [
		PROPS_DIR + "sand_palm_tall.png",
		PROPS_DIR + "sand_palm_short.png",
		PROPS_DIR + "sand_cactus_sm.png",
		PROPS_DIR + "sand_cactus_md.png",
		PROPS_DIR + "sand_cactus_lg.png",
		PROPS_DIR + "sand_cactus_bloom.png",
		PROPS_DIR + "sand_bush_flower.png",
		PROPS_DIR + "sand_tumbleweed.png",
		PROPS_DIR + "sand_rock_sm.png",
		PROPS_DIR + "sand_rock_md.png",
		PROPS_DIR + "sand_rock_lg.png",
		PROPS_DIR + "sand_bone.png",
		PROPS_DIR + "sand_ox_skull.png",
		PROPS_DIR + "sand_skeleton.png",
		PROPS_DIR + "sand_sign.png",
	],
	"CrystalCaves": [
		PROPS_DIR + "crystal_cluster_a.png",
		PROPS_DIR + "crystal_cluster_b.png",
		PROPS_DIR + "crystal_cluster_c.png",
		PROPS_DIR + "crystal_aqua.png",
		PROPS_DIR + "crystal_amethyst_lg.png",
		PROPS_DIR + "crystal_amethyst_xl.png",
		PROPS_DIR + "crystal_pickaxe_rock.png",
		PROPS_DIR + "crystal_tree_a.png",
		PROPS_DIR + "crystal_tree_b.png",
		PROPS_DIR + "crystal_shroom_purp.png",
		PROPS_DIR + "crystal_shroom_lg.png",
		PROPS_DIR + "crystal_shroom_teal.png",
		PROPS_DIR + "crystal_bush_purp.png",
		PROPS_DIR + "crystal_bush_aqua.png",
		PROPS_DIR + "crystal_lantern.png",
		PROPS_DIR + "crystal_gravestone.png",
		PROPS_DIR + "crystal_rock_pile.png",
		PROPS_DIR + "crystal_geode_a.png",
		PROPS_DIR + "crystal_geode_b.png",
	],
	"Hell": [
		PROPS_DIR + "hell_tree_sm.png",
		PROPS_DIR + "hell_tree_lg.png",
		PROPS_DIR + "hell_bush_dead.png",
		PROPS_DIR + "hell_flower_fire.png",
		PROPS_DIR + "hell_lava_rock.png",
		PROPS_DIR + "hell_rock_sm.png",
		PROPS_DIR + "hell_rock_md.png",
		PROPS_DIR + "hell_boulder_magma.png",
		PROPS_DIR + "hell_demon_skull.png",
		PROPS_DIR + "hell_bones.png",
		PROPS_DIR + "hell_skeleton.png",
		PROPS_DIR + "hell_gravestone.png",
	],
}

const GRASS_WATER_PROPS := [
	PROPS_DIR + "grass_pond_large.png",
	PROPS_DIR + "grass_pond_large.png",
	PROPS_DIR + "grass_pond_med_a.png",
	PROPS_DIR + "grass_pond_med_b.png",
]
const GRASS_CATTAILS_PROP := PROPS_DIR + "grass_cattails.png"
const GRASS_FENCE_H := PROPS_DIR + "grass_fence_h.png"
const GRASS_FENCE_V := PROPS_DIR + "grass_fence_v.png"
const GRASS_FENCE_GATE := PROPS_DIR + "grass_fence_gate.png"

const DUNGEON_WALL_H := PROPS_DIR + "dungeon_wall_h.png"
const DUNGEON_WALL_H_ALT := PROPS_DIR + "dungeon_wall_h_alt.png"
const DUNGEON_WALL_BARRED := PROPS_DIR + "dungeon_wall_barred.png"
const DUNGEON_WALL_TORCH := PROPS_DIR + "dungeon_wall_torch.png"
const DUNGEON_WALL_CAP := PROPS_DIR + "dungeon_wall_cap.png"
const DUNGEON_WALL_V := PROPS_DIR + "dungeon_wall_v.png"
const DUNGEON_WALL_CORNER := PROPS_DIR + "dungeon_wall_corner.png"
const DUNGEON_PILLARS := [
	PROPS_DIR + "dungeon_pillar.png",
	PROPS_DIR + "dungeon_pillar_broken.png",
	PROPS_DIR + "dungeon_pillar_chain.png",
]
const DUNGEON_WELL := PROPS_DIR + "dungeon_well.png"
const DUNGEON_BREAKABLES := [
	PROPS_DIR + "dungeon_crate.png",
	PROPS_DIR + "dungeon_barrel.png",
	PROPS_DIR + "dungeon_brazier.png",
]

const SAND_TENT := PROPS_DIR + "sand_tent.png"
const SAND_CAMPFIRE := PROPS_DIR + "sand_campfire.png"
const SAND_RUINS := [
	PROPS_DIR + "sand_pillar.png",
	PROPS_DIR + "sand_pillar_broken.png",
	PROPS_DIR + "sand_altar.png",
]

const SNOW_COBBLE_PATH := "res://assets/sprites/Tiles/Snow_Cobble_Path_16px.png"
const SNOW_IGLOO := PROPS_DIR + "snow_igloo.png"
const SNOW_TENT := PROPS_DIR + "snow_tent.png"
const SNOW_CAMPFIRE := PROPS_DIR + "snow_campfire.png"
const SNOW_WALL_H := PROPS_DIR + "snow_wall_h.png"
const SNOW_FENCE_H := PROPS_DIR + "snow_fence_h.png"
const SNOW_BREAKABLES := [
	PROPS_DIR + "ice_crystal.png",
	PROPS_DIR + "snow_crate.png",
]

const HELL_STONE_PATH := "res://assets/sprites/Tiles/Hell_Stone_Path_16px.png"
const HELL_LAVA_FEATURES := [
	PROPS_DIR + "hell_lava_pool.png",
	PROPS_DIR + "hell_lava_geyser.png",
	PROPS_DIR + "hell_volcano_vent.png",
]
const HELL_PILLARS := [
	PROPS_DIR + "hell_pillar_lit.png",
	PROPS_DIR + "hell_pillar_broken.png",
]
const HELL_FENCE := PROPS_DIR + "hell_fence.png"
const HELL_BREAKABLES := [
	PROPS_DIR + "hell_brazier.png",
	PROPS_DIR + "hell_barrel.png",
	PROPS_DIR + "hell_cauldron.png",
]

const CRYSTAL_STONE_PATH := "res://assets/sprites/Tiles/Crystal_Stone_Path_16px.png"
const CRYSTAL_POOL := PROPS_DIR + "crystal_pool.png"
const CRYSTAL_FOUNTAIN := PROPS_DIR + "crystal_fountain.png"
const CRYSTAL_PILLARS := [
	PROPS_DIR + "crystal_pillar_lit.png",
	PROPS_DIR + "crystal_pillar_broken.png",
]
const CRYSTAL_MINECART := PROPS_DIR + "crystal_minecart.png"
const CRYSTAL_BREAKABLES := [
	PROPS_DIR + "crystal_cache.png",
	PROPS_DIR + "crystal_barrel.png",
	PROPS_DIR + "crystal_brazier.png",
]

const BIOME_BREAKABLE := {
	"Grass": PROPS_DIR + "barrel.png",
	"Dungeon": PROPS_DIR + "dungeon_crate.png",
	"Snow": PROPS_DIR + "ice_crystal.png",
	"Sand": PROPS_DIR + "sand_urn.png",
	"CrystalCaves": PROPS_DIR + "crystal_cache.png",
	"Hell": PROPS_DIR + "ash_urn.png",
}

# --- Crystal Caves dressing -------------------------------------------------
const CAVE_TILESHEET := "res://assets/sprites/Tiles/caverns_starter_16x16.png"
const CAVE_VARIANTS := 8
const CAVE_CRYSTAL_CHANCE := 0.005   # per tile
const CAVE_ROCK_CHANCE := 0.006      # per tile
const CAVE_DECAL_CHANCE := 0.012      # per tile
# Neighbour already holding a decoration type multiplies its chance this much,
# so crystals/rocks/decals form veins and patches instead of uniform noise.
const CAVE_CLUSTER_BOOST := 2.0
const CAVE_CRYSTAL_DIR := "res://assets/sprites/crystals/"
const CAVE_CRYSTAL_GLOW_DIR := "res://assets/sprites/crystals/emission/"
const CAVE_ROCK_DIR := "res://assets/sprites/rocks/"
const CAVE_ROCK_GLOW_DIR := "res://assets/sprites/rocks/emission/"
const CAVE_DECAL_DIR := "res://assets/sprites/decals/"

## Crystal silhouettes and how often each is picked.
const CAVE_CRYSTALS := [
	{"name": "tiered_fan", "chance": 0.32},
	{"name": "split_spire", "chance": 0.26},
	{"name": "tall_spire", "chance": 0.24},
	{"name": "upright_cluster", "chance": 0.18},
]

## Available yaws per silhouette (the pack ships more, these read best).
const CAVE_CRYSTAL_YAWS := {
	"tiered_fan": ["Yaw000", "Yaw045", "Yaw090", "Yaw180", "Yaw270"],
	"split_spire": ["Yaw000", "Yaw045", "Yaw090", "Yaw180", "Yaw270"],
	"tall_spire": ["Yaw000", "Yaw180"],
	"upright_cluster": ["Yaw000", "Yaw180"],
}

## Rock boulders and how often each is picked.
const CAVE_ROCKS := [
	{"name": "cleft_boulder", "chance": 0.30},
	{"name": "open_geode", "chance": 0.25},
	{"name": "quartz_scatter", "chance": 0.25},
	{"name": "riverstone_pair", "chance": 0.20},
]

## Available yaws per rock (the pack ships 8 rotations).
const CAVE_ROCK_YAWS := {
	"cleft_boulder": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"open_geode": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"quartz_scatter": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
	"riverstone_pair": ["Yaw000", "Yaw045", "Yaw090", "Yaw135", "Yaw180", "Yaw225", "Yaw270", "Yaw315"],
}

const CAVE_DECALS := ["speckles_established_00", "speckles_sparse_00"]

static var _biome_tileset_cache: Dictionary = {}
static var _trail_tileset_cache: Dictionary = {}
static var _add_mat: CanvasItemMaterial = null

var main: Node = null
var _biome := "Grass"
var _cave := false
var _filled: Dictionary = {}
var _pending_chunks: Array[Vector2i] = []
var _pending_set: Dictionary = {}
var _chunk_decor: Dictionary = {}   # Vector2i -> Array of decoration nodes
var _chunk_breakables: Dictionary = {}  # Vector2i -> Array of BreakableProp
var _chunk_colliders: Dictionary = {}   # Vector2i -> Array of Rect2 (fences & water)
var _dungeon_room_centers: Dictionary = {}  # Vector2i -> Vector2 (prevents row/nearby repeats)
var _last_chunk := Vector2i.ZERO
var _has_last_chunk := false
var _noise: FastNoiseLite
var _trail_noise: FastNoiseLite
var _patch_noise: FastNoiseLite
var _trail_layer: TileMapLayer = null
var _ground_var_weights := [0.38, 0.30, 0.20, 0.12]
var _player: Node2D = null
# Y-sort layer shared with the player (set from Main to `world`). Decorations
# are added here so Godot sorts them against the player by Y: a rock/crystal
# below the player draws on top (player behind it), above the player draws
# behind (player in front of it).
var decor_layer: Node2D = null
# Z-index the decorations must share with the player. Godot only interleaves
# y-sorted children that are in the SAME z-index group -- the player draws at
# z_index 2, so decorations at the default 0 would always sit behind it.
var _decor_z := 2


func setup(map_id: String, p_player: Node2D, immediate := false) -> void:
	_biome = map_id if DB.MAPS.has(map_id) else "Grass"
	_cave = false
	_player = p_player
	# Match the player's z-index so y-sorting can interleave the two.
	if p_player != null:
		_decor_z = p_player.z_index
	_filled.clear()
	_pending_chunks.clear()
	_pending_set.clear()
	_has_last_chunk = false
	clear()
	_clear_all_decor()
	_noise = FastNoiseLite.new()
	_noise.seed = randi()
	_noise.frequency = 0.09
	_trail_noise = FastNoiseLite.new()
	_trail_noise.seed = randi()
	_trail_noise.frequency = 0.0085
	_trail_noise.fractal_octaves = 1
	_patch_noise = FastNoiseLite.new()
	_patch_noise.seed = randi()
	_patch_noise.frequency = 0.055
	_patch_noise.fractal_octaves = 1
	if _trail_layer == null:
		_trail_layer = TileMapLayer.new()
		_trail_layer.name = "TrailLayer"
		_trail_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_trail_layer.z_index = 0
		add_child(_trail_layer)
	if _cave:
		_build_cave_tileset()
	else:
		_build_biome_tileset()
	_build_trail_tileset()
	# z -2 sits below the Aura overlay (-1) and World entities (0+).
	z_index = -2
	_update_chunks(true, immediate or _is_headless_fast())


func _is_headless_fast() -> bool:
	return G.smoketest or DisplayServer.get_name() == "headless"


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_update_chunks(false, false)
	_drain_pending_chunks()


func _player_chunk() -> Vector2i:
	var t := local_to_map(to_local(_player.global_position))
	return Vector2i(int(floor(float(t.x) / CHUNK)), int(floor(float(t.y) / CHUNK)))


func _update_chunks(force: bool, immediate := false) -> void:
	var pc := _player_chunk()
	if not force and _has_last_chunk and pc == _last_chunk:
		return
	_last_chunk = pc
	_has_last_chunk = true
	if immediate:
		for cy in range(pc.y - FILL_RADIUS, pc.y + FILL_RADIUS + 1):
			for cx in range(pc.x - FILL_RADIUS, pc.x + FILL_RADIUS + 1):
				var c := Vector2i(cx, cy)
				if not _filled.has(c):
					_fill_chunk(c)
	else:
		# On map setup/teleport (force), fill only the 4 chunks covering the
		# visible viewport immediately and stream the outer ring across the
		# following frames so Web exports never stall on 14,400 tiles at once.
		var immediate_set: Dictionary = {}
		if force:
			var p_tile := local_to_map(to_local(_player.global_position))
			var ox := -1 if posmod(p_tile.x, CHUNK) < int(CHUNK / 2) else 1
			var oy := -1 if posmod(p_tile.y, CHUNK) < int(CHUNK / 2) else 1
			for c in [pc, pc + Vector2i(ox, 0), pc + Vector2i(0, oy), pc + Vector2i(ox, oy)]:
				immediate_set[c] = true
				if not _filled.has(c):
					_fill_chunk(c)
		var to_queue: Array[Vector2i] = []
		for cy in range(pc.y - FILL_RADIUS, pc.y + FILL_RADIUS + 1):
			for cx in range(pc.x - FILL_RADIUS, pc.x + FILL_RADIUS + 1):
				var c := Vector2i(cx, cy)
				if not _filled.has(c) and not _pending_set.has(c) and not immediate_set.has(c):
					to_queue.append(c)
		if not to_queue.is_empty():
			to_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return a.distance_squared_to(pc) < b.distance_squared_to(pc)
			)
			for c in to_queue:
				_pending_chunks.append(c)
				_pending_set[c] = true
	# Cull far chunks so roaming for a long time stays bounded.
	for c in _filled.keys():
		if absi(c.x - pc.x) > CULL_RADIUS or absi(c.y - pc.y) > CULL_RADIUS:
			_clear_chunk(c)
	if not _pending_chunks.is_empty():
		var kept: Array[Vector2i] = []
		for c in _pending_chunks:
			if absi(c.x - pc.x) <= CULL_RADIUS and absi(c.y - pc.y) <= CULL_RADIUS and not _filled.has(c):
				kept.append(c)
			else:
				_pending_set.erase(c)
		_pending_chunks = kept


func _drain_pending_chunks() -> void:
	if _pending_chunks.is_empty():
		return
	var t0 := Time.get_ticks_msec()
	var filled_n := 0
	while not _pending_chunks.is_empty() and filled_n < CHUNKS_PER_FRAME:
		var c: Vector2i = _pending_chunks.pop_front()
		_pending_set.erase(c)
		if not _filled.has(c):
			_fill_chunk(c)
			filled_n += 1
		if filled_n >= 1 and (Time.get_ticks_msec() - t0) >= CHUNK_FRAME_BUDGET_MSEC:
			break


# ---------------------------------------------------------------------------
# Tilesets & Asset Prewarming
# ---------------------------------------------------------------------------
static func _additive_material() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


## Returns all sprite/tile texture paths needed by `map_id` so Main can
## prewarm them incrementally across frames before teleporting.
static func biome_texture_paths(map_id: String) -> Array[String]:
	var biome := map_id if DB.MAPS.has(map_id) else "Grass"
	var paths: Array[String] = []
	if biome == "CrystalCaves":
		paths.append(DB.SPRITES_DIR + "/Tiles/Tiles_CrystalCaves_16px.png")
		if BIOME_PROPS.has(biome):
			for p in BIOME_PROPS[biome]:
				var sp := str(p)
				if not paths.has(sp):
					paths.append(sp)
		for cr_p in [CRYSTAL_STONE_PATH, CRYSTAL_POOL, CRYSTAL_FOUNTAIN, CRYSTAL_MINECART] + CRYSTAL_PILLARS + CRYSTAL_BREAKABLES:
			var scr := str(cr_p)
			if not paths.has(scr):
				paths.append(scr)
	else:
		paths.append(DB.SPRITES_DIR + "/Tiles/Tiles_%s_16px.png" % biome)
		if BIOME_PROPS.has(biome):
			for p in BIOME_PROPS[biome]:
				var sp := str(p)
				if not paths.has(sp):
					paths.append(sp)
		if biome == "Grass":
			for gp in [GRASS_CATTAILS_PROP, GRASS_FENCE_H, GRASS_FENCE_V, GRASS_FENCE_GATE] + GRASS_WATER_PROPS:
				var sgp := str(gp)
				if not paths.has(sgp):
					paths.append(sgp)
		elif biome == "Dungeon":
			for dp in [DUNGEON_WALL_H, DUNGEON_WALL_H_ALT, DUNGEON_WALL_BARRED, DUNGEON_WALL_TORCH, DUNGEON_WALL_CAP, DUNGEON_WALL_V, DUNGEON_WALL_CORNER, DUNGEON_WELL] + DUNGEON_PILLARS + DUNGEON_BREAKABLES:
				var sdp := str(dp)
				if not paths.has(sdp):
					paths.append(sdp)
		elif biome == "Sand":
			for sp_p in [SAND_TENT, SAND_CAMPFIRE] + SAND_RUINS:
				var ssp := str(sp_p)
				if not paths.has(ssp):
					paths.append(ssp)
		elif biome == "Snow":
			for sn_p in [SNOW_COBBLE_PATH, SNOW_IGLOO, SNOW_TENT, SNOW_CAMPFIRE, SNOW_WALL_H, SNOW_FENCE_H] + SNOW_BREAKABLES:
				var ssn := str(sn_p)
				if not paths.has(ssn):
					paths.append(ssn)
		elif biome == "Hell":
			for hl_p in [HELL_STONE_PATH, HELL_FENCE] + HELL_LAVA_FEATURES + HELL_PILLARS + HELL_BREAKABLES:
				var shl := str(hl_p)
				if not paths.has(shl):
					paths.append(shl)
	if BIOME_BREAKABLE.has(biome):
		paths.append(str(BIOME_BREAKABLE[biome]))
	return paths


## Builds and caches the ground and trail TileSets for `map_id`.
static func prewarm_biome_tilesets(map_id: String) -> void:
	var biome := map_id if DB.MAPS.has(map_id) else "Grass"
	_get_biome_tileset(biome)
	_get_trail_tileset(biome)


static func _get_biome_tileset(biome: String) -> TileSet:
	if _biome_tileset_cache.has(biome):
		return _biome_tileset_cache[biome]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture_region_size = Vector2i(16, 16)
	if false:
		src.texture = SpriteLib.texture(CAVE_TILESHEET)
		for x in CAVE_VARIANTS:
			src.create_tile(Vector2i(x, 0))
	else:
		var tex_path := DB.SPRITES_DIR + "/Tiles/Tiles_%s_16px.png" % biome
		src.texture = SpriteLib.texture(tex_path)
		for y in 2:
			for x in 4:
				src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_biome_tileset_cache[biome] = ts
	return ts


## Classic biome sheet: 4x2 tiles (row 0 = ground variants, row 1 = decor).
func _build_biome_tileset() -> void:
	tile_set = _get_biome_tileset(_biome)


## Cave floor: one row of 8 slate variants, no decoration row.
func _build_cave_tileset() -> void:
	tile_set = _get_biome_tileset("CrystalCaves")


## Builds and caches a 16-tile rounded-edge autotile (row 0 = trails, masks 0..15)
## plus 2 soft ground-patch tiles (row 1, x=0..1) per biome so map switches never
## repeat the 4,608-pixel GDScript image generation loop on Web.
static func _get_trail_tileset(biome: String) -> TileSet:
	if _trail_tileset_cache.has(biome):
		return _trail_tileset_cache[biome]
	var pal := _trail_palette_for(biome)
	var img := Image.create(16 * 16, 32, false, Image.FORMAT_RGBA8)
	var cobble_img: Image = null
	if biome == "Snow":
		var ctex: Texture2D = SpriteLib.texture(SNOW_COBBLE_PATH)
		if ctex != null:
			cobble_img = ctex.get_image()
	elif biome == "Hell":
		var htex: Texture2D = SpriteLib.texture(HELL_STONE_PATH)
		if htex != null:
			cobble_img = htex.get_image()
	elif biome == "CrystalCaves":
		var crtex: Texture2D = SpriteLib.texture(CRYSTAL_STONE_PATH)
		if crtex != null:
			cobble_img = crtex.get_image()
	# Row 0: 16 autotile masks (bit 1=N, 2=E, 4=S, 8=W)
	for mask in 16:
		var has_n := (mask & 1) != 0
		var has_e := (mask & 2) != 0
		var has_s := (mask & 4) != 0
		var has_w := (mask & 8) != 0
		for y in 16:
			for x in 16:
				# Distance inward from any exposed edge (0.0 at exposed edge, >= 1.0 inside)
				var dn := float(y) + 0.5 if not has_n else 16.0
				var ds := float(15 - y) + 0.5 if not has_s else 16.0
				var dw := float(x) + 0.5 if not has_w else 16.0
				var de := float(15 - x) + 0.5 if not has_e else 16.0
				# Rounded corner distance when two adjacent edges are exposed
				var d := minf(minf(dn, ds), minf(dw, de))
				if not has_n and not has_w and x < 6 and y < 6:
					d = minf(d, 6.0 - Vector2(5.5 - x, 5.5 - y).length())
				if not has_n and not has_e and x > 9 and y < 6:
					d = minf(d, 6.0 - Vector2(x - 9.5, 5.5 - y).length())
				if not has_s and not has_w and x < 6 and y > 9:
					d = minf(d, 6.0 - Vector2(5.5 - x, y - 9.5).length())
				if not has_s and not has_e and x > 9 and y > 9:
					d = minf(d, 6.0 - Vector2(x - 9.5, y - 9.5).length())
				if d <= 0.5:
					continue
				if cobble_img != null:
					# Authentic cobblestone path from uploaded Frost / Pyre sheets
					var pcol: Color = cobble_img.get_pixel(x, y)
					if biome == "Snow":
						if d < 1.8:
							pcol = Color(0.92, 0.96, 1.0, 0.90)  # soft snow bank edge
						elif d < 2.8:
							pcol = pcol.lerp(Color(0.88, 0.93, 0.98), 0.35)
						else:
							pcol.a = 0.96
					elif biome == "CrystalCaves":
						if d < 1.8:
							pcol = Color(0.14, 0.10, 0.20, 0.85)  # soft indigo-slate edge
						elif d < 2.8:
							pcol = pcol.lerp(Color(0.16, 0.12, 0.24), 0.35)
						else:
							pcol.a = 0.94
					else:
						if d < 1.8:
							pcol = Color(0.14, 0.10, 0.12, 0.85)  # soft charred ash edge
						elif d < 2.8:
							pcol = pcol.lerp(Color(0.16, 0.11, 0.13), 0.35)
						else:
							pcol.a = 0.94
					img.set_pixel(mask * 16 + x, y, pcol)
					continue
				var h := ((x * 73856093) ^ (y * 19349663) ^ (mask * 83492791)) & 15
				var col: Color = pal[1] if h < 3 else pal[0]
				if d < 2.2:
					# Soft feathered/dithered outer edge
					if (h & 1) == 0:
						continue
					col.a = 0.38
				elif d < 3.6:
					col.a = 0.62
				else:
					col.a = 0.78
				img.set_pixel(mask * 16 + x, y, col)
	# Row 1 (x=0,1): soft dithered floor-patch tiles (merge cleanly across adjacent tiles)
	for tile_i in 2:
		for y in 16:
			for x in 16:
				var h := ((x * 73856093) ^ (y * 19349663) ^ (tile_i * 83492791)) & 15
				if h < 3:
					continue
				var col: Color = pal[3] if h < 7 else pal[2]
				col.a = 0.24 if h < 9 else 0.38
				img.set_pixel(tile_i * 16 + x, 16 + y, col)
	var tex := ImageTexture.create_from_image(img)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(16, 16)
	for x in 16:
		src.create_tile(Vector2i(x, 0))
	for x in 2:
		src.create_tile(Vector2i(x, 1))
	ts.add_source(src, 0)
	_trail_tileset_cache[biome] = ts
	return ts


func _build_trail_tileset() -> void:
	if _trail_layer == null:
		return
	_trail_layer.tile_set = _get_trail_tileset(_biome)


static func _trail_palette_for(biome: String) -> Array[Color]:
	match biome:
		"Dungeon":
			return [Color(0.24, 0.23, 0.29), Color(0.19, 0.18, 0.24), Color(0.18, 0.22, 0.20), Color(0.14, 0.17, 0.16)]
		"Snow":
			return [Color(0.75, 0.85, 0.95), Color(0.68, 0.79, 0.91), Color(0.80, 0.88, 0.96), Color(0.72, 0.82, 0.92)]
		"Sand":
			return [Color(0.76, 0.62, 0.42), Color(0.69, 0.55, 0.36), Color(0.72, 0.58, 0.38), Color(0.65, 0.51, 0.33)]
		"CrystalCaves":
			return [Color(0.22, 0.21, 0.30), Color(0.26, 0.24, 0.34), Color(0.16, 0.16, 0.23), Color(0.19, 0.18, 0.26)]
		"Hell":
			return [Color(0.20, 0.12, 0.13), Color(0.15, 0.09, 0.10), Color(0.28, 0.12, 0.10), Color(0.22, 0.10, 0.09)]
		_:
			return [Color(0.75, 0.58, 0.39), Color(0.65, 0.48, 0.30), Color(0.32, 0.56, 0.28), Color(0.28, 0.50, 0.25)]


func _trail_palette() -> Array[Color]:
	return _trail_palette_for(_biome)


func _is_trail(coords: Vector2i) -> bool:
	return absf(_trail_noise.get_noise_2d(float(coords.x), float(coords.y))) < 0.075


func _trail_mask(coords: Vector2i) -> int:
	var m := 0
	if _is_trail(coords + Vector2i(0, -1)): m |= 1
	if _is_trail(coords + Vector2i(1, 0)):  m |= 2
	if _is_trail(coords + Vector2i(0, 1)):  m |= 4
	if _is_trail(coords + Vector2i(-1, 0)): m |= 8
	return m


# ---------------------------------------------------------------------------
# Chunk filling
# ---------------------------------------------------------------------------
func _fill_chunk(c: Vector2i) -> void:
	_filled[c] = true
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	if _cave:
		_fill_cave_chunk(c, base_x, base_y)
		return
	for y in CHUNK:
		for x in CHUNK:
			var coords := Vector2i(base_x + x, base_y + y)
			# Ground variant (row 0), weighted random underneath everything.
			var r := randf()
			var v := 0
			var acc := 0.0
			for i in _ground_var_weights.size():
				acc += _ground_var_weights[i]
				if r <= acc:
					v = i
					break
			set_cell(coords, 0, Vector2i(v, 0))
			if _trail_layer != null:
				if _is_trail(coords):
					_trail_layer.set_cell(coords, 0, Vector2i(_trail_mask(coords), 0))
					continue
				if _patch_noise.get_noise_2d(float(coords.x), float(coords.y)) > 0.56:
					_trail_layer.set_cell(coords, 0, Vector2i(randi() % 2, 1))
			# Decoration (row 1), noise-gated clusters.
			var n := _noise.get_noise_2d(float(coords.x), float(coords.y))
			if n > 0.48 and randf() < DECOR_CHANCE:
				set_cell(coords, 0, Vector2i(randi() % 4, 1))
	if _biome == "Grass":
		_spawn_grass_features(c, base_x, base_y)
	elif _biome == "Dungeon":
		_spawn_dungeon_features(c, base_x, base_y)
	elif _biome == "Sand":
		_spawn_sand_features(c, base_x, base_y)
	elif _biome == "Snow":
		_spawn_snow_features(c, base_x, base_y)
	elif _biome == "Hell":
		_spawn_hell_features(c, base_x, base_y)
	elif _biome == "CrystalCaves":
		_spawn_crystal_features(c, base_x, base_y)
	_spawn_biome_props(c, base_x, base_y)
	_spawn_chunk_breakable(c, base_x, base_y)


## Cave chunk: coherent slate patches plus scattered crystal/rock/decal sprites.
## Each decoration type rolls independently per tile. When a neighbour already
## holds a type, its chance is boosted (CAVE_CLUSTER_BOOST) so crystals, rocks
## and decals form veins and patches instead of uniform noise. Nothing placed
## here has collision -- the player walks everywhere.
func _fill_cave_chunk(c: Vector2i, base_x: int, base_y: int) -> void:
	var decs: Array = []
	# What was placed in this chunk, per tile: bit 1=crystal, 2=rock, 4=decal.
	# Flat PackedByteArray avoids 576+ per-chunk heap allocations on Web.
	var placed := PackedByteArray()
	placed.resize(CHUNK * CHUNK)
	for y in CHUNK:
		var row_off := y * CHUNK
		for x in CHUNK:
			var coords := Vector2i(base_x + x, base_y + y)
			# Domain-warped noise so the slate shades form organic rock patches.
			var fx := float(coords.x)
			var fy := float(coords.y)
			var wx := _noise.get_noise_2d(fx * 0.22 + 13.7, fy * 0.22 - 4.1)
			var wy := _noise.get_noise_2d(fx * 0.22 - 9.3, fy * 0.22 + 21.5)
			var n := _noise.get_noise_2d(fx * 0.67 + wx * 2.5, fy * 0.67 + wy * 2.5)
			var v := int(round((n * 0.5 + 0.5) * float(CAVE_VARIANTS - 1)))
			set_cell(coords, 0, Vector2i(clampi(v, 0, CAVE_VARIANTS - 1), 0))
			# Cluster boost from already-processed west/north neighbours.
			var crystal_chance := CAVE_CRYSTAL_CHANCE
			var rock_chance := CAVE_ROCK_CHANCE
			var decal_chance := CAVE_DECAL_CHANCE
			var idx := row_off + x
			if x > 0:
				var wm := placed[idx - 1]
				if wm & 1:
					crystal_chance *= CAVE_CLUSTER_BOOST
				if wm & 2:
					rock_chance *= CAVE_CLUSTER_BOOST
				if wm & 4:
					decal_chance *= CAVE_CLUSTER_BOOST
			if y > 0:
				var nm := placed[idx - CHUNK]
				if nm & 1:
					crystal_chance *= CAVE_CLUSTER_BOOST
				if nm & 2:
					rock_chance *= CAVE_CLUSTER_BOOST
				if nm & 4:
					decal_chance *= CAVE_CLUSTER_BOOST
			# Purely visual dressing -- roll each type independently.
			var tile_mask := 0
			if randf() < crystal_chance:
				var crystal := _spawn_crystal(coords)
				if crystal != null:
					decs.append(crystal)
					tile_mask |= 1
			if randf() < rock_chance:
				var rock := _spawn_rock(coords)
				if rock != null:
					decs.append(rock)
					tile_mask |= 2
			if randf() < decal_chance:
				var decal := _spawn_decal(coords)
				if decal != null:
					decs.append(decal)
					tile_mask |= 4
			placed[idx] = tile_mask
	_chunk_decor[c] = decs
	_spawn_chunk_breakable(c, base_x, base_y)


## Spawn Grasslands water ponds & wooden fence runs with solid player collision.
func _spawn_grass_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Water pond (65% chance per chunk, away from trails and (0,0) spawn).
	if randf() < 0.65:
		for _try in 12:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 115.0:
				continue
			var path := str(GRASS_WATER_PROPS[randi() % GRASS_WATER_PROPS.size()])
			var tex: Texture2D = SpriteLib.texture(path)
			if tex == null:
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.position = to_local(pos)
			s.z_index = 1  # relative to Ground (-2) -> sits at z -1 below entities
			add_child(s)
			decs.append(s)
			# Tight inner water collider so the player stops cleanly at the shoreline.
			var cw := maxf(10.0, float(tex.get_width()) - 8.0)
			var ch := maxf(8.0, float(tex.get_height()) - 8.0)
			cols.append(Rect2(pos - Vector2(cw * 0.5, ch * 0.5), Vector2(cw, ch)))
			# Optional cattails reed cluster on the pond's edge.
			if randf() < 0.65:
				var ct_tex: Texture2D = SpriteLib.texture(GRASS_CATTAILS_PROP)
				if ct_tex != null:
					var cs := Sprite2D.new()
					cs.texture = ct_tex
					cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					var side := -1.0 if randf() < 0.5 else 1.0
					cs.position = pos + Vector2(side * (cw * 0.42), -ch * 0.35)
					cs.z_index = _decor_z
					cs.offset = Vector2(0.0, -float(ct_tex.get_height()) * 0.45)
					decor_layer.add_child(cs)
					decs.append(cs)
			break

	# 2) Wooden fence run (65% chance per chunk, 2-3 segments, open ends for kiting).
	if randf() < 0.65:
		for _try in 14:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 110.0:
				continue
			var horiz := randf() < 0.65
			var segs := 2 + (randi() % 2) if horiz else 2
			var f_rect := Rect2(pos - Vector2(float(segs) * 10.0, 5.0), Vector2(float(segs) * 20.0, 10.0)) if horiz else Rect2(pos - Vector2(5.0, float(segs) * 9.0), Vector2(10.0, float(segs) * 18.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(28.0).intersects(f_rect):
					overlap = true
					break
			if overlap:
				continue
			if horiz:
				var tex_h: Texture2D = SpriteLib.texture(GRASS_FENCE_H)
				var tex_g: Texture2D = SpriteLib.texture(GRASS_FENCE_GATE)
				if tex_h == null:
					break
				var start_x := pos.x - float(segs - 1) * 10.0
				var use_gate := segs == 3 and randf() < 0.4 and tex_g != null
				for k in segs:
					var fs := Sprite2D.new()
					var t: Texture2D = tex_g if (use_gate and k == 1) else tex_h
					fs.texture = t
					fs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					fs.position = Vector2(start_x + float(k) * 20.0, pos.y)
					fs.z_index = _decor_z
					fs.offset = Vector2(0.0, -float(t.get_height()) * 0.42)
					decor_layer.add_child(fs)
					decs.append(fs)
				cols.append(f_rect)
			else:
				var tex_v: Texture2D = SpriteLib.texture(GRASS_FENCE_V)
				if tex_v == null:
					break
				var start_y := pos.y - float(segs - 1) * 9.0
				for k in segs:
					var fs := Sprite2D.new()
					fs.texture = tex_v
					fs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					fs.position = Vector2(pos.x, start_y + float(k) * 18.0)
					fs.z_index = _decor_z
					fs.offset = Vector2(0.0, -float(tex_v.get_height()) * 0.42)
					decor_layer.add_child(fs)
					decs.append(fs)
				cols.append(f_rect)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Spawn rare, screen-sized prebuilt Dungeon halls & broken chambers (450x240px on a
## 640x360 world view) using connected horizontal + vertical stone walls with tight
## contiguous Rect2 colliders and wide kiting doorways.
func _spawn_dungeon_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Rare, organic grand Dungeon hall on a 4x4 chunk macro-grid (1536x1536px cell)
	#    with jittered placement & min spacing so rooms NEVER line up in rows.
	var is_macro_slot := (posmod(c.x, 4) == 0 and posmod(c.y, 4) == 0)
	if is_macro_slot and randf() < 0.35:
		var w_segs := 18  # 450px wide (~70% of 640px screen)
		var v_segs := 10  # 240px tall (~67% of 360px screen)
		var room_w := float(w_segs) * 25.0
		var room_h := float(v_segs) * 24.0
		var slot_origin := map_to_local(Vector2i(base_x + int(CHUNK / 2), base_y + int(CHUNK / 2)))
		var center := slot_origin + Vector2(randf_range(-240.0, 240.0), randf_range(-180.0, 180.0))
		var too_close_room := false
		for prev_c in _dungeon_room_centers.values():
			if (prev_c as Vector2).distance_to(center) < 950.0:
				too_close_room = true
				break
		# Keep initial spawn area around (0,0) unobstructed on the opening screen.
		if not too_close_room and center.length() >= 320.0:
			_dungeon_room_centers[c] = center
			var top_left := center - Vector2(room_w * 0.5, room_h * 0.5)
			var tpl := randi() % 3  # 0=Broken Great Hall, 1=Pass-Through Chamber, 2=Ruined L-Sanctum
			var north_cols: Array[int] = []
			var south_cols: Array[int] = []
			var left_rows: Array[int] = []
			var right_rows: Array[int] = []
			match tpl:
				0: # Broken Great Hall: full north wall, full left wall, breached east wall, wide south doorway
					north_cols = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]
					south_cols = [0, 1, 2, 3, 4, 5, 6, 11, 12, 13, 14, 15, 16, 17]
					left_rows = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
					right_rows = [0, 1, 2, 3, 7, 8, 9]
				1: # Pass-Through Chamber: wide north + south doorways (100px), breached side exits (48px)
					north_cols = [0, 1, 2, 3, 4, 5, 6, 11, 12, 13, 14, 15, 16, 17]
					south_cols = [0, 1, 2, 3, 4, 5, 6, 11, 12, 13, 14, 15, 16, 17]
					left_rows = [0, 1, 2, 3, 6, 7, 8, 9]
					right_rows = [0, 1, 2, 3, 6, 7, 8, 9]
				_: # Ruined L-Sanctum: grand north & west walls, partial south/east corners, open southeast breach
					north_cols = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]
					south_cols = [0, 1, 2, 3, 4, 5]
					left_rows = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
					right_rows = [0, 1, 2, 3]

			var wall_v_tex: Texture2D = SpriteLib.texture(DUNGEON_WALL_V)
			var corner_tex: Texture2D = SpriteLib.texture(DUNGEON_WALL_CORNER)
			var y_north := top_left.y
			var y_south := top_left.y + room_h

			# Helper to place horizontal wall runs & build contiguous colliders
			var place_h_row := func(row_y: float, indices: Array[int], decorate: bool) -> void:
				var runs: Array = []
				for idx in indices:
					if runs.is_empty() or idx != int(runs[-1][-1]) + 1:
						runs.append([idx])
					else:
						runs[-1].append(idx)
				for run in runs:
					var first_i := int(run[0])
					var last_i := int(run[-1])
					for k in run:
						var seg_path := DUNGEON_WALL_H_ALT if (k % 2 == 1) else DUNGEON_WALL_H
						var y_off := -9.5
						if decorate and (k == 2 or k == 6 or k == 11 or k == 15):
							seg_path = DUNGEON_WALL_TORCH
							y_off = -11.5
						elif decorate and (k == 4 or k == 13):
							seg_path = DUNGEON_WALL_BARRED
						var st: Texture2D = SpriteLib.texture(seg_path)
						if st == null:
							continue
						var ws := Sprite2D.new()
						ws.texture = st
						ws.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
						ws.position = Vector2(top_left.x + 12.5 + float(k) * 25.0, row_y)
						ws.z_index = _decor_z
						ws.offset = Vector2(0.0, y_off)
						decor_layer.add_child(ws)
						decs.append(ws)
					var x0 := top_left.x + float(first_i) * 25.0 - 4.0
					var x1 := top_left.x + float(last_i + 1) * 25.0 + 4.0
					cols.append(Rect2(Vector2(x0, row_y - 16.0), Vector2(x1 - x0, 16.0)))

			# Helper to place vertical wall runs & build contiguous colliders
			var place_v_col := func(col_x: float, indices: Array[int]) -> void:
				if wall_v_tex == null:
					return
				var runs: Array = []
				for idx in indices:
					if runs.is_empty() or idx != int(runs[-1][-1]) + 1:
						runs.append([idx])
					else:
						runs[-1].append(idx)
				for run in runs:
					var first_r := int(run[0])
					var last_r := int(run[-1])
					for r in run:
						var vs := Sprite2D.new()
						vs.texture = wall_v_tex
						vs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
						vs.position = Vector2(col_x, top_left.y + float(r) * 24.0 + 12.0)
						vs.z_index = _decor_z
						vs.offset = Vector2(0.0, -12.0)
						decor_layer.add_child(vs)
						decs.append(vs)
					var y0 := top_left.y + float(first_r) * 24.0
					var y1 := top_left.y + float(last_r + 1) * 24.0
					cols.append(Rect2(Vector2(col_x - 5.0, y0 - 8.0), Vector2(10.0, y1 - y0)))

			place_v_col.call(top_left.x, left_rows)
			place_v_col.call(top_left.x + room_w, right_rows)
			place_h_row.call(y_north, north_cols, true)
			place_h_row.call(y_south, south_cols, false)

			# Place corner masonry joints cleanly where horizontal & vertical walls meet
			if corner_tex != null:
				var corner_pts: Array[Vector2] = []
				if left_rows.has(0) and north_cols.has(0):
					corner_pts.append(Vector2(top_left.x, y_north))
				if right_rows.has(0) and north_cols.has(w_segs - 1):
					corner_pts.append(Vector2(top_left.x + room_w, y_north))
				if left_rows.has(v_segs - 1) and south_cols.has(0):
					corner_pts.append(Vector2(top_left.x, y_south))
				if right_rows.has(v_segs - 1) and south_cols.has(w_segs - 1):
					corner_pts.append(Vector2(top_left.x + room_w, y_south))
				for cp in corner_pts:
					var cs := Sprite2D.new()
					cs.texture = corner_tex
					cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					cs.position = cp
					cs.z_index = _decor_z
					cs.offset = Vector2(0.0, -9.5)
					decor_layer.add_child(cs)
					decs.append(cs)

			# Place 2 symmetrical interior stone pillars to give the great hall depth & cover.
			var pt_in: Texture2D = SpriteLib.texture(str(DUNGEON_PILLARS[0]))
			if pt_in != null:
				for px_off in [room_w * 0.25, room_w * 0.75]:
					var ppos := Vector2(top_left.x + px_off, top_left.y + room_h * 0.5)
					var ps := Sprite2D.new()
					ps.texture = pt_in
					ps.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					ps.position = ppos
					ps.z_index = _decor_z
					ps.offset = Vector2(0.0, -float(pt_in.get_height()) * 0.44)
					decor_layer.add_child(ps)
					decs.append(ps)
					cols.append(Rect2(ppos - Vector2(8.0, 5.0), Vector2(16.0, 10.0)))

	# 2) Sparse single stone pillar or well (45% chance per chunk, outside walls).
	if randf() < 0.45:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(3, CHUNK - 4), base_y + randi_range(3, CHUNK - 4))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 110.0:
				continue
			var is_well := randf() < 0.25
			var p_rect := Rect2(pos - Vector2(11.0, 6.0), Vector2(22.0, 12.0)) if is_well else Rect2(pos - Vector2(8.0, 5.0), Vector2(16.0, 10.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(30.0).intersects(p_rect):
					overlap = true
					break
			if overlap:
				continue
			var pt: Texture2D = SpriteLib.texture(DUNGEON_WELL if is_well else str(DUNGEON_PILLARS[randi() % DUNGEON_PILLARS.size()]))
			if pt == null:
				break
			var ps := Sprite2D.new()
			ps.texture = pt
			ps.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ps.position = pos
			ps.z_index = _decor_z
			ps.offset = Vector2(0.0, -float(pt.get_height()) * 0.44)
			decor_layer.add_child(ps)
			decs.append(ps)
			cols.append(p_rect)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Spawn sparse Desert landmarks (occasional sandstone pillar/altar + rare desert tent camp),
## keeping wide open sand dunes and NO water or chests.
func _spawn_sand_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Sparse sandstone ruin pillar or carved altar (35% chance per chunk).
	if randf() < 0.35:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 110.0:
				continue
			var r_path := str(SAND_RUINS[randi() % SAND_RUINS.size()])
			var rt: Texture2D = SpriteLib.texture(r_path)
			if rt == null:
				break
			var rs := Sprite2D.new()
			rs.texture = rt
			rs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rs.position = pos
			rs.z_index = _decor_z
			rs.offset = Vector2(0.0, -float(rt.get_height()) * 0.44)
			decor_layer.add_child(rs)
			decs.append(rs)
			var rw := 20.0 if r_path.ends_with("altar.png") else 14.0
			cols.append(Rect2(pos - Vector2(rw * 0.5, 5.0), Vector2(rw, 10.0)))
			break

	# 2) Rare nomad campsite: desert tent (solid) + campfire nearby (22% chance per chunk).
	if randf() < 0.22:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(5, CHUNK - 6), base_y + randi_range(5, CHUNK - 6))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 140.0:
				continue
			var t_rect := Rect2(pos - Vector2(15.0, 6.0), Vector2(30.0, 12.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(36.0).intersects(t_rect):
					overlap = true
					break
			if overlap:
				continue
			var tt: Texture2D = SpriteLib.texture(SAND_TENT)
			if tt != null:
				var ts := Sprite2D.new()
				ts.texture = tt
				ts.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ts.position = pos
				ts.z_index = _decor_z
				ts.offset = Vector2(0.0, -float(tt.get_height()) * 0.44)
				decor_layer.add_child(ts)
				decs.append(ts)
				cols.append(t_rect)
				var cf: Texture2D = SpriteLib.texture(SAND_CAMPFIRE)
				if cf != null:
					var cs := Sprite2D.new()
					cs.texture = cf
					cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					cs.position = pos + Vector2(26.0, 6.0)
					cs.z_index = _decor_z
					cs.offset = Vector2(0.0, -float(cf.get_height()) * 0.42)
					decor_layer.add_child(cs)
					decs.append(cs)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Spawn sparse Frost landmarks (igloo/snow tent camp + low snow-capped stone wall/fence)
## keeping wide open snowfields and NO water or chests.
func _spawn_snow_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Rare snow camp: igloo or snow tent (solid) + warm campfire nearby (22% chance).
	if randf() < 0.22:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(5, CHUNK - 6), base_y + randi_range(5, CHUNK - 6))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 135.0:
				continue
			var is_igloo := randf() < 0.50
			var tex_s: Texture2D = SpriteLib.texture(SNOW_IGLOO if is_igloo else SNOW_TENT)
			if tex_s != null:
				var s := Sprite2D.new()
				s.texture = tex_s
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				s.position = pos
				s.z_index = _decor_z
				s.offset = Vector2(0.0, -float(tex_s.get_height()) * 0.44)
				decor_layer.add_child(s)
				decs.append(s)
				cols.append(Rect2(pos - Vector2(14.0, 6.0), Vector2(28.0, 12.0)))
				var cf: Texture2D = SpriteLib.texture(SNOW_CAMPFIRE)
				if cf != null:
					var cs := Sprite2D.new()
					cs.texture = cf
					cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					cs.position = pos + Vector2(26.0, 6.0)
					cs.z_index = _decor_z
					cs.offset = Vector2(0.0, -float(cf.get_height()) * 0.42)
					decor_layer.add_child(cs)
					decs.append(cs)
			break

	# 2) Sparse snow-capped stone wall or wooden snow fence run (35% chance).
	if randf() < 0.35:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(5, CHUNK - 6), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 120.0:
				continue
			var is_wall := randf() < 0.50
			var seg_w := 44.0 if is_wall else 24.0
			var segs := 2
			var f_rect := Rect2(pos - Vector2(float(segs) * seg_w * 0.5, 6.0), Vector2(float(segs) * seg_w, 12.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(30.0).intersects(f_rect):
					overlap = true
					break
			if overlap:
				continue
			var ft: Texture2D = SpriteLib.texture(SNOW_WALL_H if is_wall else SNOW_FENCE_H)
			if ft != null:
				var start_x := pos.x - float(segs - 1) * seg_w * 0.5
				for k in segs:
					var fs := Sprite2D.new()
					fs.texture = ft
					fs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					fs.position = Vector2(start_x + float(k) * seg_w, pos.y)
					fs.z_index = _decor_z
					fs.offset = Vector2(0.0, -float(ft.get_height()) * 0.42)
					decor_layer.add_child(fs)
					decs.append(fs)
				cols.append(f_rect)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Spawn sparse Pyre landmarks (lava pool/geyser/volcano vent + obsidian pillar/iron fence),
## all with solid Rect2 collision so the player doesn't walk into lava or through obsidian.
func _spawn_hell_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Lava pool, geyser, or volcano vent (45% chance per chunk, away from spawn & trails).
	if randf() < 0.45:
		for _try in 12:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 120.0:
				continue
			var l_path := str(HELL_LAVA_FEATURES[randi() % HELL_LAVA_FEATURES.size()])
			var lt: Texture2D = SpriteLib.texture(l_path)
			if lt == null:
				break
			var ls := Sprite2D.new()
			ls.texture = lt
			ls.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if l_path.ends_with("lava_pool.png"):
				ls.position = to_local(pos)
				ls.z_index = 1  # ground-level crater below entities
				add_child(ls)
			else:
				ls.position = pos
				ls.z_index = _decor_z
				ls.offset = Vector2(0.0, -float(lt.get_height()) * 0.42)
				decor_layer.add_child(ls)
			decs.append(ls)
			var cw := maxf(14.0, float(lt.get_width()) - 8.0)
			var ch := maxf(10.0, float(lt.get_height()) * 0.45)
			cols.append(Rect2(pos - Vector2(cw * 0.5, ch * 0.5), Vector2(cw, ch)))
			break

	# 2) Sparse obsidian pillar or dark iron fence (40% chance per chunk).
	if randf() < 0.40:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 115.0:
				continue
			var is_fence := randf() < 0.40
			var f_rect := Rect2(pos - Vector2(22.0, 5.0), Vector2(44.0, 10.0)) if is_fence else Rect2(pos - Vector2(8.0, 5.0), Vector2(16.0, 10.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(30.0).intersects(f_rect):
					overlap = true
					break
			if overlap:
				continue
			var ft: Texture2D = SpriteLib.texture(HELL_FENCE if is_fence else str(HELL_PILLARS[randi() % HELL_PILLARS.size()]))
			if ft == null:
				break
			var fs := Sprite2D.new()
			fs.texture = ft
			fs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			fs.position = pos
			fs.z_index = _decor_z
			fs.offset = Vector2(0.0, -float(ft.get_height()) * 0.44)
			decor_layer.add_child(fs)
			decs.append(fs)
			cols.append(f_rect)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Spawn sparse Crystal Caves landmarks (glowing cyan pool/fountain, amethyst pillar,
## crystal-tipped iron fence, or crystal minecart) with solid Rect2 collision.
func _spawn_crystal_features(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null:
		return
	var decs: Array = _chunk_decor.get(c, [])
	var cols: Array = _chunk_colliders.get(c, [])

	# 1) Glowing underground cyan pool or fountain (42% chance per chunk).
	if randf() < 0.42:
		for _try in 12:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 120.0:
				continue
			var is_pool := randf() < 0.55
			var lt: Texture2D = SpriteLib.texture(CRYSTAL_POOL if is_pool else CRYSTAL_FOUNTAIN)
			if lt == null:
				break
			var ls := Sprite2D.new()
			ls.texture = lt
			ls.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if is_pool:
				ls.position = to_local(pos)
				ls.z_index = 1  # ground-level pool below entities
				add_child(ls)
			else:
				ls.position = pos
				ls.z_index = _decor_z
				ls.offset = Vector2(0.0, -float(lt.get_height()) * 0.42)
				decor_layer.add_child(ls)
			decs.append(ls)
			var cw := maxf(14.0, float(lt.get_width()) - 6.0)
			var ch := maxf(10.0, float(lt.get_height()) * 0.48)
			cols.append(Rect2(pos - Vector2(cw * 0.5, ch * 0.5), Vector2(cw, ch)))
			break

	# 2) Sparse amethyst pillar, crystal fence, or crystal minecart (45% chance).
	if randf() < 0.45:
		for _try in 10:
			var coords := Vector2i(base_x + randi_range(4, CHUNK - 5), base_y + randi_range(4, CHUNK - 5))
			if _is_trail(coords):
				continue
			var pos := _decor_point(coords)
			if pos.length() < 115.0:
				continue
			var roll := randf()
			var path: String
			var f_rect: Rect2
			if roll < 0.40:
				path = CRYSTAL_MINECART
				f_rect = Rect2(pos - Vector2(22.0, 6.0), Vector2(44.0, 12.0))
			else:
				path = str(CRYSTAL_PILLARS[randi() % CRYSTAL_PILLARS.size()])
				f_rect = Rect2(pos - Vector2(8.0, 5.0), Vector2(16.0, 10.0))
			var overlap := false
			for existing: Rect2 in cols:
				if existing.grow(30.0).intersects(f_rect):
					overlap = true
					break
			if overlap:
				continue
			var ft: Texture2D = SpriteLib.texture(path)
			if ft == null:
				break
			var fs := Sprite2D.new()
			fs.texture = ft
			fs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			fs.position = pos
			fs.z_index = _decor_z
			fs.offset = Vector2(0.0, -float(ft.get_height()) * 0.44)
			decor_layer.add_child(fs)
			decs.append(fs)
			cols.append(f_rect)
			break

	_chunk_decor[c] = decs
	if not cols.is_empty():
		_chunk_colliders[c] = cols


## Returns true if `pos` (expanded by `pad`) overlaps any solid water/fence collider.
func is_blocked(pos: Vector2, pad := 0.0) -> bool:
	var t := local_to_map(to_local(pos))
	var cc := Vector2i(int(floor(float(t.x) / CHUNK)), int(floor(float(t.y) / CHUNK)))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var arr = _chunk_colliders.get(cc + Vector2i(dx, dy))
			if arr == null:
				continue
			for r: Rect2 in arr:
				if r.grow(pad).has_point(pos):
					return true
	return false


## Pushes a moving circle (`pos`, `radius`) out of nearby solid fence & water AABBs
## so the player slides cleanly along fences and shorelines without getting stuck.
func resolve_circle_collision(pos: Vector2, radius: float) -> Vector2:
	if _chunk_colliders.is_empty():
		return pos
	var t := local_to_map(to_local(pos))
	var cc := Vector2i(int(floor(float(t.x) / CHUNK)), int(floor(float(t.y) / CHUNK)))
	var out := pos
	for _iter in 2:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var arr = _chunk_colliders.get(cc + Vector2i(dx, dy))
				if arr == null:
					continue
				for r: Rect2 in arr:
					var cx := clampf(out.x, r.position.x, r.end.x)
					var cy := clampf(out.y, r.position.y, r.end.y)
					var diff := out - Vector2(cx, cy)
					var d2 := diff.length_squared()
					if d2 < radius * radius:
						if d2 > 0.0001:
							var d := sqrt(d2)
							out += (diff / d) * (radius - d)
						else:
							# Center is inside rect: push out via nearest edge.
							var dl := out.x - r.position.x
							var dr := r.end.x - out.x
							var dt := out.y - r.position.y
							var db := r.end.y - out.y
							var m := minf(minf(dl, dr), minf(dt, db))
							if m == dl:
								out.x = r.position.x - radius
							elif m == dr:
								out.x = r.end.x + radius
							elif m == dt:
								out.y = r.position.y - radius
							else:
								out.y = r.end.y + radius
	return out


## Spawn 2-3 sparse Y-sorted props per chunk (never on trails, well spaced)
## so maps have landmarks without cluttering combat.
func _spawn_biome_props(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null or not BIOME_PROPS.has(_biome):
		return
	var paths: Array = BIOME_PROPS[_biome]
	if paths.is_empty():
		return
	var decs: Array = _chunk_decor.get(c, [])
	var placed_pos: Array[Vector2] = []
	var target_n := (4 + (randi() % 3)) if (_biome in ["Grass", "Sand", "Snow", "Hell", "CrystalCaves"]) else (2 + (randi() % 2))
	var min_sep := 54.0 if (_biome in ["Grass", "Sand", "Snow", "Hell", "CrystalCaves"]) else 88.0
	for _try in 28:
		if placed_pos.size() >= target_n:
			break
		var coords := Vector2i(base_x + randi_range(2, CHUNK - 3), base_y + randi_range(2, CHUNK - 3))
		if _is_trail(coords):
			continue
		var pos := _decor_point(coords)
		if is_blocked(pos, 18.0):
			continue
		var too_close := false
		for p in placed_pos:
			if p.distance_to(pos) < min_sep:
				too_close = true
				break
		if too_close:
			continue
		var tex: Texture2D = SpriteLib.texture(str(paths[randi() % paths.size()]))
		if tex == null:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = pos
		s.z_index = _decor_z
		s.offset = Vector2(0.0, -float(tex.get_height()) * 0.42)
		s.flip_h = randf() < 0.5
		decor_layer.add_child(s)
		decs.append(s)
		placed_pos.append(pos)
	_chunk_decor[c] = decs


## Spawn 0-1 sparse breakable prop per chunk (1-2 barrels in Grasslands) for coins/heals.
func _spawn_chunk_breakable(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null or main == null or not BIOME_BREAKABLE.has(_biome):
		return
	var count := (1 + (randi() % 2)) if (_biome in ["Grass", "Dungeon", "Sand", "Snow", "Hell", "CrystalCaves"]) else (1 if randf() <= 0.70 else 0)
	if count <= 0:
		return
	var arr: Array = _chunk_breakables.get(c, [])
	var spawned := 0
	for _try in 14:
		if spawned >= count:
			break
		var coords := Vector2i(base_x + randi_range(3, CHUNK - 4), base_y + randi_range(3, CHUNK - 4))
		if _is_trail(coords):
			continue
		var pos := _decor_point(coords)
		# Keep spawn area near (0,0) clear on initial chunk, and avoid ponds/fences/walls.
		if pos.length() < 90.0 or is_blocked(pos, 14.0):
			continue
		# Avoid stacking breakables (barrels/crates/urns/crystals) right next to each other.
		var too_close_b := false
		for existing_b in main.breakables:
			if existing_b != null and is_instance_valid(existing_b) and existing_b.global_position.distance_to(pos) < 84.0:
				too_close_b = true
				break
		if too_close_b:
			continue
		var b: Node2D = BreakablePropScript.new()
		decor_layer.add_child(b)
		var b_path := str(BIOME_BREAKABLE[_biome])
		if _biome == "Dungeon":
			b_path = str(DUNGEON_BREAKABLES[randi() % DUNGEON_BREAKABLES.size()])
		elif _biome == "Snow":
			b_path = str(SNOW_BREAKABLES[randi() % SNOW_BREAKABLES.size()])
		elif _biome == "Hell":
			b_path = str(HELL_BREAKABLES[randi() % HELL_BREAKABLES.size()])
		elif _biome == "CrystalCaves":
			b_path = str(CRYSTAL_BREAKABLES[randi() % CRYSTAL_BREAKABLES.size()])
		b.setup(main, b_path, pos)
		main.breakables.append(b)
		arr.append(b)
		spawned += 1
	if not arr.is_empty():
		_chunk_breakables[c] = arr


func _clear_chunk(c: Vector2i) -> void:
	_filled.erase(c)
	_chunk_colliders.erase(c)
	_dungeon_room_centers.erase(c)
	if _chunk_decor.has(c):
		for n in _chunk_decor[c]:
			if is_instance_valid(n):
				n.queue_free()
		_chunk_decor.erase(c)
	if _chunk_breakables.has(c):
		for b in _chunk_breakables[c]:
			if main != null:
				main.breakables.erase(b)
			if is_instance_valid(b):
				b.queue_free()
		_chunk_breakables.erase(c)
	var base_x := c.x * CHUNK
	var base_y := c.y * CHUNK
	for y in CHUNK:
		for x in CHUNK:
			erase_cell(Vector2i(base_x + x, base_y + y))
			if _trail_layer != null:
				_trail_layer.erase_cell(Vector2i(base_x + x, base_y + y))


func _clear_all_decor() -> void:
	if _trail_layer != null:
		_trail_layer.clear()
	for c in _chunk_decor.keys():
		for n in _chunk_decor[c]:
			if is_instance_valid(n):
				n.queue_free()
	_chunk_decor.clear()
	for c in _chunk_breakables.keys():
		for b in _chunk_breakables[c]:
			if main != null:
				main.breakables.erase(b)
			if is_instance_valid(b):
				b.queue_free()
	_chunk_breakables.clear()
	_chunk_colliders.clear()
	_dungeon_room_centers.clear()


# ---------------------------------------------------------------------------
# Cave decoration sprites (visual only)
# ---------------------------------------------------------------------------
## Random point inside the tile, nudged so props do not sit dead-centre.
func _decor_point(coords: Vector2i) -> Vector2:
	var p := map_to_local(coords)
	return p + Vector2(randf_range(2.0, 14.0), randf_range(4.0, 13.0))


## A crystal cluster: the baked colour+glow sprite with an additive glow pass
## stacked on top. Returns null when the texture is missing.
func _spawn_crystal(coords: Vector2i) -> Node2D:
	var entry := _pick_crystal()
	var base: String = entry["name"]
	var yaws: Array = CAVE_CRYSTAL_YAWS.get(base, ["Yaw000"])
	var yaw: String = yaws[randi() % yaws.size()]
	var tex: Texture2D = SpriteLib.texture(CAVE_CRYSTAL_DIR + "%s_%s.png" % [base, yaw])
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var h := float(tex.get_height())
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.offset = Vector2(0, -h * 0.5)   # sit the cluster on the floor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Slight per-instance scale so no two crystals look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.90, 1.15)
	root.add_child(sprite)
	# Additive emission layer for the cave glow (shared material for WebGL batching).
	var glow_tex: Texture2D = SpriteLib.texture(CAVE_CRYSTAL_GLOW_DIR + "%s_%s.png" % [base, yaw])
	if glow_tex != null:
		var glow := Sprite2D.new()
		glow.texture = glow_tex
		glow.centered = true
		glow.offset = Vector2(0, -h * 0.5)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.scale = sprite.scale
		glow.modulate = Color(0.5, 0.85, 1.0, 0.45)
		glow.material = _additive_material()
		root.add_child(glow)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## A speckle patch painted flat on the cave floor.
func _spawn_decal(coords: Vector2i) -> Node2D:
	var decal: String = CAVE_DECALS[randi() % CAVE_DECALS.size()]
	var tex: Texture2D = SpriteLib.texture(CAVE_DECAL_DIR + decal + ".png")
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = Color(1, 1, 1, 0.85)
	# Slight per-instance scale so no two decals look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.80, 1.20)
	root.add_child(sprite)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## A rock boulder: the baked colour+emission sprite with an additive glow pass
## stacked on top. Rocks use their own independent scatter chance and roll their
## own yaw (8 rotations) so clusters look natural. Returns null when missing.
func _spawn_rock(coords: Vector2i) -> Node2D:
	var entry := _pick_rock()
	var base: String = entry["name"]
	var yaws: Array = CAVE_ROCK_YAWS.get(base, ["Yaw000"])
	var yaw: String = yaws[randi() % yaws.size()]
	var tex: Texture2D = SpriteLib.texture(CAVE_ROCK_DIR + "%s_%s.png" % [base, yaw])
	if tex == null:
		return null
	var root := Node2D.new()
	root.position = _decor_point(coords)
	root.z_index = _decor_z
	var h := float(tex.get_height())
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.centered = true
	sprite.offset = Vector2(0, -h * 0.5)   # sit the rock on the floor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Slight per-instance scale so no two rocks look identical.
	sprite.scale = Vector2(1.0, 1.0) * randf_range(0.85, 1.20)
	root.add_child(sprite)
	# Additive emission layer for the cave glow (shared material for WebGL batching).
	var glow_tex: Texture2D = SpriteLib.texture(CAVE_ROCK_GLOW_DIR + "%s_%s.png" % [base, yaw])
	if glow_tex != null:
		var glow := Sprite2D.new()
		glow.texture = glow_tex
		glow.centered = true
		glow.offset = Vector2(0, -h * 0.5)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glow.scale = sprite.scale
		glow.modulate = Color(0.5, 0.8, 1.0, 0.50)
		glow.material = _additive_material()
		root.add_child(glow)
	var target := decor_layer if decor_layer != null else self
	target.add_child(root)
	return root


## Weighted pick of a rock silhouette.
func _pick_rock() -> Dictionary:
	var total := 0.0
	for e in CAVE_ROCKS:
		total += float(e["chance"])
	var r := randf() * total
	for e in CAVE_ROCKS:
		r -= float(e["chance"])
		if r <= 0.0:
			return e
	return CAVE_ROCKS[0]


## Weighted pick of a crystal silhouette.
func _pick_crystal() -> Dictionary:
	var total := 0.0
	for e in CAVE_CRYSTALS:
		total += float(e["chance"])
	var r := randf() * total
	for e in CAVE_CRYSTALS:
		r -= float(e["chance"])
		if r <= 0.0:
			return e
	return CAVE_CRYSTALS[0]
