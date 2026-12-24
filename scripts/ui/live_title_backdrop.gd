class_name LiveTitleBackdrop
extends Control
## Unified live in-engine pixel-art backdrop shared seamlessly across Title
## Screen and Map Select. Continuously pans the camera across Bit Survivors' real
## biomes (Grasslands, Sunken Dungeon, Frozen Wastes, Scorched Sands, Crystal
## Caves), transitioning smoothly between maps and preserving camera state
## across menu scene changes.

const PIXEL_SCALE := 3.0
const TILE_SIZE := 16
const VIEW_W := 460.0
const VIEW_H := 260.0

const BIOME_PROPS := {
	"Grass": [
		"grass_tree_oak.png", "grass_tree_round.png", "grass_tree_pine.png",
		"grass_bush.png", "grass_berry_bush.png", "grass_stump.png",
		"grass_fence_h.png", "grass_rock_moss.png", "barrel.png",
	],
	"Dungeon": [
		"dungeon_pillar.png", "dungeon_pillar_chain.png", "dungeon_well.png",
		"dungeon_brazier.png", "dungeon_barrel.png", "dungeon_crate.png",
		"dungeon_altar.png", "dungeon_skeleton.png",
	],
	"Snow": [
		"snow_pine_sm.png", "snow_pine_lg.png", "snow_igloo.png",
		"snow_tent.png", "snow_campfire.png", "snow_snowman.png",
		"ice_crystal.png", "snow_crate.png", "snow_fence_h.png",
	],
	"Sand": [
		"sand_palm_tall.png", "sand_palm_short.png", "sand_cactus_lg.png",
		"sand_cactus_bloom.png", "sand_pillar.png", "sand_altar.png",
		"sand_tent.png", "sand_campfire.png", "sand_urn.png",
	],
	"CrystalCaves": [
		"crystal_amethyst_lg.png", "crystal_aqua.png", "crystal_pillar_lit.png",
		"crystal_fountain.png", "crystal_minecart.png", "crystal_shroom_lg.png",
		"crystal_cache.png", "crystal_barrel.png", "crystal_brazier.png", "crystal_lantern.png",
	],
	"Hell": [
		"hell_pillar_lit.png", "hell_pillar_broken.png", "hell_lava_geyser.png",
		"hell_volcano_vent.png", "hell_brazier.png", "hell_barrel.png",
		"hell_cauldron.png", "hell_tree_lg.png", "hell_demon_skull.png",
	],
}

const BIOME_MOBS := {
	"Grass": ["Slime", "Goblin", "Shroom", "Bee", "Bat"],
	"Dungeon": ["Skeleton", "Cultist", "Ghost", "Skull", "Crypt_Ghoul"],
	"Snow": ["Frost_Wolf", "Snowman", "Frozen_Draugr", "Ice_Banshee", "Frost_Wisp"],
	"Sand": ["Scorpion", "Jackal_Raider", "Mummy", "Dust_Sprite", "Snake"],
	"CrystalCaves": ["Crystal_Mite", "Glow_Bat", "Spore_Puff", "Amethyst_Spider", "Prism_Wraith"],
	"Hell": ["Imp", "Ash_Hound", "Cinder_Cultist", "Hell_Fiend", "Flame_Skull"],
}

const BIOME_TINTS := {
	"Grass": Color(0.54, 0.62, 0.56, 1.0),
	"Dungeon": Color(0.46, 0.50, 0.62, 1.0),
	"Snow": Color(0.58, 0.68, 0.80, 1.0),
	"Sand": Color(0.68, 0.58, 0.46, 1.0),
	"CrystalCaves": Color(0.56, 0.48, 0.72, 1.0),
	"Hell": Color(0.68, 0.44, 0.38, 1.0),
}

const BIOME_GLOW := {
	"Grass": Color(0.45, 0.92, 0.55),
	"Dungeon": Color(0.95, 0.22, 0.32),
	"Snow": Color(0.48, 0.86, 1.0),
	"Sand": Color(1.0, 0.66, 0.24),
	"CrystalCaves": Color(0.76, 0.40, 1.0),
	"Hell": Color(1.0, 0.36, 0.14),
}

# Shared camera & biome state so switching between Title <-> Map Select keeps
# the exact same camera position and seamless biome tour without snapping.
static var _shared_biome := "Dungeon"
static var _shared_cam := Vector2.ZERO
static var _shared_cycle_t := 0.0

