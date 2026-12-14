class_name Fx
## One-shot animated effects (strips from the FX folder + weapon visuals).


## Play any strip meta (from DB.FX_SHEETS or DB.PROJ_SHEETS) once, then free.
## meta = [file, cell_w, cell_h, frames, fps]
## `pivot_offset` shifts the sprite's local origin (AnimatedSprite2D.offset) so a
## sheet whose handle/pivot is not the cell centre can be anchored correctly.
static func play_strip(parent: Node, pos: Vector2, meta: Array, fx_scale := 1.0, flip := false, rot := 0.0, alpha := 1.0, pivot_offset := Vector2.ZERO, tint := Color.WHITE, flip_v := false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var s := AnimatedSprite2D.new()
	var key: String = meta[0]
	s.sprite_frames = SpriteLib.strip_frames(key, meta[0], meta[1], meta[2], meta[3], meta[4], false)
	s.position = pos
	s.scale = Vector2.ONE * fx_scale
	s.offset = pivot_offset
	s.flip_h = flip
	s.flip_v = flip_v
	s.rotation = rot
	s.modulate = Color(tint.r, tint.g, tint.b, tint.a * alpha)
	s.z_index = 8
	parent.add_child(s)
	s.play("fx")
	s.animation_finished.connect(s.queue_free)


const FX_BASE_SCALE := {
	"big_explosion": 0.75,
	"time_stop": 0.70,
	"vacuum_pull": 0.65,
}

const FX_OFFSET := {
	"big_explosion": Vector2(0, -49),
	"time_stop": Vector2(0, 4),
	"vacuum_pull": Vector2(0, -4),
}


static func spawn(parent: Node, pos: Vector2, fx_name: String, fx_scale := 1.0, flip := false, rot := 0.0) -> void:
	var base_s := float(FX_BASE_SCALE.get(fx_name, 1.0))
	var off: Vector2 = FX_OFFSET.get(fx_name, Vector2.ZERO)
	play_strip(parent, pos, DB.FX_SHEETS[fx_name], fx_scale * base_s, flip, rot, 1.0, off)


static func explosion(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "explosion", fx_scale)


static func poof(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "poof", fx_scale)


static func sparkle(parent: Node, pos: Vector2, fx_scale := 1.0) -> void:
	spawn(parent, pos, "sparkle", fx_scale)


## Expanding runic-circle shockwave for level-up knockback.
static func shockwave(parent: Node, pos: Vector2, max_radius := 100.0, color := Color(1.0, 1.0, 1.0), duration := 0.36) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var meta: Array = DB.FX_SHEETS["level_up_wave"]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SpriteLib.strip_frames("level_up_wave", meta[0], meta[1], meta[2], meta[3], meta[4], true)
	s.position = pos
	s.z_index = 7
	s.scale = Vector2.ONE * 0.35
	s.modulate = Color(color.r, color.g, color.b, 0.95)
	parent.add_child(s)
	s.play("fx")
	var target_scale := max_radius * 2.0 / float(meta[1])
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * target_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "rotation", 0.55, duration)
	tw.tween_property(s, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


static var _elem_fx_window := 0
static var _elem_fx_count := 0


## Rate-limited elemental hit spark so every elemental attack reads clearly
## without flooding the scene tree in dense 300-enemy waves.
static func elem_hit(parent: Node, pos: Vector2, color: Color, big := false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if not big:
		var bucket := Time.get_ticks_msec() / 100
		if bucket != _elem_fx_window:
			_elem_fx_window = bucket
			_elem_fx_count = 0
		if _elem_fx_count >= 12:
			return
		_elem_fx_count += 1
	var tint := Color(minf(color.r * 1.35, 1.8), minf(color.g * 1.35, 1.8), minf(color.b * 1.35, 1.8), 0.95)
	play_strip(parent, pos, DB.FX_SHEETS["sparkle"], 1.15 if big else 0.65, false, randf() * TAU, 0.95, Vector2.ZERO, tint)


## Jagged glowing lightning arc between two world points (Lightning chain visual).
static func chain_arc(parent: Node, from_pos: Vector2, to_pos: Vector2, color := Color(1.0, 0.92, 0.30)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 2.0:
		return
	var perp := Vector2(-diff.y, diff.x) / dist
	var pts := PackedVector2Array()
	var segs := 4
	pts.append(from_pos)
	for i in range(1, segs):
		var t := float(i) / float(segs)
		var jitter := randf_range(-9.0, 9.0)
		pts.append(from_pos.lerp(to_pos, t) + perp * jitter)
	pts.append(to_pos)

	var outer := Line2D.new()
	outer.points = pts
	outer.width = 3.2
	outer.default_color = Color(color.r, color.g, color.b, 0.92)
	outer.z_index = 9
	var inner := Line2D.new()
	inner.points = pts
	inner.width = 1.2
	inner.default_color = Color(1.0, 1.0, 0.95, 0.98)
	outer.add_child(inner)
	parent.add_child(outer)

	var tw := outer.create_tween()
	tw.tween_property(outer, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(outer.queue_free)


## Compact, snappy black-hole void sprite where Void Core procs (~0.32s total).
static func gravity_well(parent: Node, pos: Vector2, radius := 64.0, _color := Color(0.72, 0.38, 1.0)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var meta: Array = DB.FX_SHEETS["elem_void_well"]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SpriteLib.strip_frames("elem_void_well", meta[0], meta[1], meta[2], meta[3], meta[4], false)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	s.z_index = 7
	var target_scale := clampf(radius * 0.72 / float(meta[1]), 0.75, 1.55)
	s.scale = Vector2.ONE * (target_scale * 0.55)
	s.modulate = Color(1.0, 1.0, 1.0, 0.98)
	parent.add_child(s)
	s.play("fx")
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "rotation", -0.8, 0.32)
	tw.chain().tween_property(s, "scale", Vector2.ONE * 0.15, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(s.queue_free)


## Expanding hollow ragged fire shockwave ring for Fire Core corpse explosion.
static func fire_ring(parent: Node, pos: Vector2, radius := 68.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var meta: Array = DB.FX_SHEETS["elem_fire_ring"]
	var s := AnimatedSprite2D.new()
	s.sprite_frames = SpriteLib.strip_frames("elem_fire_ring", meta[0], meta[1], meta[2], meta[3], meta[4], false)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pos
	s.z_index = 7
	s.rotation = randf() * TAU
	var target_scale := clampf(radius * 2.1 / float(meta[1]), 1.4, 3.4)
	s.scale = Vector2.ONE * (target_scale * 0.65)
	parent.add_child(s)
	s.play("fx")
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2.ONE * target_scale, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


## Unique pixel-art animated burst for each of the 6 Elemental Synergies.
static func synergy_burst(parent: Node, pos: Vector2, rx_id: String, fx_scale := 1.75) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var key := "syn_" + rx_id
	if not DB.FX_SHEETS.has(key):
		return
	play_strip(parent, pos, DB.FX_SHEETS[key], fx_scale, false, 0.0, 1.0, Vector2.ZERO, Color.WHITE)
