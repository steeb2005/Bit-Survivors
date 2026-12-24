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
var _poison_until := 0.0
var _poison_tick_dmg := 2.5
var _burn_until := 0.0
var _burn_tick_dmg := 3.5
var _bleed_until := 0.0
var _fragile_until := 0.0
var _root_until := 0.0
var _weak_until := 0.0
var _dot_t := 0.0
var _status_icon: AnimatedSprite2D = null
var _shown_status := ""
static var _status_frames_cache: Dictionary = {}
const STATUS_ORDER: Array[String] = ["root", "invert", "fragile", "bleed", "burn", "poison", "weak", "slow"]
const STATUS_PATHS := {
	"slow": "res://assets/sprites/Effects/Status/status_slow_snowflake.png",
	"invert": "res://assets/sprites/Effects/Status/status_invert_arrows.png",
	"poison": "res://assets/sprites/Effects/Status/status_poison_drop.png",
	"burn": "res://assets/sprites/Effects/Status/status_burn_flame.png",
	"bleed": "res://assets/sprites/Effects/Status/status_bleed_cursed.png",
	"fragile": "res://assets/sprites/Effects/Status/status_fragile_crystal.png",
	"root": "res://assets/sprites/Effects/Status/status_root_vines.png",
	"weak": "res://assets/sprites/Effects/Status/status_weakened_sword.png",
}
const STATUS_TINTS := {
	"slow": Color(0.78, 0.93, 1.15),
	"invert": Color(0.88, 0.72, 1.18),
	"poison": Color(0.78, 1.12, 0.76),
	"burn": Color(1.18, 0.80, 0.68),
	"bleed": Color(1.15, 0.72, 0.78),
	"fragile": Color(0.95, 0.78, 1.18),
	"root": Color(0.86, 0.96, 0.74),
	"weak": Color(0.84, 0.86, 0.98),
}
var _weapons_node: Node2D