var biome_id := "Dungeon"
var auto_cycle := true
var cycle_interval := 6.5

var _world: Node2D
var _floor_layer: Node2D
var _entities: Node2D
var _fx_overlay: Node2D
var _fade_rect: ColorRect
var _fade_tween: Tween

var _floor_tex: Texture2D
var _tile_variants := 4
var _cam_pos := Vector2.ZERO
var _pan_vel := Vector2(15.0, 4.5)
var _pan_burst := 0.0
var _cycle_t := 0.0

var _props: Array[Dictionary] = []
var _mobs: Array[Dictionary] = []
var _flyers: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _t := 0.0


class FloorCanvas extends Node2D:
	var owner_bg: LiveTitleBackdrop
	func _draw() -> void:
		if owner_bg != null:
			owner_bg._draw_floor(self)


class FxCanvas extends Node2D:
	var owner_bg: LiveTitleBackdrop
	func _draw() -> void:
		if owner_bg != null:
			owner_bg._draw_fx(self)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Keep the entire live backdrop strictly behind all Control UI nodes (z=0).
	z_index = -10
	z_as_relative = false

	# Resume seamlessly from wherever the previous menu screen left the camera.
	biome_id = _shared_biome if DB.MAPS.has(_shared_biome) else "Dungeon"
	_cam_pos = _shared_cam
	_cycle_t = _shared_cycle_t

	_world = Node2D.new()
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	add_child(_world)

	_floor_layer = FloorCanvas.new()
	_floor_layer.owner_bg = self
	_floor_layer.z_index = 0
	_world.add_child(_floor_layer)

	_entities = Node2D.new()
	_entities.y_sort_enabled = true
	_entities.z_index = 1
	_world.add_child(_entities)

	_fx_overlay = FxCanvas.new()
	_fx_overlay.owner_bg = self
	_fx_overlay.z_index = 3
	_world.add_child(_fx_overlay)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.03, 0.04, 0.06, 0.0)
	_fade_rect.z_index = 5  # above _floor_layer (0), _entities (1), flyers (2), _fx_overlay (3); still below UI (z=0 absolute)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	for i in 24:
		_motes.append({
			"x": randf_range(0.0, VIEW_W),
			"y": randf_range(0.0, VIEW_H),
			"spd_y": randf_range(6.0, 14.0),
			"phase": randf() * TAU,
			"accent": randf() < 0.50,
		})

	_apply_biome(biome_id)


