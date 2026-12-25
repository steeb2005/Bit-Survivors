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
static var _frost_shard_frames: SpriteFrames = null
static var _anubis_bolt_frames: SpriteFrames = null
static var _scarab_glob_frames: SpriteFrames = null
static var _scarab_pool_frames: SpriteFrames = null
static var _geode_orb_frames: SpriteFrames = null
static var _prism_beam_frames: SpriteFrames = null
static var _brimstone_flail_tex: Texture2D = null
static var _brimstone_chain_tex: Texture2D = null
static var _hellfire_slash_frames: SpriteFrames = null
var _el_fx_node: Node2D = null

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
		elif id == "Frost_Warchief" and _tick_frost_warchief_volley(delta, pl, dir, dist):
			return
		elif id == "Glacier_Brute" and _tick_glacier_brute_quake(delta, pl, dir, dist):
			return
		elif id == "Anubis_Guard" and _tick_anubis_guard_bolts(delta, pl, dir, dist):
			return
		elif id == "Scarab_Champion" and _tick_scarab_champion_venom(delta, pl, dir, dist):
			return
		elif id == "Geode_Shell" and _tick_geode_shell_slam(delta, pl, dir, dist):
			return
		elif id == "Prism_Sentinel" and _tick_prism_sentinel_shot(delta, pl, dir, dist):
			return
		elif id == "Brimstone_Behemoth" and _tick_brimstone_behemoth_flail(delta, pl, dir, dist):
			return
		elif id == "Hellfire_Executioner" and _tick_hellfire_executioner_charge(delta, pl, dir, dist, eff_slow, frenzy_mult):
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
	if _el_fx_node != null and is_instance_valid(_el_fx_node):
		_el_fx_node.queue_free()
	_el_fx_node = null


func _spawn_blood_orb_spiral() -> void:
	if main == null or main.fx_layer == null:
		return
	var base_ang := randf() * TAU
	var ring := BloodOrbSpiral.new()
	ring.global_position = global_position
	ring.main_ref = main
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
			Sfx.play("elite_lunge", -6.0, 0.08)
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
			Sfx.play("elite_stomp", -4.0, 0.08)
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
			if pl.has_method("apply_root"):
				pl.apply_root(0.65)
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
			Sfx.play("elite_blood_pulse", -5.0, 0.08)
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
	static var _orb_tex: ImageTexture = null
	var main_ref: Node = null
	var dmg := 10.0
	var base_ang := 0.0
	var _t := 0.0
	var _r := 8.0
	var _ang := 0.0
	var _positions: Array[Vector2] = []

	static func _get_orb_tex() -> ImageTexture:
		if _orb_tex != null:
			return _orb_tex
		const SZ := 28
		var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
		var c := float(SZ) * 0.5 - 0.5
		for y in SZ:
			for x in SZ:
				var dx := float(x) - c
				var dy := float(y) - c
				var d := sqrt(dx * dx + dy * dy)
				if d <= 2.6:
					img.set_pixel(x, y, Color(1.0, 0.88, 0.88, 1.0))
				elif d <= 5.2:
					img.set_pixel(x, y, Color(1.0, 0.22, 0.24, 0.96))
				elif d <= 8.2:
					img.set_pixel(x, y, Color(1.0, 0.12, 0.16, 0.48))
				elif d <= 12.5:
					img.set_pixel(x, y, Color(1.0, 0.08, 0.12, 0.22))
		_orb_tex = ImageTexture.create_from_image(img)
		return _orb_tex

	func _ready() -> void:
		_ang = base_ang
		z_index = 8
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_get_orb_tex()
		_positions.resize(6)
		for i in 6:
			var a := _ang + float(i) * (TAU / 6.0)
			_positions[i] = Vector2(cos(a), sin(a)) * _r
		queue_redraw()

	func _physics_process(delta: float) -> void:
		_t += delta
		# Ease-out launch speed: starts gentle near the acolyte, accelerates smoothly outward while spinning.
		var radial_spd := lerpf(32.0, 148.0, clampf(_t / 0.85, 0.0, 1.0))
		var spin_spd := lerpf(4.4, 2.2, clampf(_t / 1.4, 0.0, 1.0))
		_r += radial_spd * delta
		_ang += spin_spd * delta
		var pl := G.player
		var can_hit: bool = pl != null and pl.alive and pl.invuln <= 0.0
		var pl_pos: Vector2 = pl.global_position if can_hit else Vector2.ZERO
		var any_on_screen := false
		for i in _positions.size():
			var a := _ang + float(i) * (TAU / 6.0)
			var off := Vector2(cos(a), sin(a)) * _r
			var wp := global_position + off
			_positions[i] = off
			if can_hit and wp.distance_squared_to(pl_pos) < 81.0:
				pl.take_damage(dmg, wp)
				if pl.has_method("apply_bleed"):
					pl.apply_bleed(3.0)
				can_hit = false
			if main_ref != null and main_ref.is_in_camera_view(wp, 36.0):
				any_on_screen = true
		queue_redraw()
		if (_t > 0.6 and not any_on_screen) or _t > 6.0:
			queue_free()

	func _draw() -> void:
		var tex := _get_orb_tex()
		var pulse := 1.0 + 0.14 * sin(_t * 14.0)
		var sz := 28.0 * pulse
		var half := sz * 0.5
		for off in _positions:
			draw_texture_rect(tex, Rect2(off.x - half, off.y - half, sz, sz), false)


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
			Sfx.play("elite_slash", -5.0, 0.08)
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
				if pl.has_method("apply_bleed"):
					pl.apply_bleed(3.0)
		if _t >= DURATION:
			queue_free()


