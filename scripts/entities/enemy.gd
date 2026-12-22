class_name Enemy
extends Node2D
## Pooled enemy: chases the player, separates from neighbors via the spatial grid,
## deals contact damage, plays Hit/Death animations, reports drops to Main.

var id := ""
var hp := 10.0
var max_hp := 10.0
var speed := 60.0
var dmg := 5.0
var xp_value := 1
var radius := 6.0
var alive := false
var dying := false
var elite := false
var goblin := false             # treasure goblin: flees, harmless, gold on kill
var flyby := false              # bunched-up stampede: flies straight across and despawns
var greed_pack_id := 0          # >0 for Greed Obelisk elite pack (chest on last kill)
var gold_drop_mult := 1         # >1 for boosted gold drops (Greed Obelisk 3x gold)
var _pooled := false
var sprite: AnimatedSprite2D
var main: Node = null

var _kb := Vector2.ZERO
var _hit_t := 0.0
var _contact_cd := 0.0
var _warmup := 0.0
var _warmup_max := 0.0
var _slow_mult := 1.0
var _slow_until := 0.0
var _sep_buf: Array = []
var _sep_vec := Vector2.ZERO
var _sep_t := 0.0
var _base_alpha := 1.0
var _base_scale := 1.0
var _kb_resist := 1.0
var _goblin_escape := 0.0
const StatusSystemScript = preload("res://scripts/systems/status_system.gd")

var _flyby_dir := Vector2.RIGHT
var _flyby_life := 0.0

# Lightweight elite signature attack state (used by elites with an "Attack" row).
var _el_state := 0          # 0=idle, 1=telegraph, 2=dash, 3=recover
var _el_t := 0.0
var _el_cd := 0.0
var _el_dir := Vector2.RIGHT
var _el_hit_done := false
static var _blood_orb_frames: SpriteFrames = null
static var _dread_slash_frames: SpriteFrames = null

# Elemental statuses (flat scalars, ticked at 4 Hz to stay within 300-enemy budget).
var _burn_t := 0.0
var _burn_dps := 0.0
var _burn_wid := ""
var _poison_t := 0.0
var _poison_dps := 0.0
var _poison_stacks := 0
var _poison_wid := ""
var _frost_t := 0.0
var _freeze_t := 0.0
var _freeze_cd_until := 0.0
var _shock_t := 0.0
var _void_t := 0.0
var _react_cd_until := 0.0
var _status_tick_t := 0.0
var _dot_num_toggle := false
var _status_fx: AnimatedSprite2D = null
var _status_fx_kind := ""

## Separation steering refresh interval. The steering itself is cheap, but
## the spatial-grid query behind it is the single most expensive thing an
## enemy does -- it was the hot path with a few hundred mobs on screen.
## Refreshing at ~8 Hz (staggered per enemy) keeps the crowd from stacking
## while cutting the query count by ~85 %.
const SEP_INTERVAL := 0.12
const SEP_INTERVAL_FAR := 0.3
const SEP_FAR_DIST := 460.0