func _ready() -> void:
	z_index = 2
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteLib.hero_frames(G.hero_id)
	sprite.play("Idle")
	sprite.frame = randi() % 4
	add_child(sprite)
	_status_icon = AnimatedSprite2D.new()
	_status_icon.name = "StatusIcon"
	_status_icon.position = Vector2(0, -18)
	_status_icon.z_index = 4
	_status_icon.visible = false
	_status_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_status_icon)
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
		if sprite != null:
			sprite.visible = fmod(invuln, 0.10) > 0.04
		if invuln <= 0.0 and sprite != null:
			sprite.visible = true
	# Status effect decay (flat scalar timers vs G.run_time).
	var now := G.run_time
	if _slow_mult < 1.0 and now > _slow_until:
		_slow_mult = 1.0
	if _invert_until > 0.0 and now > _invert_until:
		_invert_until = 0.0
	if _poison_until > 0.0 and now > _poison_until:
		_poison_until = 0.0
	if _burn_until > 0.0 and now > _burn_until:
		_burn_until = 0.0
	if _bleed_until > 0.0 and now > _bleed_until:
		_bleed_until = 0.0
	if _fragile_until > 0.0 and now > _fragile_until:
		_fragile_until = 0.0
	if _root_until > 0.0 and now > _root_until:
		_root_until = 0.0
	if _weak_until > 0.0 and now > _weak_until:
		_weak_until = 0.0
	# Non-lethal staggered DoT ticks (poison / burn floor at 1 HP).
	if _poison_until > 0.0 or _burn_until > 0.0:
		_dot_t += delta
		if _dot_t >= 0.5:
			_dot_t = 0.0
			if _poison_until > 0.0 and hp > 1.0:
				var pt := minf(_poison_tick_dmg, hp - 1.0)
				hp -= pt
				DamageNumber.spawn(main.dmg_layer if main != null else null, global_position + Vector2(-4, -14), "-" + str(int(round(pt))), Color(0.55, 0.96, 0.35), 8)
				queue_redraw()
			if _burn_until > 0.0 and hp > 1.0:
				var bt := minf(_burn_tick_dmg, hp - 1.0)
				hp -= bt
				DamageNumber.spawn(main.dmg_layer if main != null else null, global_position + Vector2(4, -14), "-" + str(int(round(bt))), Color(1.0, 0.55, 0.22), 8)
				queue_redraw()
	else:
		_dot_t = 0.0
	# Overhead status indicator (single reused AnimatedSprite2D).
	var top := active_status()
	if top != _shown_status:
		_shown_status = top
		if top == "":
			if _status_icon != null:
				_status_icon.visible = false
			if sprite != null:
				sprite.modulate = Color(1, 1, 1)
		else:
			if _status_icon != null:
				_status_icon.sprite_frames = _get_status_frames(top)
				_status_icon.play("default")
				_status_icon.visible = true
			if sprite != null:
				sprite.modulate = STATUS_TINTS.get(top, Color(1, 1, 1))
	# Movement (keyboard/gamepad + mobile floating touch joystick).
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input.length_squared() < 0.001 and touch_move.length_squared() > 0.001:
		input = touch_move
	if input.length_squared() > 1.0:
		input = input.normalized()
	if _invert_until > 0.0 and now < _invert_until:
		input = -input
	var eff_slow := _slow_mult
	if _root_until > 0.0 and now < _root_until:
		eff_slow = minf(eff_slow, 0.35)
	global_position += input * float(G.stats.get("speed", 108.0)) * eff_slow * delta
	if main != null and main.ground != null:
		global_position = main.ground.resolve_circle_collision(global_position, 6.0)
	if input.length_squared() > 0.001:
		aim_dir = input.normalized()
		if absf(input.x) > 0.01:
			sprite.flip_h = input.x < 0.0
		if sprite.animation != "Walk":
			sprite.play("Walk")
		sprite.speed_scale = 0.7 if eff_slow < 0.99 else 1.0
	else:
		if sprite.animation != "Idle":
			sprite.play("Idle")
		sprite.speed_scale = 1.0
	# Regen (throttled UI redraw; halved while Bleeding).
	_regen_t += delta
	if _regen_t >= 0.25:
		var regen := float(G.stats.get("regen", 0.0))
		if _bleed_until > 0.0 and now < _bleed_until:
			regen *= 0.5
		if regen > 0.0 and hp < max_hp:
			hp = minf(hp + regen * _regen_t, max_hp)
			queue_redraw()
		_regen_t = 0.0


static func _get_status_frames(key: String) -> SpriteFrames:
	if _status_frames_cache.has(key):
		return _status_frames_cache[key]
	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", true)
	sf.set_animation_speed("default", 7.0)
	var path: String = STATUS_PATHS.get(key, "")
	if path != "" and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			var count := maxi(1, int(tex.get_width() / 12))
			for i in range(count):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * 12, 0, 12, 12)
				sf.add_frame("default", at)
	_status_frames_cache[key] = sf
	return sf


func active_status() -> String:
	var now := G.run_time
	if _root_until > now: return "root"
	if _invert_until > now: return "invert"
	if _fragile_until > now: return "fragile"
	if _bleed_until > now: return "bleed"
	if _burn_until > now: return "burn"
	if _poison_until > now: return "poison"
	if _weak_until > now: return "weak"
	if _slow_mult < 1.0 and _slow_until > now: return "slow"
	return ""


func cooldown_mult() -> float:
	return 1.25 if _weak_until > G.run_time else 1.0


func _pop_status(text: String, col: Color) -> void:
	if main != null and main.dmg_layer != null:
		DamageNumber.spawn(main.dmg_layer, global_position + Vector2(0, -26), text, col, 7)


func apply_slow(mult: float, dur: float) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _slow_mult >= 1.0 or G.run_time > _slow_until
	_slow_mult = minf(_slow_mult, mult)
	_slow_until = maxf(_slow_until, G.run_time + dur)
	if fresh:
		_pop_status("SLOWED", Color(0.72, 0.92, 1.0))


