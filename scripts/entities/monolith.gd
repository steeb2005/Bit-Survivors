class_name Monolith
extends Node2D
## Gauntlet mode objective entity:
##   - "monolith": Uses a unique biome-specific pixel-art sprite (Grass,
##                 Dungeon, Snow, Sand, CrystalCaves). Touching it awakens the
##                 map's next boss AND spawns a native horde, keeping the
##                 Monolith active with a biome-themed arcane ring until the
##                 boss is defeated, at which point it shatters.
##   - "portal":   Optional Rift Portal fallback.

var main: Node = null
var kind := "monolith"       # "monolith" | "portal"
var biome_id := "Dungeon"
var radius := DB.MONOLITH_RADIUS
var boss_ring_radius := 132.0
var active := true           # true while awaiting player activation (shows indicator)
var triggered := false
var boss_active := false     # true while its summoned boss is still alive

var _pulse_t := 0.0
var _draw_t := 0.0
var _color := Color(0.96, 0.30, 0.52)
var _sprite: Sprite2D = null
var _beam: _BeaconBeam = null
var _motes: Array = []


class _BeaconBeam extends Node2D:
	var owner_monolith: Node2D = null

	func _draw() -> void:
		if owner_monolith == null or not owner_monolith.boss_active:
			return
		var col: Color = owner_monolith._color
		var t: float = owner_monolith._pulse_t
		var pulse := 0.5 + 0.5 * sin(t * 5.2)
		var beam_h := 420.0
		var w_outer := 30.0 + 6.0 * pulse
		var w_mid := 15.0 + 3.0 * pulse
		var w_core := 6.5 + 1.5 * pulse

		# Soft vertical beam segmented upward so it fades cleanly into the sky.
		var segs := 7
		var seg_h := beam_h / float(segs)
		for i in segs:
			var frac := float(i) / float(segs)
			var fade := pow(1.0 - frac, 1.35)
			var y_top := -16.0 - float(i + 1) * seg_h
			draw_rect(Rect2(-w_outer * 0.5, y_top, w_outer, seg_h + 1.0), Color(col.r, col.g, col.b, (0.14 + 0.06 * pulse) * fade))
			draw_rect(Rect2(-w_mid * 0.5, y_top, w_mid, seg_h + 1.0), Color(col.r, col.g, col.b, (0.28 + 0.08 * pulse) * fade))
			draw_rect(Rect2(-w_core * 0.5, y_top, w_core, seg_h + 1.0), Color(1.0, 0.98, 0.95, (0.58 + 0.16 * pulse) * fade))

		# Rising light pulses traveling up the beacon column.
		for i in 2:
			var pt := fmod(t * 0.85 + float(i) * 0.5, 1.0)
			var py := -16.0 - pt * (beam_h * 0.88)
			var pa := sin(pt * PI) * 0.65
			var pw := w_mid * (1.0 - pt * 0.35)
			draw_rect(Rect2(-pw * 0.5, py - 5.0, pw, 10.0), Color(1.0, 0.98, 0.92, pa))


func setup(p_main: Node, p_kind: String, pos: Vector2, p_biome_id := "") -> void:
	main = p_main
	kind = p_kind if p_kind == "portal" else "monolith"
	biome_id = p_biome_id if DB.MAPS.has(p_biome_id) else G.current_map_id()
	radius = DB.PORTAL_RADIUS if kind == "portal" else DB.MONOLITH_RADIUS
	_color = Color(0.30, 0.92, 1.0) if kind == "portal" else DB.monolith_color(biome_id)
	global_position = pos
	active = true
	triggered = false
	boss_active = false
	_pulse_t = randf() * TAU
	_draw_t = 0.0
	z_index = 0

	if kind == "monolith":
		if _sprite == null:
			_sprite = Sprite2D.new()
			_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_sprite.z_index = 1
			add_child(_sprite)
		_sprite.texture = SpriteLib.monolith_texture(biome_id)
		_sprite.position = Vector2(0.0, -16.0)
		_sprite.scale = Vector2(1.12, 1.12)
		_sprite.modulate = Color.WHITE
		_sprite.visible = true
	elif _sprite != null:
		_sprite.visible = false

	if _beam == null:
		_beam = _BeaconBeam.new()
		_beam.owner_monolith = self
		_beam.z_index = 7
		add_child(_beam)
	_beam.visible = false

	_motes.clear()
	var mote_count := 10 if kind == "portal" else 8
	for i in mote_count:
		_motes.append({
			"ang": TAU * float(i) / float(mote_count) + randf_range(-0.2, 0.2),
			"rad": randf_range(12.0, radius * 0.82),
			"phase": randf(),
			"spd": randf_range(0.38, 0.72),
			"sz": randf_range(1.8, 3.0),
		})
	queue_redraw()