func setup(p_main: Node, data: Dictionary, pos: Vector2, hp_mult: float, dmg_mult: float, spd_mult: float, is_elite: bool, warmup := 0.0, elite_scale := {}) -> void:
	main = p_main
	id = str(data.get("_id", id))
	hp = float(data["hp"]) * hp_mult
	max_hp = hp
	speed = float(data["spd"]) * spd_mult
	dmg = float(data["dmg"]) * dmg_mult
	xp_value = int(data["xp"])
	var dedicated_elite := bool(data.get("dedicated_elite", false))
	elite = is_elite or dedicated_elite
	if is_elite and not dedicated_elite:
		hp *= float(elite_scale.get("hp", 12.0))
		max_hp = hp
		dmg *= float(elite_scale.get("dmg", 1.5))
		speed *= 0.9
		xp_value += 50
	alive = true
	dying = false
	goblin = false
	flyby = false
	greed_pack_id = 0
	gold_drop_mult = 1
	_pooled = false
	set_physics_process(true)
	show()
	_kb_resist = 1.0
	_goblin_escape = 0.0
	_flyby_life = 0.0
	position = pos
	_kb = Vector2.ZERO
	_hit_t = 0.0
	_contact_cd = randf_range(0.0, 0.3)
	_slow_mult = 1.0
	_slow_until = 0.0
	_burn_t = 0.0
	_burn_dps = 0.0
	_burn_wid = ""
	_poison_t = 0.0
	_poison_dps = 0.0
	_poison_stacks = 0
	_poison_wid = ""
	_frost_t = 0.0
	_freeze_t = 0.0
	_freeze_cd_until = 0.0
	_shock_t = 0.0
	_void_t = 0.0
	_react_cd_until = 0.0
	_status_tick_t = randf() * 0.25
	_dot_num_toggle = false
	if _status_fx != null:
		_status_fx.visible = false
	_status_fx_kind = ""
	_sep_vec = Vector2.ZERO
	_sep_t = randf() * SEP_INTERVAL
	_el_state = 0
	_el_t = 0.0
	_el_cd = randf_range(1.5, 3.2)
	_el_hit_done = false
	_base_scale = float(data.get("scale", 1.0)) * (1.45 if (is_elite and not dedicated_elite) else 1.0)
	scale = Vector2.ONE * _base_scale
	_base_alpha = float(data.get("alpha", 1.0))
	_warmup = warmup
	_warmup_max = maxf(warmup, 0.001)
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	sprite.sprite_frames = SpriteLib.enemy_frames(id)
	var ft := sprite.sprite_frames.get_frame_texture("Move", 0)
	var cell_norm := (float(DB.ENEMY_CELL) / float(ft.get_height())) if (ft != null and ft.get_height() > DB.ENEMY_CELL) else 1.0
	sprite.scale = Vector2.ONE * cell_norm
	sprite.modulate = Color(1.0, 0.82, 0.82) if (is_elite and not dedicated_elite) else Color(1, 1, 1)
	modulate = Color(1, 1, 1, _base_alpha)
	sprite.play("Move")
	sprite.frame = randi() % sprite.sprite_frames.get_frame_count("Move")
	radius = 6.0 * _base_scale


## Turn this enemy into a treasure goblin (gold Mimic that flees the player).
## Called by Main right after spawn_enemy; dies fast but escapes after a while.
func make_goblin() -> void:
	goblin = true
	elite = false
	hp = maxf(30.0, max_hp * 0.35)
	max_hp = hp
	speed *= 1.9
	dmg = 0.0
	xp_value = 0
	_kb_resist = 0.25
	_base_scale *= 1.15
	scale = Vector2.ONE * _base_scale
	radius = 6.0 * _base_scale
	sprite.modulate = Color(1.0, 0.85, 0.3)
	_goblin_escape = 25.0


## Turn this enemy into a flyby flock member: charges straight across the arena
## in a tight bunch without separation or wrapping, then despawns off-screen.
func make_flyby(dir: Vector2, spd_mult := 2.25, life := 9.0) -> void:
	flyby = true
	_flyby_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	speed *= spd_mult
	_kb_resist = 0.35
	_flyby_life = life
	if sprite != null:
		sprite.flip_h = _flyby_dir.x < 0.0


func apply_slow(mult: float, dur: float) -> void:
	_slow_mult = minf(_slow_mult, mult)
	_slow_until = maxf(_slow_until, _now() + dur)


func _now() -> float:
	return G.run_time


## Push the enemy away without dealing damage or playing the hit flash
## (used by the aura's Holy Pulse).
func apply_knockback(from_pos: Vector2, kb: float) -> void:
	if dying or not alive:
		return
	if kb > 0.0 and from_pos != global_position:
		var resist := 0.15 if elite else _kb_resist
		_kb += (global_position - from_pos).normalized() * kb * resist


func apply_pull(to_pos: Vector2, strength: float) -> void:
	if dying or not alive or strength <= 0.0 or to_pos == global_position:
		return
	var resist := 0.25 if elite else _kb_resist
	_kb += (to_pos - global_position).normalized() * strength * resist


