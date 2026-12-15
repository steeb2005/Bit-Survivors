class_name WorldShrine
extends Node2D
## Touch-to-activate World Shrine (Phase 2).
## Spawns far from the player; touching its radius activates it immediately.
## Untouched shrines despawn after 75s.

var main: Node = null
var shrine_id := "blood_altar"
var radius := DB.SHRINE_RADIUS
var despawn_time := DB.SHRINE_DESPAWN_TIME

var age := 0.0
var active := true
var captured := false

var _pulse_t := 0.0
var _draw_t := 0.0
var _color := Color(1.0, 0.85, 0.22)
var _sprite: Sprite2D = null
var _motes: Array = []


func setup(p_main: Node, p_shrine_id: String, pos: Vector2) -> void:
	main = p_main
	shrine_id = p_shrine_id if DB.SHRINES.has(p_shrine_id) else "blood_altar"
	var data: Dictionary = DB.SHRINES[shrine_id]
	radius = float(data.get("radius", DB.SHRINE_RADIUS))
	despawn_time = DB.SHRINE_DESPAWN_TIME
	_color = data.get("color", Color(1.0, 0.85, 0.22))
	global_position = pos
	age = 0.0
	active = true
	captured = false
	_pulse_t = 0.0
	_draw_t = 0.0
	z_index = 0
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.z_index = 1
		add_child(_sprite)
	_sprite.texture = SpriteLib.shrine_texture(shrine_id)
	_sprite.position = Vector2(0.0, -16.0)
	_sprite.scale = Vector2(1.0, 1.0)
	_motes.clear()
	for i in 6:
		_motes.append({
			"ang": TAU * float(i) / 6.0 + randf_range(-0.2, 0.2),
			"rad": randf_range(10.0, radius * 0.72),
			"phase": randf(),
			"spd": randf_range(0.32, 0.62),
			"sz": randf_range(1.6, 2.6),
		})
	queue_redraw()


func indicator_label() -> String:
	match shrine_id:
		"blood_altar":
			return L.t("hud.shrine_altar")
		"greed_obelisk":
			return L.t("hud.shrine_obelisk")
		"forge_anvil":
			return L.t("hud.shrine_forge")
		_:
			return str(DB.SHRINES.get(shrine_id, {}).get("indicator", "SHRINE"))


func _physics_process(delta: float) -> void:
	if not active or captured or main == null or main.game_over or main.won:
		return
	if main.player == null or not is_instance_valid(main.player) or not main.player.alive:
		return

	_pulse_t += delta
	var dist_sq := global_position.distance_squared_to(main.player.global_position)
	if dist_sq <= radius * radius:
		if shrine_id == "forge_anvil":
			_trigger_entry_pressure()
		_complete_capture()
		return

	age += delta
	if age >= despawn_time:
		active = false
		if main.hud != null:
			main.hud.toast(L.t("toast.shrine_despawn"))
		if main.has_method("clear_shrine"):
			main.clear_shrine(self)
		queue_free()
		return

	if _sprite != null:
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.4)
		_sprite.position.y = -16.0 + sin(_pulse_t * 2.2) * 1.2
		_sprite.modulate = Color(1.0 + 0.14 * pulse, 1.0 + 0.12 * pulse, 1.0 + 0.10 * pulse, 1.0)

	# Only redraw when near/inside viewport and throttle to ~15 Hz to avoid frame stutter.
	if dist_sq <= 440.0 * 440.0:
		_draw_t += delta
		if _draw_t >= 0.066:
			_draw_t = 0.0
			queue_redraw()


func _trigger_entry_pressure() -> void:
	if main == null:
		return
	Fx.shockwave(main.fx_layer, global_position, radius * 1.15, _color, 0.35)
	Sfx.play("click", -4.0)
	if not main.has_method("spawn_shrine_pressure_wave"):
		return
	match shrine_id:
		"blood_altar":
			main.spawn_shrine_pressure_wave(global_position, 8, false)
		"greed_obelisk":
			main.spawn_shrine_pressure_wave(global_position, 6, false)
		"forge_anvil":
			var cnt := int(DB.SHRINES["forge_anvil"].get("swarm_count", 10))
			main.spawn_shrine_pressure_wave(global_position, cnt, true)