func apply_invert(dur: float) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _invert_until <= G.run_time
	_invert_until = maxf(_invert_until, G.run_time + dur)
	if fresh:
		_pop_status("INVERTED", Color(0.88, 0.62, 1.0))


func apply_poison(dur := 2.5, tick_dmg := 2.5) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _poison_until <= G.run_time
	_poison_until = maxf(_poison_until, G.run_time + dur)
	_poison_tick_dmg = maxf(_poison_tick_dmg if not fresh else 0.0, tick_dmg)
	if fresh:
		_pop_status("POISONED", Color(0.55, 0.96, 0.35))


func apply_burn(dur := 1.8, tick_dmg := 3.5) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _burn_until <= G.run_time
	_burn_until = maxf(_burn_until, G.run_time + dur)
	_burn_tick_dmg = maxf(_burn_tick_dmg if not fresh else 0.0, tick_dmg)
	if fresh:
		_pop_status("BURNED", Color(1.0, 0.56, 0.22))


func apply_bleed(dur := 3.0) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _bleed_until <= G.run_time
	_bleed_until = maxf(_bleed_until, G.run_time + dur)
	if fresh:
		_pop_status("BLEEDING", Color(1.0, 0.38, 0.48))


func apply_fragile(dur := 4.0) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _fragile_until <= G.run_time
	_fragile_until = maxf(_fragile_until, G.run_time + dur)
	if fresh:
		_pop_status("FRAGILE", Color(0.92, 0.62, 1.0))


func apply_root(dur := 0.7) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _root_until <= G.run_time
	_root_until = maxf(_root_until, G.run_time + dur)
	if fresh:
		_pop_status("ROOTED", Color(0.76, 0.94, 0.48))


func apply_weakened(dur := 2.5) -> void:
	if invulnerable_god or not alive:
		return
	var fresh := _weak_until <= G.run_time
	_weak_until = maxf(_weak_until, G.run_time + dur)
	if fresh:
		_pop_status("WEAKENED", Color(0.78, 0.84, 0.98))


func clear_statuses() -> void:
	_slow_mult = 1.0
	_slow_until = 0.0
	_invert_until = 0.0
	_poison_until = 0.0
	_burn_until = 0.0
	_bleed_until = 0.0
	_fragile_until = 0.0
	_root_until = 0.0
	_weak_until = 0.0
	_dot_t = 0.0
	_shown_status = ""
	if _status_icon != null:
		_status_icon.visible = false
	if sprite != null:
		sprite.speed_scale = 1.0
		sprite.modulate = Color(1, 1, 1)


func take_damage(amount: float, _from_pos: Vector2) -> void:
	if not alive or invuln > 0.0 or invulnerable_god:
		return
	var mult := G.blood_dmg_taken_mult
	if _bleed_until > G.run_time:
		mult *= 1.22
	if _fragile_until > G.run_time:
		mult *= 1.35
		_fragile_until = 0.0
	var dmg := maxf(1.0, (amount - float(G.stats.get("armor", 0))) * mult)
	hp -= dmg
	invuln = 0.18
	DamageNumber.spawn(main.dmg_layer if main != null else null, global_position + Vector2(0, -16), "-" + str(int(dmg)), DamageNumber.COLOR_PLAYER, 10)
	Sfx.play("hurt", -4.0)
	queue_redraw()
	var target_tint: Color = STATUS_TINTS.get(_shown_status, Color(1, 1, 1)) if _shown_status != "" else Color(1, 1, 1)
	if sprite != null:
		var tw := create_tween()
		sprite.modulate = Color(1.6, 0.5, 0.5)
		tw.tween_property(sprite, "modulate", target_tint, 0.25)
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
		if sprite != null:
			var tw := create_tween()
			sprite.modulate = Color(1.6, 0.45, 0.45)
			tw.tween_property(sprite, "modulate", Color(1, 1, 1), 0.28)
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
	if sprite != null:
		sprite.visible = true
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