func apply_status(elem: String, hit_dmg: float, weapon_id := "") -> void:
	if dying or not alive:
		return
	match elem:
		"fire":
			_burn_t = 3.0
			_burn_dps = maxf(_burn_dps, maxf(1.0, hit_dmg * 0.20))
			if weapon_id != "":
				_burn_wid = weapon_id
		"frost":
			_frost_t = 3.0
			if not elite and _now() >= _freeze_cd_until:
				_freeze_t = 0.55
				_freeze_cd_until = _now() + 4.5
		"lightning":
			_shock_t = 2.5
		"poison":
			_poison_t = 4.5
			_poison_stacks = mini(_poison_stacks + 1, 3)
			_poison_dps = maxf(_poison_dps, maxf(3.0, hit_dmg * 0.18))
			if weapon_id != "":
				_poison_wid = weapon_id
		"void":
			_void_t = 3.0


func has_status(elem: String) -> bool:
	match elem:
		"fire": return _burn_t > 0.0
		"frost": return _frost_t > 0.0
		"lightning": return _shock_t > 0.0
		"poison": return _poison_t > 0.0
		"void": return _void_t > 0.0
	return false


func clear_status(elem: String) -> void:
	match elem:
		"fire":
			_burn_t = 0.0
			_burn_dps = 0.0
		"frost":
			_frost_t = 0.0
			_freeze_t = 0.0
		"lightning":
			_shock_t = 0.0
		"poison":
			_poison_t = 0.0
			_poison_dps = 0.0
			_poison_stacks = 0
		"void":
			_void_t = 0.0


func can_react() -> bool:
	return _now() >= _react_cd_until


func mark_reacted() -> void:
	_react_cd_until = _now() + 0.60


func get_void_mult() -> float:
	return 1.15 if _void_t > 0.0 else 1.0


func _tick_statuses(delta: float) -> void:
	if _burn_t > 0.0:
		_burn_t = maxf(0.0, _burn_t - delta)
	if _poison_t > 0.0:
		_poison_t = maxf(0.0, _poison_t - delta)
		if _poison_t <= 0.0:
			_poison_stacks = 0
	if _frost_t > 0.0:
		_frost_t = maxf(0.0, _frost_t - delta)
	if _freeze_t > 0.0:
		_freeze_t = maxf(0.0, _freeze_t - delta)
	if _shock_t > 0.0:
		_shock_t = maxf(0.0, _shock_t - delta)
	if _void_t > 0.0:
		_void_t = maxf(0.0, _void_t - delta)
	if _burn_t <= 0.0 and _poison_t <= 0.0:
		return
	_status_tick_t -= delta
	if _status_tick_t > 0.0:
		return
	_status_tick_t = 0.25
	var dot := 0.0
	var wid := ""
	if _burn_t > 0.0:
		dot += _burn_dps * 0.25
		wid = _burn_wid
	if _poison_t > 0.0 and _poison_stacks > 0:
		dot += _poison_dps * float(_poison_stacks) * 0.25
		if wid.is_empty():
			wid = _poison_wid
	if dot > 0.0:
		take_damage(dot, false, global_position, 0.0)
		if wid != "":
			G.record_damage(wid, dot)
		# Show steady poison/burn tick numbers every 0.5s so DoT damage reads clearly.
		_dot_num_toggle = not _dot_num_toggle
		if _dot_num_toggle and main != null and main.get("dmg_layer") != null and alive:
			var dcol := Color(0.42, 0.98, 0.36) if _poison_t > 0.0 else Color(1.0, 0.52, 0.18)
			DamageNumber.spawn(main.dmg_layer, global_position + Vector2(randf_range(-4.0, 4.0), -14.0), str(int(maxf(dot, 1.0))), dcol, 8)