func _complete_capture() -> void:
	captured = true
	active = false
	var data: Dictionary = DB.SHRINES.get(shrine_id, {})
	if main != null and main.fx_layer != null:
		Fx.shockwave(main.fx_layer, global_position, radius * 1.8, _color, 0.45)
		Fx.sparkle(main.fx_layer, global_position, 1.5)
	Sfx.play("levelup", -3.0)

	match shrine_id:
		"blood_altar":
			if main.has_method("open_shrine_menu"):
				main.open_shrine_menu("blood_altar")
		"greed_obelisk":
			if main.has_method("open_shrine_menu"):
				main.open_shrine_menu("greed_obelisk")
		"forge_anvil":
			if main.hud != null:
				main.hud.toast(L.t("toast.shrine_forge"))
			if main.has_method("open_forge_menu"):
				main.open_forge_menu()

	if main != null and main.has_method("clear_shrine"):
		main.clear_shrine(self)
	queue_free()


func _draw() -> void:
	if not active:
		return
	var pulse := 0.5 + 0.5 * sin(_pulse_t * 3.4)
	var rot := _pulse_t * 0.7

	# Soft radial aura beneath shrine
	draw_circle(Vector2.ZERO, radius, Color(_color.r, _color.g, _color.b, 0.08 + 0.04 * pulse))

	# Outer pulsing touch-activation ring & expanding ripple (non-AA for crisp pixel look & zero perf cost)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(_color.r, _color.g, _color.b, 0.62 + 0.28 * pulse), 2.0, false)
	var ripple := fmod(_pulse_t * 0.65, 1.0)
	draw_arc(Vector2.ZERO, radius * (0.85 + 0.35 * ripple), 0.0, TAU, 24, Color(_color.r, _color.g, _color.b, 0.35 * (1.0 - ripple)), 1.4, false)

	# Inner rotating arcane rune circle (dashed arc segments + 6 orbiting sigil ticks)
	var inner_r := radius * 0.68
	for i in 6:
		var a0 := rot + TAU * float(i) / 6.0
		var a1 := a0 + 0.55
		draw_arc(Vector2.ZERO, inner_r, a0, a1, 5, Color(1.0, 0.95, 0.75, 0.38 + 0.22 * pulse), 1.4, false)
		var tick_dir := Vector2.from_angle(a0 + 0.275)
		draw_line(tick_dir * (inner_r - 3.0), tick_dir * (inner_r + 3.0), Color(_color.r, _color.g, _color.b, 0.72), 1.5)

	# Ground shadow directly beneath the monument
	draw_circle(Vector2(0, 4), 16.0, Color(0, 0, 0, 0.42))

	# Luminous focal glow behind the shrine's crystal / rune / flame
	var glow_y := -24.0 if shrine_id == "blood_altar" else (-22.0 if shrine_id == "greed_obelisk" else -20.0)
	draw_circle(Vector2(0, glow_y), 14.0 + 3.5 * pulse, Color(_color.r, _color.g, _color.b, 0.16 + 0.10 * pulse))

	# Rising ambient pixel motes / embers / sparkles
	for m in _motes:
		var t := fmod(float(m["phase"]) + _pulse_t * float(m["spd"]), 1.0)
		var ang := float(m["ang"]) + _pulse_t * 0.45
		var rad := float(m["rad"]) * (1.0 - t * 0.35)
		var px := cos(ang) * rad
		var py := sin(ang) * rad * 0.45 - t * 38.0
		var alpha := sin(t * PI) * 0.88
		var sz := float(m["sz"]) * (1.0 - t * 0.35)
		var mcol := Color(1.0, 0.96, 0.82, alpha) if t < 0.4 else Color(_color.r, _color.g, _color.b, alpha)
		draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), mcol)
