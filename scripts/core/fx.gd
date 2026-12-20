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


# ---------------------------------------------------------------------------
# Unique Per-Shrine Card-Pick VFX (replaces generic expanding shockwave ring)
# ---------------------------------------------------------------------------
class _ShrineBurstFx extends Node2D:
	var kind := "greed" # "greed", "blood", "forge"
	var col := Color(1.0, 0.85, 0.3)
	var dur := 0.72
	var t := 0.0
	var bits: Array = []

	func setup(k: String, c: Color) -> void:
		kind = k
		col = c
		z_index = 9
		match kind:
			"greed":
				dur = 0.78
				# 14 arcing gold coins + 6 swirling violet omen wisps
				for i in 14:
					var ang := -PI * 0.5 + randf_range(-1.15, 1.15)
					var spd := randf_range(70.0, 155.0)
					bits.append({
						"type": "coin",
						"vx": cos(ang) * spd,
						"vy": sin(ang) * spd - 35.0,
						"spin": randf_range(8.0, 16.0),
						"phase": randf() * TAU,
					})
				for i in 6:
					bits.append({
						"type": "omen",
						"ang": TAU * float(i) / 6.0,
						"r": randf_range(34.0, 52.0),
					})
			"blood":
				dur = 0.68
				# 6 jagged crimson ritual slashes + 12 rising blood droplets
				for i in 6:
					bits.append({
						"type": "spike",
						"ang": TAU * float(i) / 6.0 + randf_range(-0.12, 0.12),
						"len": randf_range(34.0, 52.0),
					})
				for i in 12:
					bits.append({
						"type": "drop",
						"x": randf_range(-34.0, 34.0),
						"y": randf_range(-6.0, 14.0),
						"vy": randf_range(-55.0, -110.0),
						"sz": randf_range(2.0, 3.5),
					})
			"forge":
				dur = 0.72
				# 16 bouncing anvil sparks + 4 spiraling elemental infusion runes
				for i in 16:
					var ang := randf_range(-PI * 0.92, -PI * 0.08)
					var spd := randf_range(85.0, 185.0)
					bits.append({
						"type": "spark",
						"vx": cos(ang) * spd,
						"vy": sin(ang) * spd,
						"hot": i % 3 == 0,
					})
				for i in 4:
					bits.append({
						"type": "rune",
						"ang": TAU * float(i) / 4.0,
						"r0": 56.0,
					})

	func _process(delta: float) -> void:
		t += delta
		if t >= dur:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var u := clampf(t / dur, 0.0, 1.0)
		var fade := 1.0 - pow(u, 1.8)
		match kind:
			"greed":
				# Vertical gilded treasure beam flashing upward (no circular shockwave!)
				if u < 0.45:
					var bu := u / 0.45
					var bw := (1.0 - bu) * 26.0
					var ba := (1.0 - bu) * 0.45
					draw_rect(Rect2(-bw * 0.5, -120.0, bw, 132.0), Color(1.0, 0.86, 0.30, ba))
					draw_rect(Rect2(-bw * 0.2, -120.0, bw * 0.4, 132.0), Color(1.0, 0.98, 0.78, ba * 1.1))
				# Arcing spinning gold coins + inward-curling violet omen wisps
				for b in bits:
					if b["type"] == "coin":
						var x: float = float(b["vx"]) * t
						var y: float = float(b["vy"]) * t + 0.5 * 340.0 * t * t
						var w := maxf(1.5, absf(cos(t * float(b["spin"]) + float(b["phase"]))) * 5.0)
						draw_rect(Rect2(x - w * 0.5, y - 2.5, w, 5.0), Color(1.0, 0.84, 0.22, fade))
						draw_rect(Rect2(x - w * 0.25, y - 1.5, maxf(1.0, w * 0.5), 2.0), Color(1.0, 0.98, 0.75, fade))
					else:
						var a: float = float(b["ang"]) + u * 3.8
						var r: float = float(b["r"]) * (1.0 - u * 0.65)
						var p := Vector2(cos(a) * r, sin(a) * r * 0.65)
						var tail := Vector2(cos(a - 0.35) * (r + 8.0), sin(a - 0.35) * (r + 8.0) * 0.65)
						draw_line(tail, p, Color(0.68, 0.24, 0.96, fade * 0.85), 2.0)
						draw_rect(Rect2(p.x - 1.5, p.y - 1.5, 3.0, 3.0), Color(0.95, 0.65, 1.0, fade))
			"blood":
				# Ground crimson ritual hexagram (2 rotated triangles) that contracts & burns away
				var sr := 42.0 * (1.15 - 0.25 * u)
				var sig_col := Color(0.92, 0.12, 0.18, fade * 0.90)
				for tri in 2:
					var pts := PackedVector2Array()
					var base_a := (PI / 6.0) + float(tri) * (PI / 3.0) + u * 0.6
					for k in 4:
						var a := base_a + float(k % 3) * (TAU / 3.0)
						pts.append(Vector2(cos(a) * sr, sin(a) * sr * 0.65))
					draw_polyline(pts, sig_col, 2.0)
				# Jagged crimson blood spikes slashing upward + rising blood droplets
				for b in bits:
					if b["type"] == "spike":
						var sp_u := clampf(u * 2.2, 0.0, 1.0)
						var a: float = float(b["ang"])
						var r0 := 14.0
						var r1 := r0 + float(b["len"]) * sin(sp_u * PI)
						var p0 := Vector2(cos(a) * r0, sin(a) * r0 * 0.65)
						var p1 := Vector2(cos(a) * r1, sin(a) * r1 * 0.65 - sp_u * 18.0)
						draw_line(p0, p1, Color(1.0, 0.18, 0.24, fade), 2.5)
						draw_line(p0, p1, Color(1.0, 0.72, 0.72, fade * 0.8), 1.0)
					else:
						var x: float = float(b["x"])
						var y: float = float(b["y"]) + float(b["vy"]) * t
						var sz: float = float(b["sz"])
						draw_rect(Rect2(x - sz * 0.5, y - sz, sz, sz * 1.6), Color(0.88, 0.10, 0.18, fade))
			"forge":
				# Blazing vertical anvil hammer-strike beam descending onto the hero
				if u < 0.42:
					var bu := u / 0.42
					var bw := (1.0 - bu) * 32.0
					var ba := (1.0 - bu) * 0.72
					draw_rect(Rect2(-bw * 0.5, -140.0, bw, 150.0), Color(col.r, col.g, col.b, ba))
					draw_rect(Rect2(-bw * 0.22, -140.0, bw * 0.44, 150.0), Color(1.0, 0.98, 0.90, ba * 1.2))
				# Hot bouncing anvil sparks + 4 elemental diamond runes spiraling INWARD to infuse the hero!
				for b in bits:
					if b["type"] == "spark":
						var x: float = float(b["vx"]) * t
						var raw_y: float = float(b["vy"]) * t + 0.5 * 420.0 * t * t
						var y := minf(raw_y, 10.0) if raw_y < 10.0 else (10.0 - absf(raw_y - 10.0) * 0.45)
						var sc := Color(1.0, 0.98, 0.82, fade) if bool(b["hot"]) else Color(col.r, col.g, col.b, fade)
						draw_rect(Rect2(x - 1.5, y - 1.5, 3.0, 3.0), sc)
					else:
						var ru := clampf(u * 1.45, 0.0, 1.0)
						var a: float = float(b["ang"]) + ru * TAU * 1.25
						var r: float = float(b["r0"]) * (1.0 - ru * ru)
						var p := Vector2(cos(a) * r, sin(a) * r * 0.75 - 6.0)
						var d := 4.5 * (1.0 - ru * 0.4)
						var diamond := PackedVector2Array([
							p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0),
						])
						draw_colored_polygon(diamond, Color(col.r, col.g, col.b, (1.0 - ru * 0.3) * 0.95))
						draw_rect(Rect2(p.x - 1.0, p.y - 1.0, 2.0, 2.0), Color(1.0, 1.0, 1.0, 1.0 - ru * 0.3))


static func shrine_greed_burst(parent: Node, pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := _ShrineBurstFx.new()
	fx.position = pos
	fx.setup("greed", Color(1.0, 0.84, 0.25))
	parent.add_child(fx)


static func shrine_blood_burst(parent: Node, pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := _ShrineBurstFx.new()
	fx.position = pos
	fx.setup("blood", Color(0.92, 0.14, 0.20))
	parent.add_child(fx)


static func shrine_forge_burst(parent: Node, pos: Vector2, elem_col: Color) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := _ShrineBurstFx.new()
	fx.position = pos
	fx.setup("forge", elem_col)
	parent.add_child(fx)