func _spawn_frost_volley(dir: Vector2) -> void:
	if _frost_shard_frames == null:
		_frost_shard_frames = SpriteLib.strip_frames(
			"frost_warchief_shard",
			"res://assets/sprites/Elites/frozen_wastes/Elite_Frost_Warchief_Shard.png",
			20, 10, 4, 12.0, true
		)
	if main == null or main.fx_layer == null:
		return
	var base_ang := dir.angle()
	for offset_deg in [-18.0, 0.0, 18.0]:
		var s := FrostShardProjectile.new()
		var d := Vector2.from_angle(base_ang + deg_to_rad(offset_deg))
		s.global_position = global_position + d * 12.0
		s.dir = d
		s.frames = _frost_shard_frames
		s.dmg = dmg * 0.85
		main.fx_layer.add_child(s)


func _tick_frost_warchief_volley(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 210.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.56
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Axe raise wind-up (frames 0->1->2).
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.36 else (1 if _el_t > 0.16 else 2)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.24
			sprite.frame = 3
			_spawn_frost_volley(_el_dir)
			Sfx.play("elite_ice_volley", -5.0, 0.08)
		return true
	if _el_state == 2:
		# Cleave follow-through (frame 3->4).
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
		_el_cd = randf_range(4.8, 5.8)
		sprite.play("Move")
	return true


class FrostShardProjectile extends Node2D:
	var dir := Vector2.RIGHT
	var frames: SpriteFrames = null
	var dmg := 10.0
	var _t := 0.0
	var _shattering := false
	var _shatter_t := 0.0
	var _spr: AnimatedSprite2D = null
	var _chips: Array[ColorRect] = []
	var _chip_vels: Array[Vector2] = []
	const DURATION := 1.25
	const SPEED := 165.0
	const SHATTER_DUR := 0.24

	func _ready() -> void:
		z_index = 4
		rotation = dir.angle()
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = frames
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2.ONE * 1.1
		_spr.play("fx")
		add_child(_spr)

	func _begin_shatter() -> void:
		if _shattering:
			return
		_shattering = true
		_shatter_t = 0.0
		rotation = 0.0
		_spr.visible = false
		var cols := [
			Color(0.95, 0.99, 1.0, 1.0),
			Color(0.60, 0.90, 1.0, 1.0),
			Color(0.31, 0.78, 0.94, 1.0),
			Color(0.78, 0.95, 1.0, 1.0),
			Color(0.18, 0.34, 0.50, 1.0),
		]
		for i in cols.size():
			var r := ColorRect.new()
			var sz := 3.0 if (i % 2 == 0) else 2.0
			r.size = Vector2(sz + 1.0, sz)
			r.position = -r.size * 0.5
			r.color = cols[i]
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(r)
			_chips.append(r)
			var a := float(i) * (TAU / float(cols.size())) + randf_range(-0.35, 0.35)
			_chip_vels.append(Vector2.from_angle(a) * randf_range(48.0, 86.0) + dir * 24.0)

	func _physics_process(delta: float) -> void:
		if _shattering:
			_shatter_t += delta
			var fade := 1.0 - clampf(_shatter_t / SHATTER_DUR, 0.0, 1.0)
			for i in _chips.size():
				_chips[i].position += _chip_vels[i] * delta
				_chip_vels[i].y += 140.0 * delta
				_chips[i].modulate.a = fade
			if _shatter_t >= SHATTER_DUR:
				queue_free()
			return
		_t += delta
		global_position += dir * SPEED * delta
		var pl := G.player
		if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < 9.5:
			pl.take_damage(dmg, global_position)
			if pl.has_method("apply_slow"):
				pl.apply_slow(0.72, 1.2)
			_begin_shatter()
			return
		if _t >= DURATION:
			_begin_shatter()


func _tick_glacier_brute_quake(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 185.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.72
			_el_hit_done = false
			sprite.flip_h = dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Hammer wind-up overhead (frames 0->1).
		_el_t -= delta
		if _el_t < 0.34:
			sprite.frame = 1
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.52
			sprite.frame = 2
			Fx.spawn(main.fx_layer, global_position + Vector2(0, 6.0), "glacier_quake_ring", 1.85)
			Sfx.play("elite_ice_quake", -3.0, 0.06)
		return true
	if _el_state == 2:
		# Hammer slam & expanding cryo shockwave (frames 2->3->4).
		_el_t -= delta
		var p := 1.0 - clampf(_el_t / 0.52, 0.0, 1.0)
		sprite.frame = 2 if p < 0.24 else (3 if p < 0.64 else 4)
		var ring_r := lerpf(24.0, 112.0, p)
		if not _el_hit_done and p >= 0.18 and dist <= ring_r and pl.invuln <= 0.0:
			_el_hit_done = true
			_contact_cd = 0.65
			pl.take_damage(dmg * 1.15, global_position)
			if pl.has_method("apply_slow"):
				pl.apply_slow(0.70, 1.4)
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.22
			sprite.frame = 5
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(5.5, 6.5)
		sprite.play("Move")
	return true


func _spawn_anubis_bolts(dir: Vector2) -> void:
	if _anubis_bolt_frames == null:
		_anubis_bolt_frames = SpriteLib.strip_frames(
			"anubis_guard_bolt",
			"res://assets/sprites/Elites/scorched_sands/Elite_Anubis_Guard_Bolt.png",
			16, 12, 4, 12.0, true
		)
	if main == null or main.fx_layer == null:
		return
	var base_ang := dir.angle()
	for offset_deg in [-18.0, 0.0, 18.0]:
		var b := AnubisBoltProjectile.new()
		var d := Vector2.from_angle(base_ang + deg_to_rad(offset_deg))
		b.global_position = global_position + d * 13.0
		b.dir = d
		b.frames = _anubis_bolt_frames
		b.dmg = dmg * 0.90
		main.fx_layer.add_child(b)


func _tick_anubis_guard_bolts(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 215.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.56
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Raise glowing khopesh (frames 0->1->2).
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.36 else (1 if _el_t > 0.16 else 2)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.24
			sprite.frame = 3
			_spawn_anubis_bolts(_el_dir)
			Sfx.play("elite_bolt", -5.0, 0.08)
		return true
	if _el_state == 2:
		# Swing release follow-through (frame 3->4).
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
		_el_cd = randf_range(5.0, 6.0)
		sprite.play("Move")
	return true


class AnubisBoltProjectile extends Node2D:
	var dir := Vector2.RIGHT
	var frames: SpriteFrames = null
	var dmg := 12.0
	var _t := 0.0
	const DURATION := 1.35
	const SPEED := 160.0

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
		var pl := G.player
		if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < 9.5:
			pl.take_damage(dmg, global_position)
			if pl.has_method("apply_bleed"):
				pl.apply_bleed(3.0)
			queue_free()
			return
		if _t >= DURATION:
			queue_free()


func _spawn_scarab_venom(target_pos: Vector2) -> void:
	if _scarab_glob_frames == null:
		_scarab_glob_frames = SpriteLib.strip_frames(
			"scarab_venom_glob",
			"res://assets/sprites/Elites/scorched_sands/Elite_Scarab_Champion_Venom.png",
			16, 16, 4, 12.0, true
		)
	if _scarab_pool_frames == null:
		_scarab_pool_frames = SpriteLib.strip_frames(
			"acid_bubble_pool",
			"res://assets/sprites/Weapons/Projectiles/Acid_Bubble_Pool.png",
			8, 16, 6, 7.5, true
		)
	if main == null or main.fx_layer == null:
		return
	var lob := ScarabVenomLob.new()
	lob.start_pos = global_position + Vector2(0, -6.0)
	lob.target_pos = target_pos
	lob.glob_frames = _scarab_glob_frames
	lob.pool_frames = _scarab_pool_frames
	lob.dmg = dmg * 0.45
	main.fx_layer.add_child(lob)


func _tick_scarab_champion_venom(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 210.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.56
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Mandibles charge green venom (frames 0->1).
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.28 else 1
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.26
			sprite.frame = 2
			_spawn_scarab_venom(pl.global_position)
			Sfx.play("elite_venom", -5.0, 0.08)
		return true
	if _el_state == 2:
		# Spit follow-through (frames 2->3->4).
		_el_t -= delta
		sprite.frame = 2 if _el_t > 0.16 else (3 if _el_t > 0.08 else 4)
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.18
			sprite.frame = 5
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(5.5, 6.5)
		sprite.play("Move")
	return true


class ScarabVenomLob extends Node2D:
	var start_pos := Vector2.ZERO
	var target_pos := Vector2.ZERO
	var glob_frames: SpriteFrames = null
	var pool_frames: SpriteFrames = null
	var dmg := 8.0
	var _t := 0.0
	var _landed := false
	var _tick_cd := 0.0
	var _spr: AnimatedSprite2D = null
	var _plumes: Array[AnimatedSprite2D] = []
	const FLIGHT := 0.62
	const POOL_DUR := 2.80
	const POOL_RADIUS := 30.0

	func _ready() -> void:
		z_index = 2
		global_position = start_pos
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = glob_frames
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2.ONE * 1.1
		_spr.play("fx")
		add_child(_spr)

	func _draw() -> void:
		if not _landed:
			return
		# Giant Scorpion style translucent acid-green circular sludge pool.
		var fade := clampf((POOL_DUR - _t) / 0.5, 0.0, 1.0) if _t > POOL_DUR - 0.5 else 1.0
		draw_circle(Vector2.ZERO, POOL_RADIUS, Color(0.38, 0.85, 0.18, 0.34 * fade))
		draw_circle(Vector2.ZERO, POOL_RADIUS * 0.65, Color(0.55, 0.96, 0.25, 0.18 * fade))
		draw_arc(Vector2.ZERO, POOL_RADIUS, 0.0, TAU, 24, Color(0.62, 1.0, 0.28, 0.58 * fade), 2.0)

	func _spawn_pool_plumes() -> void:
		# Spawn 10 rising & popping toxic bubbles scattered across the sludge pool.
		var n := 10
		for i in n:
			var a := float(i) * (TAU / float(n)) + randf_range(-0.32, 0.32)
			var r := POOL_RADIUS * sqrt(randf_range(0.08, 0.82))
			var p := AnimatedSprite2D.new()
			p.sprite_frames = pool_frames
			p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.position = Vector2(cos(a) * r, sin(a) * r - 5.0)
			p.scale = Vector2.ONE * randf_range(0.9, 1.35)
			p.play("fx")
			p.frame = i % 6
			p.speed_scale = randf_range(0.75, 1.25)
			add_child(p)
			_plumes.append(p)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not _landed:
			var p := clampf(_t / FLIGHT, 0.0, 1.0)
			var base := start_pos.lerp(target_pos, p)
			var arc_y := -42.0 * sin(p * PI)
			global_position = base + Vector2(0, arc_y)
			_spr.rotation = (target_pos - start_pos).angle() + (p - 0.5) * 0.9
			if p >= 1.0:
				_landed = true
				_t = 0.0
				_tick_cd = 0.0
				global_position = target_pos
				_spr.visible = false
				z_as_relative = false
				z_index = -1
				_spawn_pool_plumes()
				queue_redraw()
			return
		# Bubbling toxic puddle DoT tick.
		_tick_cd -= delta
		if _tick_cd <= 0.0:
			var pl := G.player
			if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < POOL_RADIUS:
				_tick_cd = 0.55
				pl.take_damage(dmg, global_position)
				if pl.has_method("apply_poison"):
					pl.apply_poison(2.5, 2.5)
		if _t > POOL_DUR - 0.5:
			var fade := clampf((POOL_DUR - _t) / 0.5, 0.0, 1.0)
			for p in _plumes:
				p.modulate.a = fade
			queue_redraw()
		if _t >= POOL_DUR:
			queue_free()


func _spawn_geode_burst() -> void:
	if _geode_orb_frames == null:
		_geode_orb_frames = SpriteLib.strip_frames(
			"amethyst_geode_orb",
			"res://assets/sprites/Weapons/Projectiles/Amethyst_Geode_Orb.png",
			12, 12, 4, 10.0, true
		)
	if main == null or main.fx_layer == null:
		return
	var offset_a := 0.0 if (randi() % 2 == 0) else PI * 0.25
	for i in 4:
		var o := GeodeOrbProjectile.new()
		var d := Vector2.from_angle(offset_a + float(i) * (PI * 0.5))
		o.global_position = global_position + d * 10.0
		o.dir = d
		o.main_ref = main
		o.frames = _geode_orb_frames
		o.dmg = dmg * 0.90
		main.fx_layer.add_child(o)


func _tick_geode_shell_slam(delta: float, pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 210.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.84
			_el_hit_done = false
			sprite.flip_h = dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Hold clearly on crystal-glow frame 1 (0.44 s) so back crystals visibly flare bright orchid!
		_el_t -= delta
		if _el_t > 0.64:
			sprite.frame = 0
			sprite.modulate = Color(1.0, 1.0, 1.0)
		elif _el_t > 0.20:
			sprite.frame = 1
			var pulse := 0.5 + 0.5 * sin((_el_t - 0.20) * 18.0)
			sprite.modulate = Color(1.18 + pulse * 0.22, 0.92 + pulse * 0.16, 1.25 + pulse * 0.30)
		else:
			sprite.frame = 2
			sprite.modulate = Color(1.0, 1.0, 1.0)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.36
			sprite.frame = 3
			sprite.modulate = Color(1.0, 1.0, 1.0)
			_spawn_geode_burst()
			Sfx.play("elite_stomp", -4.0, 0.14)
			if dist <= 42.0 and pl.invuln <= 0.0:
				_el_hit_done = true
				pl.take_damage(dmg * 1.1, global_position)
				if pl.has_method("apply_fragile"):
					pl.apply_fragile(4.0)
		return true
	if _el_state == 2:
		# Slam crack ring (frames 3->4).
		_el_t -= delta
		sprite.frame = 3 if _el_t > 0.16 else 4
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.18
			sprite.frame = 5
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(5.0, 6.0)
		sprite.modulate = Color(1.0, 1.0, 1.0)
		sprite.play("Move")
	return true


class GeodeOrbProjectile extends Node2D:
	var dir := Vector2.RIGHT
	var main_ref: Node = null
	var frames: SpriteFrames = null
	var dmg := 12.0
	var _t := 0.0
	const MAX_LIFE := 6.0
	const SPEED := 145.0

	func _ready() -> void:
		z_index = 4
		var s := AnimatedSprite2D.new()
		s.sprite_frames = frames
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * 1.05
		s.play("fx")
		add_child(s)

	func _draw() -> void:
		var pulse := 0.85 + 0.15 * sin(_t * 12.0)
		draw_circle(Vector2.ZERO, 12.0 * pulse, Color(0.76, 0.30, 1.0, 0.24))
		draw_circle(Vector2.ZERO, 7.5 * pulse, Color(0.94, 0.72, 1.0, 0.32))

	func _physics_process(delta: float) -> void:
		_t += delta
		global_position += dir * SPEED * delta
		queue_redraw()
		var pl := G.player
		if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < 10.0:
			pl.take_damage(dmg, global_position)
			if pl.has_method("apply_bleed"):
				pl.apply_bleed(3.0)
			queue_free()
			return
		var on_screen: bool = main_ref != null and main_ref.is_in_camera_view(global_position, 36.0)
		if (_t > 0.4 and not on_screen) or _t >= MAX_LIFE:
			queue_free()


func _spawn_prism_beam(dir: Vector2, windup_dur: float, fire_dur: float) -> void:
	if _prism_beam_frames == null:
		_prism_beam_frames = SpriteLib.strip_frames(
			"prism_sentinel_beam",
			"res://assets/sprites/Elites/crystal_caves/Elite_Prism_Sentinel_Beam.png",
			64, 16, 6, 14.0, false
		)
	if main == null or main.fx_layer == null:
		return
	if _el_fx_node != null and is_instance_valid(_el_fx_node):
		_el_fx_node.queue_free()
	var beam := PrismRefractionBeam.new()
	beam.owner_enemy = self
	beam.dir = dir
	beam.frames = _prism_beam_frames
	beam.dmg = dmg * 1.15
	beam.windup_dur = windup_dur
	beam.fire_dur = fire_dur
	beam.global_position = global_position
	_el_fx_node = beam
	main.fx_layer.add_child(beam)


func _tick_prism_sentinel_shot(delta: float, _pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 320.0 and main.is_in_camera_view(global_position, 12.0):
			_el_state = 1
			_el_t = 0.65
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			_spawn_prism_beam(_el_dir, 0.65, 0.42)
			return true
		return false
	if _el_state == 1:
		# Eye-charge flare wind-up: frame 0 -> bright orb frame 1 -> refraction cross frame 2.
		_el_t -= delta
		if _el_t > 0.44:
			sprite.frame = 0
			sprite.modulate = Color(1.0, 1.0, 1.0)
		elif _el_t > 0.16:
			sprite.frame = 1
			var pulse := 0.5 + 0.5 * sin((_el_t - 0.16) * 20.0)
			sprite.modulate = Color(1.0 + pulse * 0.15, 1.12 + pulse * 0.25, 1.2 + pulse * 0.30)
		else:
			sprite.frame = 2
			sprite.modulate = Color(1.15, 1.32, 1.40)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.42
			sprite.frame = 3
			sprite.modulate = Color(1.0, 1.0, 1.0)
			Sfx.play("elite_prism_beam", -4.0, 0.06)
		return true
	if _el_state == 2:
		# Active straight refraction beam (frames 3->4).
		_el_t -= delta
		sprite.frame = 3 if _el_t > 0.18 else 4
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.18
			sprite.frame = 5
			_el_fx_node = null
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(4.5, 5.5)
		sprite.modulate = Color(1.0, 1.0, 1.0)
		sprite.play("Move")
	return true


class PrismRefractionBeam extends Node2D:
	var owner_enemy: Enemy = null
	var dir := Vector2.RIGHT
	var frames: SpriteFrames = null
	var dmg := 20.0
	var windup_dur := 0.65
	var fire_dur := 0.42
	var _t := 0.0
	var _hit_done := false
	var _spr: AnimatedSprite2D = null
	const BEAM_LEN := 340.0
	const HALF_WIDTH := 10.5

	func _ready() -> void:
		z_index = 4
		rotation = dir.angle()
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = frames
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.centered = true
		_spr.offset = Vector2(32.0, 0.0)
		_spr.scale = Vector2(BEAM_LEN / 64.0, 1.25)
		_spr.visible = false
		add_child(_spr)

	func _draw() -> void:
		if _t < windup_dur:
			var p := clampf(_t / windup_dur, 0.0, 1.0)
			var alpha := 0.22 + 0.48 * p
			var w := 1.5 + 2.5 * p
			draw_line(Vector2(6.0, 0.0), Vector2(BEAM_LEN, 0.0), Color(0.88, 0.40, 1.0, alpha * 0.65), w + 3.0)
			draw_line(Vector2(6.0, 0.0), Vector2(BEAM_LEN, 0.0), Color(0.40, 1.0, 1.0, alpha), w)
			return
		# Subtle muzzle glow at the eye while firing.
		var ft := _t - windup_dur
		var fade := 1.0 - clampf(ft / fire_dur, 0.0, 1.0)
		draw_circle(Vector2(6.0, 0.0), 11.0 * (0.65 + 0.35 * fade), Color(0.88, 0.40, 1.0, 0.34 * fade))
		draw_circle(Vector2(6.0, 0.0), 6.5 * (0.65 + 0.35 * fade), Color(0.91, 1.0, 1.0, 0.55 * fade))

	func _physics_process(delta: float) -> void:
		if owner_enemy == null or not is_instance_valid(owner_enemy) or not owner_enemy.alive or owner_enemy.dying:
			queue_free()
			return
		global_position = owner_enemy.global_position
		_t += delta
		if _t >= windup_dur + fire_dur:
			queue_free()
			return
		if _t >= windup_dur:
			var ft := _t - windup_dur
			if not _spr.visible:
				_spr.visible = true
				_spr.play("fx")
			# Line-segment hitbox against player during peak frames.
			if not _hit_done and ft >= 0.04 and ft <= fire_dur * 0.80:
				var pl := G.player
				if pl != null and pl.alive and pl.invuln <= 0.0:
					var seg_start := global_position + dir * 6.0
					var seg_end := global_position + dir * BEAM_LEN
					var ab := seg_end - seg_start
					var ab_len_sq := maxf(0.001, ab.length_squared())
					var proj := clampf((pl.global_position - seg_start).dot(ab) / ab_len_sq, 0.0, 1.0)
					var closest := seg_start + ab * proj
					if closest.distance_to(pl.global_position) <= HALF_WIDTH:
						_hit_done = true
						pl.take_damage(dmg, global_position)
						if pl.has_method("apply_fragile"):
							pl.apply_fragile(4.0)
		queue_redraw()


func _spawn_brimstone_flail(windup_dur: float, spin_dur: float) -> void:
	if _brimstone_flail_tex == null:
		_brimstone_flail_tex = SpriteLib.texture("res://assets/sprites/Elites/the_pyre/Elite_Brimstone_Flail.png")
	if _brimstone_chain_tex == null:
		_brimstone_chain_tex = SpriteLib.texture("res://assets/sprites/Elites/the_pyre/Elite_Brimstone_Chain.png")
	if main == null or main.fx_layer == null:
		return
	if _el_fx_node != null and is_instance_valid(_el_fx_node):
		_el_fx_node.queue_free()
	var fl := BrimstoneChainFlail.new()
	fl.owner_enemy = self
	fl.flail_tex = _brimstone_flail_tex
	fl.chain_tex = _brimstone_chain_tex
	fl.dmg = dmg * 0.95
	fl.windup_dur = windup_dur
	fl.spin_dur = spin_dur
	fl.start_ang = (G.player.global_position - global_position).angle() if G.player != null else 0.0
	fl.global_position = global_position
	_el_fx_node = fl
	main.fx_layer.add_child(fl)


func _tick_brimstone_behemoth_flail(delta: float, _pl: Node2D, dir: Vector2, dist: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 195.0 and main.is_in_camera_view(global_position, 16.0):
			_el_state = 1
			_el_t = 0.70
			sprite.flip_h = dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			_spawn_brimstone_flail(0.70, 2.50)
			return true
		return false
	if _el_state == 1:
		# Wind-up stance while dotted orbit ring telegraphs fixed ~72px radius.
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.35 else 1
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 2.50
			sprite.frame = 2
			Sfx.play("elite_chain_flail", -4.0, 0.06)
		return true
	if _el_state == 2:
		# Active Hellchain Spin (~2.5 s, twisting frames 2 <-> 3).
		_el_t -= delta
		sprite.frame = 2 if (int(_el_t * 6.0) % 2 == 0) else 3
		if _el_t <= 0.0:
			_el_state = 3
			_el_t = 0.24
			sprite.frame = 4
		return true
	# State 3: recovery back to Move.
	_el_t -= delta
	sprite.frame = 4 if _el_t > 0.12 else 5
	if _el_t <= 0.0:
		_el_state = 0
		_el_cd = randf_range(5.5, 6.5)
		_el_fx_node = null
		sprite.play("Move")
	return true


class BrimstoneChainFlail extends Node2D:
	var owner_enemy: Enemy = null
	var flail_tex: Texture2D = null
	var chain_tex: Texture2D = null
	var dmg := 18.0
	var windup_dur := 0.70
	var spin_dur := 2.50
	var start_ang := 0.0
	var _t := 0.0
	var _pivot: Node2D = null
	var _ball_spr: Sprite2D = null
	var _chain_segs: Array[Sprite2D] = []
	var _hit_cd := 0.0
	const ORBIT_R := 128.0
	const ANG_SPEED := TAU * 0.92
	const CHAIN_SEGS := 3
	const CHAIN_SCALE := 0.80
	const BALL_SCALE := 0.95

	func _ready() -> void:
		z_index = 4
		_pivot = Node2D.new()
		_pivot.visible = false
		add_child(_pivot)
		var seg_w := (49.0 * CHAIN_SCALE) if chain_tex != null else 39.0
		# Place 3 tiled fiery chain strips straight from hand (0,0) to ball's attachment ring.
		var target_chain_len := ORBIT_R - 14.0
		var step := target_chain_len / float(CHAIN_SEGS)
		for i in CHAIN_SEGS:
			var cs := Sprite2D.new()
			cs.texture = chain_tex
			cs.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cs.centered = true
			cs.scale = Vector2(step / maxf(1.0, seg_w) * CHAIN_SCALE, CHAIN_SCALE)
			cs.position = Vector2(step * (float(i) + 0.5), 0.0)
			_pivot.add_child(cs)
			_chain_segs.append(cs)
		_ball_spr = Sprite2D.new()
		_ball_spr.texture = flail_tex
		_ball_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ball_spr.centered = true
		_ball_spr.scale = Vector2.ONE * BALL_SCALE
		_ball_spr.position = Vector2(ORBIT_R, 0.0)
		_pivot.add_child(_ball_spr)

	func _hand_offset() -> Vector2:
		if owner_enemy == null or not is_instance_valid(owner_enemy):
			return Vector2.ZERO
		var sx: float = 16.0 if owner_enemy.sprite.flip_h else -16.0
		var s: float = owner_enemy.scale.x * owner_enemy.sprite.scale.x
		return Vector2(sx * s, -13.0 * s)

	func _draw() -> void:
		var hp := _hand_offset()
		if _t < windup_dur:
			return
		var spin_t := _t - windup_dur
		var ang := start_ang + spin_t * ANG_SPEED
		var ball_pos := hp + Vector2.from_angle(ang) * ORBIT_R
		# Trailing ember dots behind the swinging spiked ball.
		for k in range(1, 5):
			var ta := ang - float(k) * 0.11
			var tp := hp + Vector2.from_angle(ta) * ORBIT_R
			var fade := 1.0 - float(k) / 5.0
			draw_circle(tp, 3.6 * fade, Color(1.0, 0.45, 0.12, 0.50 * fade))
		# Soft fiery glow halo behind the spiked ball.
		draw_circle(ball_pos, 19.0, Color(1.0, 0.36, 0.08, 0.28))

	func _physics_process(delta: float) -> void:
		if owner_enemy == null or not is_instance_valid(owner_enemy) or not owner_enemy.alive or owner_enemy.dying:
			queue_free()
			return
		global_position = owner_enemy.global_position
		_t += delta
		if _t >= windup_dur + spin_dur:
			queue_free()
			return
		if _t >= windup_dur:
			var hp := _hand_offset()
			var spin_t := _t - windup_dur
			var ang := start_ang + spin_t * ANG_SPEED
			_pivot.visible = true
			_pivot.position = hp
			_pivot.rotation = ang
			var ball_pos := hp + Vector2.from_angle(ang) * ORBIT_R
			_hit_cd -= delta
			var pl := G.player
			if _hit_cd <= 0.0 and pl != null and pl.alive and pl.invuln <= 0.0:
				var seg_a := global_position + hp
				var seg_b := global_position + ball_pos
				var ab := seg_b - seg_a
				var ab_len_sq := maxf(0.001, ab.length_squared())
				var proj := clampf((pl.global_position - seg_a).dot(ab) / ab_len_sq, 0.0, 1.0)
				var closest := seg_a + ab * proj
				var hit_r := 18.0 if proj > 0.85 else 7.5
				if closest.distance_to(pl.global_position) < hit_r:
					_hit_cd = 0.45
					pl.take_damage(dmg, seg_b)
					if pl.has_method("apply_burn"):
						pl.apply_burn(1.8, 3.5)
		queue_redraw()


func _spawn_executioner_slash(dir: Vector2) -> void:
	if _hellfire_slash_frames == null:
		var base_sf := SpriteLib.strip_frames(
			"hellfire_executioner_slash",
			"res://assets/sprites/Elites/the_pyre/Elite_Hellfire_Executioner_Slash.png",
			32, 32, 8, 12.0, false
		)
		var loop_sf := SpriteFrames.new()
		if loop_sf.has_animation("default"):
			loop_sf.remove_animation("default")
		loop_sf.add_animation("fx")
		loop_sf.set_animation_speed("fx", 10.0)
		loop_sf.set_animation_loop("fx", true)
		for fi in [2, 3, 4]:
			loop_sf.add_frame("fx", base_sf.get_frame_texture("fx", fi))
		_hellfire_slash_frames = loop_sf
	if main == null or main.fx_layer == null:
		return
	var sl := HellfireSlashProjectile.new()
	sl.global_position = global_position + dir * 14.0
	sl.dir = dir.normalized()
	sl.main_ref = main
	sl.frames = _hellfire_slash_frames
	sl.dmg = dmg * 1.15
	main.fx_layer.add_child(sl)


func _tick_hellfire_executioner_charge(delta: float, _pl: Node2D, dir: Vector2, dist: float, _eff_slow: float, _frenzy_mult: float) -> bool:
	if _el_state == 0:
		_el_cd -= delta
		if _el_cd <= 0.0 and dist < 215.0 and main.is_in_camera_view(global_position, 14.0):
			_el_state = 1
			_el_t = 0.58
			_el_dir = dir
			sprite.flip_h = _el_dir.x < 0.0
			sprite.play("Attack")
			sprite.pause()
			sprite.frame = 0
			return true
		return false
	if _el_state == 1:
		# Wind-up: neutral (0) -> crown & axe flare (1) -> raised cleave (2).
		_el_t -= delta
		sprite.frame = 0 if _el_t > 0.38 else (1 if _el_t > 0.16 else 2)
		if _el_t <= 0.0:
			_el_state = 2
			_el_t = 0.30
			sprite.frame = 3
			_spawn_executioner_slash(_el_dir)
			Sfx.play("elite_slash", -4.0, 0.06)
		return true
	if _el_state == 2:
		# Sweeping cleave (3) -> low two-handed follow-through (4).
		_el_t -= delta
		sprite.frame = 3 if _el_t > 0.14 else 4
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


class HellfireSlashProjectile extends Node2D:
	var dir := Vector2.RIGHT
	var main_ref: Node = null
	var frames: SpriteFrames = null
	var dmg := 20.0
	var _t := 0.0
	var _trail_t := 0.08
	var _trail_count := 0
	var _hit_done := false
	const MAX_LIFE := 6.0
	const SPEED := 185.0
	const TRAIL_INTERVAL := 0.18
	const MAX_TRAIL := 6
	const BossHazardScript = preload("res://scripts/entities/boss_hazard.gd")

	func _ready() -> void:
		z_index = 4
		rotation = dir.angle()
		var s := AnimatedSprite2D.new()
		s.sprite_frames = frames
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.scale = Vector2.ONE * 1.45
		s.play("fx")
		add_child(s)

	func _drop_flame() -> void:
		if main_ref == null or main_ref.fx_layer == null:
			return
		var z: Node2D = BossHazardScript.new()
		main_ref.fx_layer.add_child(z)
		z.setup_flame_zone(main_ref, global_position - dir * 8.0, 16.0, 1.8, dmg * 0.40, "demon_flames")
		z.z_as_relative = false
		z.z_index = -1

	func _physics_process(delta: float) -> void:
		_t += delta
		global_position += dir * SPEED * delta
		# Leave damaging burning patches along the flight path (matches Fireball Lv4 trail).
		if _trail_count < MAX_TRAIL:
			_trail_t -= delta
			if _trail_t <= 0.0:
				_trail_t = TRAIL_INTERVAL
				_trail_count += 1
				_drop_flame()
		if not _hit_done:
			var pl := G.player
			if pl != null and pl.alive and pl.invuln <= 0.0 and global_position.distance_to(pl.global_position) < 20.0:
				_hit_done = true
				pl.take_damage(dmg, global_position)
				if pl.has_method("apply_burn"):
					pl.apply_burn(1.8, 3.5)
		var on_screen: bool = main_ref != null and main_ref.is_in_camera_view(global_position, 48.0)
		if (_t > 0.4 and not on_screen) or _t >= MAX_LIFE:
			queue_free()
