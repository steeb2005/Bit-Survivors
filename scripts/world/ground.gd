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
	"Grass": [PROPS_DIR + "tree_oak.png", PROPS_DIR + "bush.png", PROPS_DIR + "bush.png"],
	"Dungeon": [PROPS_DIR + "pillar.png", "res://assets/sprites/rocks/cleft_boulder_Yaw000.png"],
	"Snow": [PROPS_DIR + "tree_pine.png", PROPS_DIR + "ice_spire.png"],
	"Sand": [PROPS_DIR + "cactus.png", PROPS_DIR + "ruin_obelisk.png"],
	"Hell": [PROPS_DIR + "hell_pillar.png", PROPS_DIR + "hell_pillar.png", PROPS_DIR + "hell_pillar_broken.png"],
}

const BIOME_BREAKABLE := {
	"Grass": PROPS_DIR + "lantern_post.png",
	"Dungeon": PROPS_DIR + "brazier.png",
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
	_cave = _biome == "CrystalCaves"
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
		paths.append(CAVE_TILESHEET)
		for base in CAVE_CRYSTAL_YAWS.keys():
			for yaw in CAVE_CRYSTAL_YAWS[base]:
				paths.append(CAVE_CRYSTAL_DIR + "%s_%s.png" % [base, yaw])
				paths.append(CAVE_CRYSTAL_GLOW_DIR + "%s_%s.png" % [base, yaw])
		for base in CAVE_ROCK_YAWS.keys():
			for yaw in CAVE_ROCK_YAWS[base]:
				paths.append(CAVE_ROCK_DIR + "%s_%s.png" % [base, yaw])
				paths.append(CAVE_ROCK_GLOW_DIR + "%s_%s.png" % [base, yaw])
		for decal in CAVE_DECALS:
			paths.append(CAVE_DECAL_DIR + decal + ".png")
	else:
		paths.append(DB.SPRITES_DIR + "/Tiles/Tiles_%s_16px.png" % biome)
		if BIOME_PROPS.has(biome):
			for p in BIOME_PROPS[biome]:
				var sp := str(p)
				if not paths.has(sp):
					paths.append(sp)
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
	if biome == "CrystalCaves":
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
			return [Color(0.46, 0.35, 0.24), Color(0.40, 0.30, 0.20), Color(0.24, 0.38, 0.20), Color(0.21, 0.33, 0.17)]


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
	var target_n := 2 + (randi() % 2)  # 2-3 props per 384x384 chunk
	for _try in 18:
		if placed_pos.size() >= target_n:
			break
		var coords := Vector2i(base_x + randi_range(2, CHUNK - 3), base_y + randi_range(2, CHUNK - 3))
		if _is_trail(coords):
			continue
		var pos := _decor_point(coords)
		var too_close := false
		for p in placed_pos:
			if p.distance_to(pos) < 88.0:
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


## Spawn 0-1 sparse breakable prop per chunk (70% chance) for coins/heals.
func _spawn_chunk_breakable(c: Vector2i, base_x: int, base_y: int) -> void:
	if decor_layer == null or main == null or not BIOME_BREAKABLE.has(_biome):
		return
	if randf() > 0.70:
		return
	for _try in 8:
		var coords := Vector2i(base_x + randi_range(3, CHUNK - 4), base_y + randi_range(3, CHUNK - 4))
		if _is_trail(coords):
			continue
		var pos := _decor_point(coords)
		# Keep spawn area near (0,0) clear on initial chunk.
		if pos.length() < 90.0:
			continue
		var b: Node2D = BreakablePropScript.new()
		decor_layer.add_child(b)
		b.setup(main, str(BIOME_BREAKABLE[_biome]), pos)
		main.breakables.append(b)
		var arr: Array = _chunk_breakables.get(c, [])
		arr.append(b)
		_chunk_breakables[c] = arr
		break


func _clear_chunk(c: Vector2i) -> void:
	_filled.erase(c)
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