func indicator_label() -> String:
	return L.t("hud.portal") if kind == "portal" else L.t("hud.monolith")


func indicator_color() -> Color:
	return _color


func _is_locked() -> bool:
	return kind == "monolith" and main != null and main.active_boss != null and is_instance_valid(main.active_boss)


func shatter() -> void:
	boss_active = false
	active = false
	if main != null and main.fx_layer != null:
		Fx.shockwave(main.fx_layer, global_position, boss_ring_radius * 0.95, _color, 0.50)
		Fx.sparkle(main.fx_layer, global_position + Vector2(0, -12), 1.8)
	queue_free()


func _physics_process(delta: float) -> void:
	if main == null or main.game_over or main.won:
		return
	if main.player == null or not is_instance_valid(main.player) or not main.player.alive:
		return

	_pulse_t += delta
	var dist_sq := global_position.distance_squared_to(main.player.global_position)

	if active and not triggered:
		var locked := _is_locked()
		if not locked and dist_sq <= radius * radius:
			_trigger()
			return
		if _sprite != null and _sprite.visible:
			var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.8)
			_sprite.position.y = -16.0 + sin(_pulse_t * 2.2) * 1.4
			if locked:
				_sprite.modulate = Color(0.55, 0.55, 0.65, 0.78)
			else:
				_sprite.modulate = Color(1.0 + 0.14 * pulse, 1.0 + 0.14 * pulse, 1.0 + 0.14 * pulse, 1.0)
	elif boss_active:
		if _sprite != null and _sprite.visible:
			var pulse := 0.5 + 0.5 * sin(_pulse_t * 6.5)
			_sprite.position.y = -16.0 + sin(_pulse_t * 4.2) * 1.8
			_sprite.modulate = Color(1.12 + 0.22 * pulse, 1.06 + 0.18 * pulse, 1.12 + 0.22 * pulse, 1.0)

	if (active or boss_active) and dist_sq <= 560.0 * 560.0:
		_draw_t += delta
		if _draw_t >= 0.05:
			_draw_t = 0.0
			queue_redraw()
			if _beam != null and _beam.visible:
				_beam.queue_redraw()


func _trigger() -> void:
	triggered = true
	active = false
	if main != null and main.fx_layer != null:
		Fx.shockwave(main.fx_layer, global_position, radius * 2.4, _color, 0.45)
		Fx.sparkle(main.fx_layer, global_position, 1.6)
	if kind == "portal":
		Sfx.play("levelup", -2.0)
		if main.has_method("on_portal_entered"):
			main.on_portal_entered(self)
		queue_free()
	else:
		# Keep the Monolith alive in boss_active state so its biome aura ring
		# surrounds it until the boss is defeated!
		boss_active = true
		if _beam != null:
			_beam.visible = true
			_beam.queue_redraw()
		Sfx.play("boss_roar", -3.0)
		if main.has_method("on_monolith_activated"):
			main.on_monolith_activated(self)
		queue_redraw()


