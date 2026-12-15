class_name Monolith
extends Node2D
## Gauntlet mode objective entity:
##   - "monolith": Touch to awaken the next map boss (locked while a boss is active).
##   - "portal":   Rift Portal spawned after all 3 map bosses fall; touch to advance
##                 to the next map in the Gauntlet sequence.

var main: Node = null
var kind := "monolith"       # "monolith" | "portal"
var radius := DB.MONOLITH_RADIUS
var active := true
var triggered := false

var _pulse_t := 0.0
var _draw_t := 0.0
var _color := Color(0.96, 0.30, 0.52)
var _sprite: Sprite2D = null
var _motes: Array = []


func setup(p_main: Node, p_kind: String, pos: Vector2) -> void:
	main = p_main
	kind = p_kind if p_kind == "portal" else "monolith"
	radius = DB.PORTAL_RADIUS if kind == "portal" else DB.MONOLITH_RADIUS
	_color = Color(0.30, 0.92, 1.0) if kind == "portal" else Color(0.96, 0.30, 0.52)
	global_position = pos
	active = true
	triggered = false
	_pulse_t = randf() * TAU
	_draw_t = 0.0
	z_index = 0

	if kind == "monolith":
		if _sprite == null:
			_sprite = Sprite2D.new()
			_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_sprite.z_index = 1
			add_child(_sprite)
		_sprite.texture = SpriteLib.shrine_texture("greed_obelisk")
		_sprite.position = Vector2(0.0, -16.0)
		_sprite.scale = Vector2(1.08, 1.15)
		_sprite.visible = true
	elif _sprite != null:
		_sprite.visible = false

	_motes.clear()
	var mote_count := 10 if kind == "portal" else 7
	for i in mote_count:
		_motes.append({
			"ang": TAU * float(i) / float(mote_count) + randf_range(-0.2, 0.2),
			"rad": randf_range(10.0, radius * 0.78),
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


func _physics_process(delta: float) -> void:
	if not active or triggered or main == null or main.game_over or main.won:
		return
	if main.player == null or not is_instance_valid(main.player) or not main.player.alive:
		return

	_pulse_t += delta
	var locked := _is_locked()
	var dist_sq := global_position.distance_squared_to(main.player.global_position)
	if not locked and dist_sq <= radius * radius:
		_trigger()
		return

	if _sprite != null and _sprite.visible:
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.8)
		_sprite.position.y = -16.0 + sin(_pulse_t * 2.4) * 1.4
		if locked:
			_sprite.modulate = Color(0.55, 0.50, 0.62, 0.75)
		else:
			_sprite.modulate = Color(1.0 + 0.18 * pulse, 0.68 + 0.16 * pulse, 0.88 + 0.12 * pulse, 1.0)

	if dist_sq <= 480.0 * 480.0:
		_draw_t += delta
		if _draw_t >= 0.066:
			_draw_t = 0.0
			queue_redraw()


func _trigger() -> void:
	triggered = true
	active = false
	if main != null and main.fx_layer != null:
		Fx.shockwave(main.fx_layer, global_position, radius * 2.1, _color, 0.45)
		Fx.sparkle(main.fx_layer, global_position, 1.6)
	if kind == "portal":
		Sfx.play("levelup", -2.0)
		if main.has_method("on_portal_entered"):
			main.on_portal_entered(self)
	else:
		Sfx.play("boss_roar", -3.0)
		if main.has_method("on_monolith_activated"):
			main.on_monolith_activated(self)
	queue_free()


func _draw() -> void:
	if not active:
		return
	var locked := _is_locked()
	var col := Color(0.48, 0.44, 0.56) if locked else _color
	var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.8)
	var rot := _pulse_t * (1.35 if kind == "portal" else 0.75)

	if kind == "portal":
		# Swirling dimensional rift core + concentric rotating arcs
		draw_circle(Vector2.ZERO, radius * 1.05, Color(col.r, col.g, col.b, 0.10 + 0.06 * pulse))
		draw_circle(Vector2.ZERO, radius * 0.54, Color(0.06, 0.04, 0.14, 0.92))
		draw_circle(Vector2.ZERO, radius * (0.34 + 0.06 * pulse), Color(0.20, 0.58, 0.95, 0.55))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.78 + 0.20 * pulse), 2.4, false)
		var ripple := fmod(_pulse_t * 0.85, 1.0)
		draw_arc(Vector2.ZERO, radius * (0.65 + 0.55 * ripple), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.45 * (1.0 - ripple)), 1.6, false)
		for i in 4:
			var a0 := rot + TAU * float(i) / 4.0
			draw_arc(Vector2.ZERO, radius * 0.74, a0, a0 + 0.85, 8, Color(1.0, 0.95, 0.70, 0.75), 2.0, false)
			var a1 := -rot * 1.4 + TAU * float(i) / 4.0
			draw_arc(Vector2.ZERO, radius * 0.46, a1, a1 + 0.75, 6, Color(col.r, col.g, col.b, 0.90), 1.8, false)
	else:
		# Monolith aura, pulsing trigger ring, and rune sigils
		draw_circle(Vector2.ZERO, radius, Color(col.r, col.g, col.b, 0.08 + 0.05 * pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.65 + 0.28 * pulse), 2.2, false)
		if not locked:
			var ripple := fmod(_pulse_t * 0.70, 1.0)
			draw_arc(Vector2.ZERO, radius * (0.85 + 0.38 * ripple), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.38 * (1.0 - ripple)), 1.5, false)
		var inner_r := radius * 0.68
		for i in 6:
			var a0 := rot + TAU * float(i) / 6.0
			draw_arc(Vector2.ZERO, inner_r, a0, a0 + 0.55, 5, Color(1.0, 0.88, 0.95, 0.35 + 0.22 * pulse), 1.4, false)
			var tick_dir := Vector2.from_angle(a0 + 0.275)
			draw_line(tick_dir * (inner_r - 3.5), tick_dir * (inner_r + 3.5), Color(col.r, col.g, col.b, 0.75), 1.6)
		draw_circle(Vector2(0, 4), 17.0, Color(0, 0, 0, 0.45))
		draw_circle(Vector2(0, -22.0), 15.0 + 4.0 * pulse, Color(col.r, col.g, col.b, 0.18 + 0.10 * pulse))

	# Rising ambient pixel motes
	for m in _motes:
		var t := fmod(float(m["phase"]) + _pulse_t * float(m["spd"]), 1.0)
		var ang := float(m["ang"]) + _pulse_t * (0.95 if kind == "portal" else 0.50)
		var rad := float(m["rad"]) * (1.0 - t * 0.40)
		var px := cos(ang) * rad
		var py := sin(ang) * rad * 0.50 - t * 42.0
		var alpha := sin(t * PI) * (0.40 if locked else 0.92)
		var sz := float(m["sz"]) * (1.0 - t * 0.30)
		var mcol := Color(1.0, 0.96, 0.86, alpha) if t < 0.38 else Color(col.r, col.g, col.b, alpha)
		draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), mcol)