func _update_status_fx() -> void:
	var want := ""
	if _burn_t > 0.0:
		want = "elem_fire_burn"
	elif _frost_t > 0.0 or _freeze_t > 0.0:
		want = "elem_frost_ice"
	if want.is_empty():
		if _status_fx != null and _status_fx.visible:
			_status_fx.visible = false
		_status_fx_kind = ""
		return
	if _status_fx == null:
		_status_fx = AnimatedSprite2D.new()
		_status_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_status_fx.z_index = 2
		add_child(_status_fx)
	if _status_fx_kind != want:
		_status_fx_kind = want
		var meta: Array = DB.FX_SHEETS[want]
		_status_fx.sprite_frames = SpriteLib.strip_frames(want, meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_status_fx.play("fx")
	_status_fx.visible = true


func take_damage(amount: float, crit: bool, from_pos: Vector2, kb := 60.0) -> void:
	if dying or not alive:
		return
	hp -= amount
	if kb > 0.0 and from_pos != global_position:
		var resist := 0.15 if elite else _kb_resist
		_kb += (global_position - from_pos).normalized() * kb * resist
	if hp <= 0.0:
		_die()
		return
	if _el_state == 0:
		_hit_t = 0.14
		sprite.play("Hit")


func _die() -> void:
	dying = true
	_die_clear_elite_fx()
	alive = false
	if _status_fx != null:
		_status_fx.visible = false
	scale = Vector2.ONE * _base_scale
	G.add_kill(id)
	if main != null:
		StatusSystemScript.on_enemy_died(main, self)
		main.spawn_drops(self)
	Sfx.play("die", -6.0)
	sprite.play("Death")
	if not sprite.animation_finished.is_connected(_on_death_done):
		sprite.animation_finished.connect(_on_death_done, CONNECT_ONE_SHOT)


func _on_death_done() -> void:
	if main != null:
		main.release_enemy(self)


## Refresh the separation steering vector: push away from the neighbours
## that overlap this enemy, so the crowd spreads out instead of stacking.
func _update_separation() -> void:
	if main == null:
		return
	_sep_buf.clear()
	# Cap neighbor results at 6 so tightly bunched clumps never turn separation
	# into an O(N^2) copy.
	main.grid.query_circle(global_position, radius + 12.0, _sep_buf, 6)
	var sep := Vector2.ZERO
	var pushes := 0
	for e in _sep_buf:
		if e == self or not is_instance_valid(e) or not e.alive:
			continue
		var away: Vector2 = global_position - e.global_position
		var d := away.length()
		var min_d: float = radius + e.radius
		if d < min_d and d > 0.001:
			sep += away / d * (min_d - d)
			pushes += 1
			if pushes >= 5:
				break
	_sep_vec = (sep / float(pushes) * 2.6) if pushes > 0 else Vector2.ZERO


func _physics_process(delta: float) -> void:
	if dying or main == null:
		return
	# Spawn warm-up (event spawns appear on screen): fade in, no logic.
	if _warmup > 0.0:
		_warmup -= delta
		modulate.a = _base_alpha * clampf(1.0 - _warmup / _warmup_max, 0.15, 1.0)
		return
	# Frozen by Clock pickup.
	if main.is_frozen():
		modulate = Color(0.72, 0.85, 1.25, _base_alpha)
		return
	if _now() > _slow_until:
		_slow_mult = 1.0
	_tick_statuses(delta)
	if dying or not alive:
		return
	var eff_slow := 0.0 if _freeze_t > 0.0 else (minf(_slow_mult, 0.70) if _frost_t > 0.0 else _slow_mult)
	_update_status_fx()
	var target_mod := Color(1, 1, 1, _base_alpha)
	if _freeze_t > 0.0:
		target_mod = Color(0.62, 1.15, 1.75, _base_alpha)
	elif _frost_t > 0.0:
		target_mod = Color(0.55, 0.96, 1.50, _base_alpha)
	elif _poison_t > 0.0:
		target_mod = Color(0.45, 1.38, 0.42, _base_alpha)
	elif _burn_t > 0.0:
		target_mod = Color(1.25, 0.72, 0.45, _base_alpha)
	elif _void_t > 0.0:
		target_mod = Color(0.72, 0.42, 1.12, _base_alpha)
	if modulate != target_mod and eff_slow >= 1.0:
		modulate = target_mod
	elif eff_slow < 1.0 and modulate != target_mod:
		modulate = target_mod

	var pl := G.player
	if pl == null or not pl.alive:
		return
	var to_player := pl.global_position - global_position
	var dist := to_player.length()
	var dir := Vector2.RIGHT
	if dist > 0.001:
		dir = to_player / dist
	# Treasure goblin: runs away, ignores separation/contact, escapes in time.
	if goblin:
		_goblin_escape -= delta
		if _goblin_escape <= 0.0:
			if main != null:
				main.on_goblin_escaped(self)
			return
		global_position += (-dir * speed * _slow_mult + _kb) * delta
		_kb = _kb.move_toward(Vector2.ZERO, 580.0 * delta)
		sprite.flip_h = dir.x < 0.0
		if _hit_t > 0.0:
			_hit_t -= delta
			if _hit_t <= 0.0 and sprite.animation == "Hit":
				sprite.play("Move")
		return
	# Flyby flock: charges straight across in a tight bunch, then despawns
	# once it clears the far edge of the arena (never clogs MAX_ENEMIES).
	var frenzy_mult := 1.18 if main.is_blood_moon() else 1.0
	if flyby:
		_flyby_life -= delta
		# Never pop out of existence while still visible inside the camera view.
		var off_screen: bool = not main.is_in_camera_view(global_position, 28.0)
		if off_screen and (_flyby_life <= 0.0 or (to_player.dot(_flyby_dir) < 0.0 and dist > 520.0)):
			dying = true
			_die_clear_elite_fx()
			alive = false
			main.release_enemy(self)
			return
		global_position += (_flyby_dir * speed * _slow_mult * frenzy_mult + _kb) * delta
		_kb = _kb.move_toward(Vector2.ZERO, 580.0 * delta)
		_contact_cd -= delta
		if dist < radius + 7.0 and _contact_cd <= 0.0 and pl.invuln <= 0.0:
			_contact_cd = 0.60
			pl.take_damage(dmg, global_position)
		if _hit_t > 0.0:
			_hit_t -= delta
			if _hit_t <= 0.0 and sprite.animation == "Hit":
				sprite.play("Move")
		sprite.flip_h = _flyby_dir.x < 0.0
		return
	# Elite signature attacks.
	if elite:
		if id == "Alpha_Goblin" and _tick_alpha_goblin_lunge(delta, pl, dir, dist, eff_slow, frenzy_mult):
			return
		elif id == "Elder_Stag" and _tick_elder_stag_stomp(delta, pl, dir, dist):
			return
		elif id == "Blood_Acolyte" and _tick_blood_acolyte_orbs(delta, pl, dir, dist):
			return
		elif id == "Dread_Knight" and _tick_dread_knight_slash(delta, pl, dir, dist):
			return
	# Separation from nearby enemies. The grid query is throttled (the
	# steering vector is reused between refreshes) because it was the hot
	# path of the whole game.
	_sep_t -= delta
	if _sep_t <= 0.0:
		# Wrap far off-screen stragglers back to the edge ahead of the player
		# so slow mobs left behind never clog MAX_ENEMIES and stall spawns.
		if dist > 560.0:
			global_position = main.wrap_enemy_pos()
			_sep_vec = Vector2.ZERO
			_sep_t = SEP_INTERVAL_FAR
			return
		_sep_t = SEP_INTERVAL if dist < SEP_FAR_DIST else SEP_INTERVAL_FAR
		_update_separation()
	global_position += (dir * speed * eff_slow * frenzy_mult * G.curse_enemy_spd_mult * G.blood_enemy_spd_mult + _kb + _sep_vec) * delta
	_kb = _kb.move_toward(Vector2.ZERO, 580.0 * delta)
	# Contact damage.
	_contact_cd -= delta
	if dist < radius + 7.0 and _contact_cd <= 0.0 and pl.invuln <= 0.0:
		_contact_cd = 0.60
		pl.take_damage(dmg, global_position)
	# Hit flash timing.
	if _hit_t > 0.0:
		_hit_t -= delta
		if _hit_t <= 0.0 and sprite.animation == "Hit":
			sprite.play("Move")
	sprite.flip_h = dir.x < 0.0


func _die_clear_elite_fx() -> void:
	_el_state = 0


func _spawn_blood_orb_spiral() -> void:
	if _blood_orb_frames == null:
		_blood_orb_frames = SpriteLib.strip_frames(
			"blood_acolyte_orb",
			"res://assets/sprites/Elites/dungeon/Elite_Blood_Acolyte_Orb.png",
			12, 12, 4, 10.0, true
		)
	if main == null or main.fx_layer == null:
		return
	var base_ang := randf() * TAU
	var ring := BloodOrbSpiral.new()
	ring.global_position = global_position
	ring.main_ref = main
	ring.frames = _blood_orb_frames
	ring.dmg = dmg * 0.90
	ring.base_ang = base_ang
	main.fx_layer.add_child(ring)


func _tick_alpha_goblin_lunge(delta: float, pl: Node2D, dir: Vector2, dist: float, eff_slow: float, frenzy_mult: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 190.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.60
			_el_dir = dir
			_el_hit_done = false
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Telegraph wind-up: hold frame 0->1 before lunging.
		_el_t -= delta
		if _el_t < 0.28:
			sprite.frame = 1
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.36
			sprite.frame = 2
		return true
	if _el_state == 2:
		# Active dash lunge: sweep frames 2->3->4.
		_el_t -= delta
		var p := 1.0 - clampf(_el_t / 0.36, 0.0, 1.0)
		sprite.frame = 2 if p < 0.28 else (3 if p < 0.72 else 4)
		var dash_spd := 230.0 * maxf(0.45, eff_slow) * frenzy_mult
		global_position += (_el_dir * dash_spd + _kb * 0.25) * delta
		_kb = _kb.move_toward(Vector2.ZERO, 680.0 * delta)
		if not _el_hit_done and dist < radius + 11.0 and pl.invuln <= 0.0:
			_el_hit_done = true
			_contact_cd = 0.55
			pl.take_damage(dmg * 1.25, global_position)
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.22
			sprite.frame = 5
		return true
	# State 3: brief recovery before resuming normal chase.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(4.5, 5.5)
		sprite.play("Move")
	return true


func _tick_elder_stag_stomp(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 150.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.70
			_el_hit_done = false
			sprite.flip_h = dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Wind-up: rear up (frame 0) -> antlers glow emerald (frame 1).
		_el_t -= delta
		if _el_t < 0.34:
			sprite.frame = 1
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.50
			sprite.frame = 2
			Fx.spawn(main.fx_layer, global_position + Vector2(0, 12.0), "stag_stomp_ring", 3.5)
		return true
	if _el_state == 2:
		# Stomp impact & expanding green shockwave (frames 2->3->4) matching FX_Stag_Stomp_Ring.
		_el_t -= delta
		var p := 1.0 - clampf(_el_t / 0.50, 0.0, 1.0)
		sprite.frame = 2 if p < 0.22 else (3 if p < 0.62 else 4)
		var ring_r := lerpf(20.0, 84.0, p)
		if not _el_hit_done and p >= 0.20 and dist <= ring_r and pl.invuln <= 0.0:
			_el_hit_done = true
			_contact_cd = 0.65
			pl.take_damage(dmg * 1.15, global_position)
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.20
			sprite.frame = 5
		return true
	# State 3: brief recovery before resuming chase.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(5.0, 6.0)
		sprite.play("Move")
	return true


func _tick_blood_acolyte_orbs(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 210.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.55
			sprite.flip_h = dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Wind-up: rune circle charges (frames 0->1->2).
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.36 else (1 if _el_t > 0.16 else 2)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.45
			sprite.frame = 3
			_spawn_blood_orb_spiral()
		return true
	if _el_state == 2:
		# Release follow-through (frames 3->4); orbs now spiral off-screen independently.
		_el_t -= delta
		sprite.frame = 3 if _el_t > 0.22 else 4
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.18
			sprite.frame = 5
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(4.8, 5.8)
		sprite.play("Move")
	return true


class BloodOrbSpiral extends Node2D:
	var main_ref: Node = null
	var frames: SpriteFrames = null
	var dmg := 10.0
	var base_ang := 0.0
	var _t := 0.0
	var _r := 8.0
	var _ang := 0.0
	var _orbs: Array[AnimatedSprite2D] = []

	func _ready() -> void:
		_ang = base_ang
		z_index = 4
		for i in 6:
			var s := AnimatedSprite2D.new()
			s.sprite_frames = frames
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.scale = Vector2.ONE * 0.62
			s.play("fx")
			s.frame = i % 4
			add_child(s)
			_orbs.append(s)

	func _physics_process(delta: float) -> void:
		_t += delta
		# Ease-out launch speed: starts gentle near the acolyte, accelerates smoothly outward while spinning.
		var radial_spd := lerpf(32.0, 148.0, clampf(_t / 0.85, 0.0, 1.0))
		var spin_spd := lerpf(4.4, 2.2, clampf(_t / 1.4, 0.0, 1.0))
		_r += radial_spd * delta
		_ang += spin_spd * delta
		var pl := G.player
		var any_on_screen := false
		for i in _orbs.size():
			var a := _ang + float(i) * (TAU / 6.0)
			var off := Vector2(cos(a), sin(a)) * _r
			var wp := global_position + off
			_orbs[i].position = off
			if pl != null and pl.alive and pl.invuln <= 0.0 and wp.distance_to(pl.global_position) < 9.0:
				pl.take_damage(dmg, wp)
			if main_ref != null and main_ref.is_in_camera_view(wp, 36.0):
				any_on_screen = true
		if (_t > 0.6 and not any_on_screen) or _t > 6.0:
			queue_free()


func _spawn_dread_slash(dir: Vector2) -> void:
	if _dread_slash_frames == null:
		_dread_slash_frames = SpriteLib.strip_frames(
			"dread_knight_slash",
			"res://assets/sprites/Elites/dungeon/Elite_Dread_Knight_Slash.png",
			32, 32, 8, 12.0, false
		)
	if main == null or main.fx_layer == null:
		return
	var sl := DreadSlashProjectile.new()
	sl.global_position = global_position + dir * 14.0
	sl.dir = dir.normalized()
	sl.frames = _dread_slash_frames
	sl.dmg = dmg * 1.15
	main.fx_layer.add_child(sl)


func _tick_dread_knight_slash(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 190.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.48
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Simplified wind-up: frames 0->1->2 before the swing release.
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.32 else (1 if _el_t > 0.14 else 2)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.24
			sprite.frame = 3
			_spawn_dread_slash(_el_dir)
		return true
	if _el_state == 2:
		# Swing follow-through (frame 3->4).
		_el_t -= delta
		sprite.frame = 3 if _el_t > 0.10 else 4
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.18
			sprite.frame = 5
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(4.5, 5.5)
		sprite.play("Move")
	return true


class DreadSlashProjectile extends Node2D:
	var dir := Vector2.RIGHT
	var frames: SpriteFrames = null
	var dmg := 12.0
	var _t := 0.0
	var _hit := false
	const DURATION := 0.66
	const SPEED := 175.0 # Constant travel distance (~115 px), never crosses the whole screen.

	func _ready() -> void:
		z_index = 4
		rotation = dir.angle()
		var s := AnimatedSprite2D.new()
		s.sprite_frames = frames
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * 1.15
		s.play("fx")
		add_child(s)

	func _physics_process(delta: float) -> void:
		_t += delta
		global_position += dir * SPEED * delta
		if not _hit and _t < DURATION * 0.85:
			var pl := G.player
			if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < 16.0:
				_hit = true
				pl.take_damage(dmg, global_position)
		if _t >= DURATION:
			queue_free()