func _draw() -> void:
	if not active and not boss_active:
		return
	var locked := active and _is_locked()
	var col := Color(0.48, 0.48, 0.58) if locked else _color
	var pulse := 0.5 + 0.5 * sin(_pulse_t * (5.2 if boss_active else 3.6))
	var rot := _pulse_t * (1.35 if kind == "portal" else (1.15 if boss_active else 0.70))

	if kind == "portal":
		draw_circle(Vector2.ZERO, radius * 1.05, Color(col.r, col.g, col.b, 0.10 + 0.06 * pulse))
		draw_circle(Vector2.ZERO, radius * 0.54, Color(0.06, 0.04, 0.14, 0.92))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.78 + 0.20 * pulse), 2.4, false)
		return

	if boss_active:
		_draw_boss_beacon(col, pulse)
	else:
		# Pre-activation touch ring & rune circle
		draw_circle(Vector2.ZERO, radius, Color(col.r, col.g, col.b, 0.08 + 0.05 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.68 + 0.25 * pulse), 2.2, false)
		if not locked:
			var ripple := fmod(_pulse_t * 0.70, 1.0)
			draw_arc(Vector2.ZERO, radius * (0.85 + 0.40 * ripple), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.38 * (1.0 - ripple)), 1.5, false)
		var inner_r := radius * 0.68
		for i in 6:
			var a0 := rot + TAU * float(i) / 6.0
			draw_arc(Vector2.ZERO, inner_r, a0, a0 + 0.55, 5, Color(1.0, 0.96, 0.92, 0.35 + 0.22 * pulse), 1.4, false)
			var tick_dir := Vector2.from_angle(a0 + 0.275)
			draw_line(tick_dir * (inner_r - 3.5), tick_dir * (inner_r + 3.5), Color(col.r, col.g, col.b, 0.78), 1.6)

	draw_circle(Vector2(0, 4), 17.0, Color(0, 0, 0, 0.45))
	draw_circle(Vector2(0, -20.0), (18.0 if boss_active else 13.0) + 4.0 * pulse, Color(col.r, col.g, col.b, (0.28 if boss_active else 0.16) + 0.10 * pulse))

	# Rising ambient pixel motes
	for m in _motes:
		var t := fmod(float(m["phase"]) + _pulse_t * float(m["spd"]) * (1.5 if boss_active else 1.0), 1.0)
		var ang := float(m["ang"]) + _pulse_t * (0.95 if boss_active else 0.48)
		var rad := float(m["rad"]) * (1.4 if boss_active else 1.0) * (1.0 - t * 0.35)
		var px := cos(ang) * rad
		var py := sin(ang) * rad * 0.50 - t * (54.0 if boss_active else 40.0)
		var alpha := sin(t * PI) * (0.40 if locked else 0.92)
		var sz := float(m["sz"]) * (1.0 - t * 0.25)
		var mcol := Color(1.0, 0.98, 0.92, alpha) if t < 0.35 else Color(col.r, col.g, col.b, alpha)
		draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), mcol)


