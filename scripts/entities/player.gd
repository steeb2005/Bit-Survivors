class_name Player
extends Node2D
## The hero: movement, auto-facing, HP, i-frames, regen, pickup magnet radius.

signal died

var main: Node = null
var hp := 100.0
var max_hp := 100.0
var alive := true
var invuln := 0.0
var invulnerable_god := false
var disable_pickups := false
var aim_dir := Vector2.RIGHT
var touch_move := Vector2.ZERO
var magnet_radius := 60.0
var sprite: AnimatedSprite2D
var _bar_t := 0.0
var _regen_t := 0.0
var _slow_mult := 1.0
var _slow_until := 0.0
var _invert_until := 0.0
var _weapons_node: Node2D


func _ready() -> void:
	z_index = 2
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteLib.hero_frames(G.hero_id)
	sprite.play("Idle")
	sprite.frame = randi() % 4
	add_child(sprite)
	_weapons_node = Node2D.new()
	_weapons_node.name = "Weapons"
	add_child(_weapons_node)
	refresh_stats()
	hp = max_hp
	queue_redraw()
	G.stats_changed.connect(refresh_stats)


func refresh_stats() -> void:
	max_hp = float(G.stats.get("max_hp", 100.0))
	hp = minf(hp, max_hp)
	magnet_radius = float(G.stats.get("magnet", 60.0))
	queue_redraw()


func add_weapon_node(w: Node) -> void:
	_weapons_node.add_child(w)


func weapon_nodes() -> Array:
	return _weapons_node.get_children()


func _physics_process(delta: float) -> void:
	if not alive:
		return
	# I-frames flicker.
	if invuln > 0.0:
		invuln -= delta
		visible = fmod(invuln, 0.10) > 0.04
		if invuln <= 0.0:
			visible = true
	# Slow & spore-invert decay (from boss frost/root/Buer hazards).
	var was_status := _slow_mult < 1.0 or _invert_until > 0.0
	if _slow_mult < 1.0 and G.run_time > _slow_until:
		_slow_mult = 1.0
	if _invert_until > 0.0 and G.run_time > _invert_until:
		_invert_until = 0.0
	if was_status and _slow_mult >= 1.0 and _invert_until <= 0.0:
		modulate = Color(1, 1, 1)
	# Movement (keyboard/gamepad + mobile floating touch joystick).
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length_squared() < 0.001 and touch_move.length_squared() > 0.001:
		input = touch_move
	if input.length_squared() > 1.0:
		input = input.normalized()
	if _invert_until > 0.0 and G.run_time < _invert_until:
		input = -input
	global_position += input * float(G.stats.get("speed", 108.0)) * _slow_mult * delta
	if main != null and main.ground != null:
		global_position = main.ground.resolve_circle_collision(global_position, 6.0)
	if input.length_squared() > 0.001:
		aim_dir = input.normalized()
		if absf(input.x) > 0.01:
			sprite.flip_h = input.x < 0.0
		if sprite.animation != "Walk":
			sprite.play("Walk")
	elif sprite.animation != "Idle":
		sprite.play("Idle")
	# Regen (throttled UI redraw).
	_regen_t += delta
	if _regen_t >= 0.25:
		var regen := float(G.stats.get("regen", 0.0))
		if regen > 0.0 and hp < max_hp:
			hp = minf(hp + regen * _regen_t, max_hp)
			queue_redraw()
		_regen_t = 0.0


func apply_slow(mult: float, dur: float) -> void:
	if invulnerable_god:
		return
	_slow_mult = minf(_slow_mult, mult)
	_slow_until = maxf(_slow_until, G.run_time + dur)
	modulate = Color(0.75, 0.92, 1.15)


func apply_invert(dur: float) -> void:
	if invulnerable_god:
		return
	_invert_until = maxf(_invert_until, G.run_time + dur)
	modulate = Color(0.86, 0.68, 1.18)


func take_damage(amount: float, _from_pos: Vector2) -> void:
	if not alive or invuln > 0.0 or invulnerable_god:
		return
	var dmg := maxf(1.0, (amount - float(G.stats.get("armor", 0))) * G.blood_dmg_taken_mult)
	hp -= dmg
	invuln = 0.18
	DamageNumber.spawn(main.dmg_layer if main != null else null, global_position + Vector2(0, -16), "-" + str(int(dmg)), DamageNumber.COLOR_PLAYER, 10)
	Sfx.play("hurt", -4.0)
	queue_redraw()
	var tw := create_tween()
	modulate = Color(1.6, 0.5, 0.5)
	tw.tween_property(self, "modulate", Color(1, 1, 1), 0.25)
	if hp <= 0.0:
		die()


## Non-lethal HP sacrifice (e.g., Blood Altar). Updates the HP bar, spawns a
## red damage number, plays hurt SFX, and flashes crimson.
func sacrifice_hp(ratio: float) -> int:
	if not alive:
		return 0
	var cost := floorf(hp * clampf(ratio, 0.0, 0.99))
	var new_hp := maxf(1.0, hp - cost)
	var paid := int(round(hp - new_hp))
	hp = new_hp
	queue_redraw()
	if paid > 0:
		DamageNumber.spawn(main.dmg_layer if main != null else null, global_position + Vector2(0, -16), "-" + str(paid), DamageNumber.COLOR_PLAYER, 11)
		Sfx.play("hurt", -4.0)
		var tw := create_tween()
		modulate = Color(1.6, 0.45, 0.45)
		tw.tween_property(self, "modulate", Color(1, 1, 1), 0.28)
	return paid


func heal(amount: float, show_fx := true) -> void:
	if not alive or hp >= max_hp:
		return
	hp = minf(hp + amount, max_hp)
	queue_redraw()
	if show_fx:
		Fx.spawn(main.fx_layer, global_position, "heal", 1.0)
		DamageNumber.spawn(main.dmg_layer, global_position + Vector2(0, -16), "+" + str(int(amount)), DamageNumber.COLOR_HEAL, 10)
		Sfx.play("heart", -6.0)


func die() -> void:
	if not alive:
		return
	alive = false
	hp = 0.0
	visible = true
	queue_redraw()
	sprite.play("Death")
	died.emit()


func _draw() -> void:
	if not alive or hp >= max_hp:
		return
	# Small HP bar under the hero, VS-style.
	draw_rect(Rect2(-11, 10, 22, 4), Color(0.05, 0.04, 0.08, 0.85))
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var col := Color(0.35, 0.9, 0.4) if ratio > 0.5 else (Color(0.95, 0.75, 0.2) if ratio > 0.25 else Color(0.95, 0.25, 0.25))
	draw_rect(Rect2(-10, 11, 20.0 * ratio, 2), col)