func set_biome(new_biome: String, animate := true) -> void:
	if not DB.MAPS.has(new_biome):
		return
	if new_biome == biome_id and not _props.is_empty():
		return
	_shared_biome = new_biome
	if not animate or not is_inside_tree():
		biome_id = new_biome
		if _entities != null:
			_apply_biome(biome_id)
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade_rect, "color:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(func() -> void:
		biome_id = new_biome
		_apply_biome(biome_id)
	)
	_fade_tween.tween_interval(0.06)
	_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _apply_biome(bid: String) -> void:
	var map_data: Dictionary = DB.MAPS.get(bid, DB.MAPS["Dungeon"])
	_floor_tex = load(str(map_data["tiles"]))
	_tile_variants = 8 if bid == "CrystalCaves" else 4

	for c in _entities.get_children():
		c.queue_free()
	_props.clear()
	_mobs.clear()
	_flyers.clear()

	# Biome props scattered across the scrolling viewport.
	var prop_files: Array = BIOME_PROPS.get(bid, ["pillar.png"])
	var prop_textures: Array[Texture2D] = []
	for pf in prop_files:
		var t: Texture2D = load(DB.SPRITES_DIR + "/Props/" + str(pf))
		if t != null:
			prop_textures.append(t)

	for i in 10:
		if prop_textures.is_empty():
			break
		var sp := Sprite2D.new()
		var idx := i % prop_textures.size()
		sp.texture = prop_textures[idx]
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var is_light: bool = str(prop_files[idx]) in [
			"brazier.png", "lantern_post.png", "crystal_cache.png", "ice_crystal.png",
			"dungeon_brazier.png", "dungeon_altar.png",
			"snow_campfire.png", "sand_campfire.png",
			"hell_brazier.png", "hell_pillar_lit.png", "hell_lava_geyser.png", "hell_cauldron.png",
			"crystal_brazier.png", "crystal_lantern.png", "crystal_pillar_lit.png", "crystal_fountain.png",
		]
		var wx := _cam_pos.x + randf_range(0.0, VIEW_W)
		var wy := _cam_pos.y + randf_range(18.0, VIEW_H - 18.0)
		sp.modulate = Color(0.84, 0.86, 0.94) if not is_light else Color.WHITE
		_entities.add_child(sp)
		_props.append({"node": sp, "world": Vector2(wx, wy), "light": is_light})

	# Add each biome's custom Monolith landmark drifting in the panning world.
	var mono := Sprite2D.new()
	mono.texture = SpriteLib.monolith_texture(bid)
	mono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mono.scale = Vector2(1.25, 1.30)
	_entities.add_child(mono)
	_props.append({"node": mono, "world": _cam_pos + Vector2(310.0, 128.0), "light": true})

	# Roaming biome monsters.
	var roster: Array = BIOME_MOBS.get(bid, ["Skeleton", "Bat"])
	for i in 10:
		var eid: String = str(roster[i % roster.size()])
		var sp := AnimatedSprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.sprite_frames = SpriteLib.enemy_frames(eid)
		sp.scale = _enemy_sprite_scale(eid, sp.sprite_frames)
		sp.play("Move")
		var wx := _cam_pos.x + randf_range(20.0, VIEW_W - 20.0)
		var wy := _cam_pos.y + randf_range(24.0, VIEW_H - 24.0)
		sp.modulate = Color(0.86, 0.88, 0.96, 0.84 if eid in ["Ghost", "Ice_Banshee", "Prism_Wraith"] else 0.95)
		_entities.add_child(sp)
		_mobs.append({
			"node": sp,
			"world": Vector2(wx, wy),
			"vel": Vector2(randf_range(-11.0, -3.5), randf_range(-4.5, 4.5)),
		})

	# Swooping flyers gliding across the arena.
	var flyer_id := "Glow_Bat" if bid == "CrystalCaves" else ("Frost_Wisp" if bid == "Snow" else ("Dust_Sprite" if bid == "Sand" else "Bat"))
	for i in 8:
		var b := AnimatedSprite2D.new()
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.sprite_frames = SpriteLib.enemy_frames(flyer_id)
		b.scale = _enemy_sprite_scale(flyer_id, b.sprite_frames)
		b.play("Move")
		var bx := randf_range(0.0, VIEW_W)
		var by := randf_range(22.0, VIEW_H - 36.0)
		b.position = Vector2(bx, by)
		b.flip_h = true
		b.modulate = Color(0.78, 0.82, 0.92, 0.84)
		b.z_index = 2
		_entities.add_child(b)
		_flyers.append({
			"node": b,
			"base_y": by,
			"spd": randf_range(16.0, 30.0),
			"amp": randf_range(5.0, 11.0),
			"phase": randf() * TAU,
		})

	if _floor_layer != null:
		_floor_layer.queue_redraw()


func _enemy_sprite_scale(eid: String, frames: SpriteFrames) -> Vector2:
	var ft := frames.get_frame_texture("Move", 0)
	var cell_norm := (float(DB.ENEMY_CELL) / float(ft.get_height())) if (ft != null and ft.get_height() > DB.ENEMY_CELL) else 1.0
	var data_scale := float(DB.enemy_data(eid).get("scale", 1.0)) if (DB.ENEMIES.has(eid) or DB.ELITES.has(eid)) else 1.0
	return Vector2.ONE * (cell_norm * data_scale)