## Ground pedestal glow beneath the Monolith while its boss is alive (sky beam renders on _beam at z_index = 7).
func _draw_boss_beacon(col: Color, pulse: float) -> void:
	# Compact elliptical pedestal glow directly beneath the monolith (no giant arena ring).
	draw_set_transform(Vector2(0.0, 2.0), 0.0, Vector2(1.0, 0.42))
	var base_r := 26.0 + 4.0 * pulse
	draw_circle(Vector2.ZERO, base_r, Color(col.r, col.g, col.b, 0.30 + 0.12 * pulse))
	draw_arc(Vector2.ZERO, base_r * 0.92, 0.0, TAU, 24, Color(1.0, 0.97, 0.92, 0.65 + 0.20 * pulse), 2.0, false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Unused legacy placeholder kept out of draw path — replaced by _draw_boss_beacon().
func _draw_biome_boss_ring(col: Color, pulse: float, rot: float) -> void:
	var r := boss_ring_radius
	var ripple := fmod(_pulse_t * 0.55, 1.0)
	draw_circle(Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.06 + 0.04 * pulse))
	draw_arc(Vector2.ZERO, r * (0.72 + 0.34 * ripple), 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.36 * (1.0 - ripple)), 1.6, false)

	match biome_id:
		"Grass":
			# Verdant vine-weave ring with orbiting emerald spore diamonds
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.65 + 0.25 * pulse), 2.4, false)
			draw_arc(Vector2.ZERO, r * 0.86, 0.0, TAU, 32, Color(0.72, 1.0, 0.65, 0.38 + 0.18 * pulse), 1.4, false)
			for i in 8:
				var a := rot * 0.7 + TAU * float(i) / 8.0
				var p := Vector2.from_angle(a) * r
				draw_circle(p, 3.8 + 1.2 * pulse, Color(0.75, 1.0, 0.72, 0.88))
		"Dungeon":
			# Blood-crimson jagged gothic sigil ring with 6 inward ritual spikes
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.74 + 0.22 * pulse), 2.6, false)
			draw_arc(Vector2.ZERO, r * 0.88, 0.0, TAU, 32, Color(0.55, 0.08, 0.14, 0.55), 2.0, false)
			for i in 6:
				var a := rot + TAU * float(i) / 6.0
				var dir := Vector2.from_angle(a)
				draw_line(dir * (r + 7.0), dir * (r - 12.0), Color(1.0, 0.42, 0.48, 0.85), 2.2)
				draw_arc(Vector2.ZERO, r * 0.72, a, a + 0.55, 6, Color(col.r, col.g, col.b, 0.55), 1.6, false)
		"Snow":
			# Rotating crystalline hexagonal frost ring with snowflake spokes
			var pts := PackedVector2Array()
			for i in 7:
				var a := rot * 0.55 + TAU * float(i % 6) / 6.0
				pts.append(Vector2.from_angle(a) * r)
			draw_polyline(pts, Color(0.78, 0.96, 1.0, 0.82 + 0.16 * pulse), 2.4, false)
			draw_arc(Vector2.ZERO, r * 0.84, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.42), 1.4, false)
			for i in 6:
				var a := rot * 0.55 + TAU * float(i) / 6.0
				var d := Vector2.from_angle(a)
				draw_line(d * (r - 10.0), d * (r + 8.0), Color(0.92, 0.99, 1.0, 0.88), 1.8)
		"Sand":
			# Radiant golden solar ring with 12 rotating sun-ray ticks
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.74 + 0.20 * pulse), 2.6, false)
			draw_arc(Vector2.ZERO, r * 0.82, 0.0, TAU, 32, Color(1.0, 0.92, 0.55, 0.44), 1.4, false)
			for i in 12:
				var a := rot * 0.65 + TAU * float(i) / 12.0
				var d := Vector2.from_angle(a)
				var len_out := 10.0 if i % 2 == 0 else 5.0
				draw_line(d * (r - 4.0), d * (r + len_out), Color(1.0, 0.88, 0.42, 0.86), 2.0)
		"CrystalCaves":
			# Prismatic amethyst counter-rotating twin crystal rings
			var pts1 := PackedVector2Array()
			var pts2 := PackedVector2Array()
			for i in 9:
				var a1 := rot * 0.8 + TAU * float(i % 8) / 8.0
				var a2 := -rot * 0.6 + TAU * float(i % 8) / 8.0
				pts1.append(Vector2.from_angle(a1) * r)
				pts2.append(Vector2.from_angle(a2) * (r * 0.84))
			draw_polyline(pts1, Color(col.r, col.g, col.b, 0.80 + 0.18 * pulse), 2.2, false)
			draw_polyline(pts2, Color(0.94, 0.72, 1.0, 0.56 + 0.22 * pulse), 1.6, false)
		"Hell":
			# Fiery obsidian-and-gold infernal ring with rotating flame spikes
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.80 + 0.18 * pulse), 2.6, false)
			draw_arc(Vector2.ZERO, r * 0.80, 0.0, TAU, 24, Color(1.0, 0.78, 0.28, 0.52), 1.5, false)
			for i in 8:
				var a := rot * 0.75 + TAU * float(i) / 8.0
				var d := Vector2.from_angle(a)
				draw_line(d * (r - 6.0), d * (r + 10.0), Color(1.0, 0.62, 0.18, 0.90), 2.2)
		_:
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col.r, col.g, col.b, 0.72 + 0.22 * pulse), 2.4, false)