func _process(delta: float) -> void:
	_t += delta
	var vp := size
	if vp.x > 0.0 and vp.y > 0.0:
		var sx := maxf(PIXEL_SCALE, ceilf(vp.x / 426.0))
		var sy := maxf(PIXEL_SCALE, ceilf(vp.y / 240.0))
		var scl := maxf(sx, sy)
		_world.scale = Vector2(scl, scl)

	# Seamless continuous biome tour (Title Screen + Map Select).
	if auto_cycle:
		_cycle_t += delta
		_shared_cycle_t = _cycle_t
		if _cycle_t >= cycle_interval:
			_cycle_t = 0.0
			_shared_cycle_t = 0.0
			var cur_i := DB.MAP_ORDER.find(biome_id)
			var next_id: String = DB.MAP_ORDER[wrapi(cur_i + 1, 0, DB.MAP_ORDER.size())]
			set_biome(next_id, true)

	# Continuous camera pan + ease-out sweep burst on biome transition.
	_pan_burst = maxf(0.0, _pan_burst - delta * 210.0)
	var sway_y := sin(_t * 0.35) * 3.5
	var pan_speed := _pan_vel + Vector2(_pan_burst, sway_y + _pan_burst * 0.20)
	_cam_pos += pan_speed * delta
	_shared_cam = _cam_pos

	for p in _props:
		var wpos: Vector2 = p["world"]
		var rel := wpos - _cam_pos
		rel.x = fposmod(rel.x, VIEW_W) - 16.0
		rel.y = fposmod(rel.y, VIEW_H) - 10.0
		var sp: Sprite2D = p["node"]
		sp.position = rel

	for m in _mobs:
		var wpos: Vector2 = m["world"]
		var vel: Vector2 = m["vel"]
		wpos += vel * delta
		m["world"] = wpos
		var rel := wpos - _cam_pos
		rel.x = fposmod(rel.x, VIEW_W) - 16.0
		rel.y = fposmod(rel.y, VIEW_H) - 10.0
		var sp: AnimatedSprite2D = m["node"]
		sp.flip_h = vel.x < 0.0
		sp.position = rel

	for f in _flyers:
		var sp: AnimatedSprite2D = f["node"]
		var nx := sp.position.x - float(f["spd"]) * delta
		if nx < -24.0:
			nx = VIEW_W + 16.0
			f["base_y"] = randf_range(22.0, VIEW_H - 36.0)
		var ny := float(f["base_y"]) + sin(_t * 3.2 + float(f["phase"])) * float(f["amp"])
		sp.position = Vector2(nx, ny)

	for pt in _motes:
		pt["y"] = float(pt["y"]) - float(pt["spd_y"]) * delta
		pt["x"] = float(pt["x"]) + sin(_t * 1.4 + float(pt["phase"])) * 4.0 * delta
		if float(pt["y"]) < -6.0:
			pt["y"] = VIEW_H + 4.0
			pt["x"] = randf_range(0.0, VIEW_W)

	if _floor_layer != null:
		_floor_layer.queue_redraw()
	if _fx_overlay != null:
		_fx_overlay.queue_redraw()


func _draw_floor(canvas: Node2D) -> void:
	if _floor_tex == null:
		return
	var tint: Color = BIOME_TINTS.get(biome_id, Color(0.5, 0.52, 0.6))
	var start_tx := int(floor(_cam_pos.x / float(TILE_SIZE)))
	var start_ty := int(floor(_cam_pos.y / float(TILE_SIZE)))
	var off_x := -fposmod(_cam_pos.x, float(TILE_SIZE))
	var off_y := -fposmod(_cam_pos.y, float(TILE_SIZE))
	var cols := 31
	var rows := 19
	for y in rows:
		var ty := start_ty + y
		for x in cols:
			var tx := start_tx + x
			var h := posmod((tx * 73856093) ^ (ty * 19349663), _tile_variants)
			var src := Rect2(h * TILE_SIZE, 0, TILE_SIZE, TILE_SIZE)
			var dst := Rect2(off_x + x * TILE_SIZE, off_y + y * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			canvas.draw_texture_rect_region(_floor_tex, dst, src, tint)


func _draw_fx(canvas: Node2D) -> void:
	var glow_col: Color = BIOME_GLOW.get(biome_id, Color(0.95, 0.24, 0.34))
	for i in _props.size():
		if not bool(_props[i]["light"]):
			continue
		var sp: Sprite2D = _props[i]["node"]
		var flk := 0.5 + 0.5 * sin(_t * 6.5 + float(i) * 1.9)
		canvas.draw_circle(sp.position + Vector2(0, -4), 20.0 + 3.0 * flk, Color(glow_col.r, glow_col.g, glow_col.b, 0.12 + 0.04 * flk))

	for pt in _motes:
		var col := Color(glow_col.r, glow_col.g, glow_col.b, 0.65) if bool(pt["accent"]) else Color(0.80, 0.88, 0.96, 0.45)
		canvas.draw_rect(Rect2(float(pt["x"]), float(pt["y"]), 1.5, 1.5), col)
