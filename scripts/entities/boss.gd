class_name Boss
extends Node2D
## Boss entity: telegraphed lunge + unique per-boss signature attack, enrage, final-boss win hook.

signal hp_changed(hp: float, max_hp: float)

const BossHazardScript = preload("res://scripts/entities/boss_hazard.gd")

enum State { CHASE, WINDUP, LUNGE, COOLDOWN, SPECIAL }

var id := ""
var title := ""
var special := ""
var hp := 100.0
var max_hp := 100.0
var speed := 45.0
var dmg := 14.0
var radius := 12.0
var alive := true
var dying := false
var is_final := false
var sprite: AnimatedSprite2D
var main: Node = null

var _state: State = State.CHASE
var _state_t := 0.0
var _lunge_dir := Vector2.RIGHT
var _kb := Vector2.ZERO
var _age := 0.0
var _enraged := false
var _enrage_at := 120.0
var _enrage_vfx_t := -1.0
var _enrage_ember_cd := 0.0
var _enrage_draw_cd := 0.0
var _enrage_embers: Array[Dictionary] = []
var _enrage_rays: Array[Dictionary] = []
var _slow_mult := 1.0
var _slow_until := 0.0
var _contact_cd := 0.0
var _special_cd := 3.5
var _spec_phase := 0
var _spec_t := 0.0
var _spec_sub_t := 0.0
var _spec_angle := 0.0
var _spec_count := 0
var _spec_cycle := 0
var _invuln_mist := false
var _airborne := false
var _leap_start := Vector2.ZERO
var _leap_target := Vector2.ZERO
var _leap_height := 0.0


func setup(p_main: Node, boss_id: String, pos: Vector2) -> void:
	main = p_main
	id = boss_id
	var data: Dictionary = DB.BOSSES[boss_id]
	title = str(data.get("title", boss_id))
	special = str(data.get("special", ""))
	hp = float(data["hp"])
	max_hp = hp
	speed = float(data["spd"])
	dmg = float(data["dmg"])
	radius = float(data.get("r", 12.0))
	scale = Vector2.ONE * float(data.get("scale", 1.0))
	is_final = bool(data.get("final", false)) and not G.endless and (not G.is_gauntlet() or G.is_gauntlet_final_stage())
	_enrage_at = float(data.get("enrage", 120.0))
	if G.is_gauntlet() and not G.endless:
		var st := float(G.gauntlet_stage)
		var early_final_trim := 1.0
		if bool(data.get("final", false)) and not is_final:
			early_final_trim = 0.65 if G.gauntlet_stage == 0 else (0.82 if G.gauntlet_stage == 1 else 1.0)
		hp *= (1.0 + 0.55 * st) * early_final_trim
		max_hp = hp
		dmg *= (1.0 + 0.13 * st)
	if G.endless and G.endless_loop > 0:
		var lp := float(G.endless_loop)
		hp *= pow(1.6, lp)
		max_hp = hp
		dmg *= pow(1.2, lp)
		speed *= minf(1.30, 1.0 + 0.05 * lp)
		_enrage_at = maxf(35.0, _enrage_at - 15.0 * lp)
	position = pos
	_state = State.CHASE
	_state_t = 0.0
	_age = 0.0
	_enraged = G.endless and G.endless_loop >= 2
	_enrage_vfx_t = -1.0
	_enrage_ember_cd = 0.0
	_enrage_draw_cd = 0.0
	_enrage_embers.clear()
	_enrage_rays.clear()
	_slow_mult = 1.0
	_slow_until = 0.0
	_special_cd = 3.5
	_spec_cycle = 0
	_invuln_mist = false
	_airborne = false
	_leap_height = 0.0
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	sprite.sprite_frames = SpriteLib.boss_frames(id)
	var ft := sprite.sprite_frames.get_frame_texture("Move", 0)
	if ft != null and ft.get_height() > DB.BOSS_CELL:
		scale = Vector2.ONE * float(data.get("scale", 1.0)) * (float(DB.BOSS_CELL) / float(ft.get_height()))
	sprite.modulate = Color(1, 1, 1)
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE
	modulate = Color(1, 1, 1)
	sprite.play("Move")
	z_index = 2
	queue_redraw()
	hp_changed.emit(hp, max_hp)


func apply_slow(mult: float, dur: float) -> void:
	_slow_mult = minf(_slow_mult, mult)
	_slow_until = maxf(_slow_until, G.run_time + dur)


## Push the boss away without dealing damage or flashing (aura Holy Pulse).
func apply_knockback(from_pos: Vector2, kb: float) -> void:
	if dying or not alive or _invuln_mist:
		return
	if kb > 0.0 and from_pos.distance_to(global_position) > 0.001:
		var mult := 0.02 if (_state == State.SPECIAL and special == "shell_spin") else 0.06
		_kb += (global_position - from_pos).normalized() * kb * mult


func take_damage(amount: float, _crit: bool, from_pos: Vector2, kb := 0.0) -> void:
	if dying or not alive or _invuln_mist:
		return
	hp = maxf(hp - amount, 0.0)
	hp_changed.emit(hp, max_hp)
	if kb > 0.0 and from_pos.distance_to(global_position) > 0.001:
		var mult := 0.02 if (_state == State.SPECIAL and special == "shell_spin") else 0.06
		_kb += (global_position - from_pos).normalized() * kb * mult
	if hp <= 0.0:
		_die()


func _die() -> void:
	dying = true
	alive = false
	_invuln_mist = false
	_airborne = false
	_leap_height = 0.0
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE
	modulate = Color(1, 1, 1)
	queue_redraw()
	sprite.play("Death")
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--smoketest"):
		print("[boss] died, anim=", sprite.animation, " playing=", sprite.is_playing(), " loop=", sprite.sprite_frames.get_animation_loop("Death"))
	Sfx.play("boss_roar", -2.0, 0.02)
	if main != null:
		main.on_boss_died(self)
	if not sprite.animation_finished.is_connected(_on_death_done):
		sprite.animation_finished.connect(_on_death_done, CONNECT_ONE_SHOT)


func _on_death_done() -> void:
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--smoketest"):
		print("[boss] death anim finished")
	if main != null:
		main.release_boss(self)


func _physics_process(delta: float) -> void:
	if dying or main == null:
		return
	_age += delta
	if not _enraged and (_age > _enrage_at or hp <= max_hp * 0.40):
		_trigger_enrage()
	_tick_enrage_vfx(delta)
	if main.is_frozen():
		modulate = Color(0.72, 0.85, 1.25)
		return
	if G.run_time > _slow_until:
		_slow_mult = 1.0
		if not _invuln_mist and _enrage_vfx_t < 0.0 and modulate != Color(1, 1, 1):
			modulate = Color(1, 1, 1)

	var pl := G.player
	if pl == null or not pl.alive:
		return
	var to_player := pl.global_position - global_position
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.001 else Vector2.RIGHT
	sprite.flip_h = dir.x < 0.0
	_state_t -= delta
	_special_cd -= delta
	match _state:
		State.CHASE:
			if sprite.animation != "Move":
				sprite.play("Move")
			global_position += (dir * speed * _slow_mult + _kb) * delta
			var spec_range := 380.0 if special == "slime_slam" else 290.0
			if not special.is_empty() and _special_cd <= 0.0 and dist < spec_range:
				_begin_special(dir)
			elif dist < 64.0 and _state_t <= 0.0:
				_state = State.WINDUP
				_state_t = 0.5
				sprite.play("Hit")
		State.WINDUP:
			if _state_t <= 0.0:
				_state = State.LUNGE
				_state_t = 0.38
				_lunge_dir = (pl.global_position - global_position).normalized()
				sprite.play("Attack")
		State.LUNGE:
			global_position += _lunge_dir * speed * 3.8 * _slow_mult * delta
			if _state_t <= 0.0:
				_state = State.COOLDOWN
				_state_t = 1.2
		State.COOLDOWN:
			global_position += (dir * speed * 0.3 * _slow_mult + _kb) * delta
			if _state_t <= 0.0:
				_state = State.CHASE
				_state_t = randf_range(0.4, 1.2)
		State.SPECIAL:
			_tick_special(delta, pl, dir, dist)
	_kb = _kb.move_toward(Vector2.ZERO, 350.0 * delta)
	_contact_cd -= delta
	if not _invuln_mist and not _airborne:
		var is_pounce := _state == State.SPECIAL and special == "triple_pounce" and _spec_phase == 1
		var contact_dmg := dmg * (1.6 if (_state == State.LUNGE or is_pounce) else 1.0)
		if dist < radius + 7.0 and _contact_cd <= 0.0 and pl.invuln <= 0.0:
			_contact_cd = 0.6
			pl.take_damage(contact_dmg, global_position)


func _draw() -> void:
	# Sustained enraged aura + dramatic 3-phase in-world Enrage VFX (replaces top banner).
	_draw_enrage_vfx()
	# Ground shadow while Slime King is airborne during its long leap-slam.
	if _airborne or _leap_height > 0.5:
		var h_frac := clampf(_leap_height / 78.0, 0.0, 1.0)
		var rx := lerpf(13.0, 6.5, h_frac)
		var ry := lerpf(5.5, 2.8, h_frac)
		draw_set_transform(Vector2(0.0, 8.0), 0.0, Vector2(1.0, ry / rx))
		draw_circle(Vector2.ZERO, rx, Color(0.0, 0.0, 0.0, lerpf(0.45, 0.22, h_frac)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sylvan Hydra sky-smash landing target ring while airborne off-camera.
	if _state == State.SPECIAL and special == "venom_volley" and _spec_cycle % 2 == 1 and (_spec_phase == 2 or _spec_phase == 3):
		var slam_r := 44.0 / maxf(0.1, scale.x)
		var pulse := 0.5 + 0.5 * sin(_age * 16.0)
		var locked := _spec_phase == 3 or _spec_t <= 0.18
		var ring_col := Color(1.0, 0.28, 0.25, 0.90) if locked else Color(0.32, 0.95, 0.45, 0.78)
		var fill_col := Color(1.0, 0.25, 0.22, 0.22 + 0.12 * pulse) if locked else Color(0.28, 0.92, 0.42, 0.14 + 0.08 * pulse)
		draw_circle(Vector2.ZERO, slam_r, fill_col)
		draw_arc(Vector2.ZERO, slam_r, 0.0, TAU, 28, ring_col, 2.2)
		if _spec_phase == 3:
			var p := clampf(1.0 - _spec_t / 0.22, 0.0, 1.0)
			draw_arc(Vector2.ZERO, slam_r * (1.0 - p * 0.85), 0.0, TAU, 24, Color(0.95, 1.0, 0.85, 0.85), 1.8)
	# Target circle telegraph while The Wendigo winds up each pounce.
	if _state == State.SPECIAL and special == "triple_pounce" and _spec_phase == 0 and _spec_sub_t > 0.5:
		var end_pt := to_local(_leap_target)
		draw_circle(end_pt, 10.0, Color(0.95, 0.2, 0.25, 0.35))
		draw_arc(end_pt, 10.0, 0.0, TAU, 24, Color(0.95, 0.2, 0.25, 0.9), 1.5)
	# Crystal Crab shell_spin aura: charge ring during windup, pulsing crystal aura while crouching.
	if _state == State.SPECIAL and special == "shell_spin":
		if _spec_phase == 0:
			var p := clampf(1.0 - _spec_t / 0.55, 0.0, 1.0)
			draw_arc(Vector2.ZERO, lerpf(32.0, 16.0, p), 0.0, TAU, 20, Color(0.45, 0.95, 0.95, 0.35 + 0.5 * p), 2.0)
		elif _spec_cycle % 2 == 0:
			var pulse_r := 21.0 + 2.0 * sin(_spec_t * 12.0)
			draw_circle(Vector2.ZERO, pulse_r, Color(0.55, 0.90, 1.0, 0.14))
			draw_arc(Vector2.ZERO, pulse_r, 0.0, TAU, 24, Color(0.45, 0.95, 0.95, 0.65), 1.8)
	# Dread Skull mouth fireball charge flare during skull_inferno mouth barrage.
	if _state == State.SPECIAL and special == "skull_inferno" and _spec_cycle % 2 == 0 and _spec_phase == 0:
		var p := clampf(1.0 - _spec_t / 0.42, 0.0, 1.0)
		var mouth := Vector2(0.0, 5.0)
		draw_circle(mouth, lerpf(3.0, 9.5, p), Color(1.0, 0.45, 0.10, 0.30 + 0.45 * p))
		draw_circle(mouth, lerpf(1.5, 5.2, p), Color(1.0, 0.92, 0.55, 0.55 + 0.40 * p))


# ---------------------------------------------------------------------------
# Unique per-boss signature attacks (15 bosses)
# ---------------------------------------------------------------------------
func _begin_special(dir: Vector2) -> void:
	_state = State.SPECIAL
	_spec_phase = 0
	_spec_t = 0.55
	_spec_sub_t = 0.0
	_spec_angle = dir.angle()
	_spec_count = 0
	sprite.play("Hit")  # telegraph flash


func _end_special(cd := 1.1) -> void:
	_invuln_mist = false
	_airborne = false
	_leap_height = 0.0
	sprite.rotation = 0.0
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2.ONE
	modulate = Color(1, 1, 1)
	queue_redraw()
	_state = State.COOLDOWN
	_state_t = cd
	_special_cd = randf_range(3.2, 4.4) if _enraged else randf_range(4.6, 6.2)


func _tick_special(delta: float, pl: Player, dir: Vector2, _dist: float) -> void:
	_spec_t -= delta
	match special:
		"slime_slam":
			# Slime King: long-distance animated leap-slam onto the player's position.
			# Phase 0: crouch/squash charge + place landing telegraph at player spot.
			# Phase 1: airborne parabolic arc with squash/stretch & ground shadow.
			# Phase 2: heavy landing squash + acid pool + mini Slimes.
			if _spec_phase == 0:
				_leap_start = global_position
				var to_tgt := pl.global_position - _leap_start
				var leap_dist := minf(to_tgt.length(), 260.0)
				_leap_target = _leap_start + (to_tgt.normalized() * leap_dist if to_tgt.length_squared() > 1.0 else Vector2.RIGHT * 40.0)
				_spawn_telegraph(_leap_target, 52.0, 1.14, dmg * 1.15, Color(0.35, 0.95, 0.45), 1.0, 0.0, 2.4)
				_spec_phase = 1
				_spec_t = 0.42
				sprite.play("Hit")
			elif _spec_phase == 1:
				var p := clampf(1.0 - _spec_t / 0.42, 0.0, 1.0)
				sprite.scale = Vector2(lerpf(1.0, 1.34, p), lerpf(1.0, 0.70, p))
				sprite.position = Vector2(0.0, lerpf(0.0, 3.5, p))
				if _spec_t <= 0.0:
					_airborne = true
					_spec_phase = 2
					_spec_t = 0.72
					sprite.play("Attack")
					Sfx.play("whip", -6.0, 0.1)
			elif _spec_phase == 2:
				var t := clampf(1.0 - _spec_t / 0.72, 0.0, 1.0)
				global_position = _leap_start.lerp(_leap_target, t)
				_leap_height = 4.0 * t * (1.0 - t) * 78.0
				sprite.position = Vector2(0.0, -_leap_height)
				if t < 0.35:
					var u := t / 0.35
					sprite.scale = Vector2(lerpf(0.82, 0.92, u), lerpf(1.28, 1.12, u))
				elif t < 0.65:
					sprite.scale = Vector2(1.06, 0.94)
				else:
					var u := (t - 0.65) / 0.35
					sprite.scale = Vector2(lerpf(0.95, 0.78, u), lerpf(1.05, 1.30, u))
				queue_redraw()
				if _spec_t <= 0.0:
					global_position = _leap_target
					_airborne = false
					_leap_height = 0.0
					sprite.position = Vector2(0.0, 4.0)
					sprite.scale = Vector2(1.46, 0.60)
					queue_redraw()
					Sfx.play("bomb", -5.0)
					Fx.poof(main.fx_layer, global_position, 1.5)
					var n := 4 if _enraged else 3
					for i in n:
						var a := TAU * float(i) / float(n) + randf_range(-0.2, 0.2)
						_spawn_minion("Slime", global_position + Vector2.from_angle(a) * 26.0)
					_spec_phase = 3
					_spec_t = 0.24
			else:
				var r := clampf(1.0 - _spec_t / 0.24, 0.0, 1.0)
				sprite.scale = Vector2(lerpf(1.46, 1.0, r), lerpf(0.60, 1.0, r))
				sprite.position = Vector2(0.0, lerpf(4.0, 0.0, r))
				if _spec_t <= 0.0:
					_end_special(1.2)

		"grasping_roots":
			# Ancient Treant: 3-5 staggered ground fissures along player path that erupt gnarled grasping roots.
			if _spec_t <= 0.0:
				sprite.play("Attack")
				sprite.frame = 0
				Sfx.play("hit", -6.0)
				var n := 5 if _enraged else 3
				for i in n:
					var offset := pl.aim_dir * float(i) * 34.0 + Vector2(randf_range(-24, 24), randf_range(-24, 24))
					var h := BossHazardScript.new()
					main.world.add_child(h)
					h.setup_grasping_roots(main, pl.global_position + offset, 0.75 + float(i) * 0.08, dmg * 0.9, 26.0, 0.50, 1.5)
					h.erupt_sfx = (i == 0)
				_end_special(1.25)

		"venom_volley":
			# Sylvan Hydra: alternates between:
			#   - Even cycle: 3 staggered venom fan bursts leaving short toxic puddles.
			#   - Odd cycle:  Sky-Smash — coils up, rockets off-camera into the sky, tracks
			#                 the player with a ground target ring, then smashes straight down!
			if _spec_cycle % 2 == 0:
				if _spec_t <= 0.0:
					sprite.play("Attack")
					sprite.frame = 0
					Sfx.play("shoot", -6.0)
					var sweep := (_spec_count - 1) * 0.28
					var base_a := (pl.global_position - global_position).angle() + sweep
					var n := 4 if _enraged else 3
					for i in n:
						var a := base_a + (float(i) - float(n - 1) * 0.5) * 0.24
						_spawn_orb(global_position, Vector2.from_angle(a) * 150.0, dmg * 0.85,
							Color(0.45, 0.95, 0.25), 6.0, 1.5, 0.0, 0, 2.5, 20.0)
					_spec_count += 1
					if _spec_count >= 3:
						_spec_cycle += 1
						_end_special(1.3)
					else:
						_spec_t = 0.45
			else:
				if _spec_phase == 0:
					# Phase 0: Coiled crouch wind-up (Jump F0)
					if _spec_sub_t == 0.0:
						_spec_sub_t = 1.0
						_spec_t = 0.40
						sprite.play("Jump")
						sprite.stop()
						sprite.frame = 0
						Sfx.play("boss_roar", -4.0, 0.08)
					var p := clampf(1.0 - _spec_t / 0.40, 0.0, 1.0)
					sprite.scale = Vector2(lerpf(1.0, 1.24, p), lerpf(1.0, 0.76, p))
					if _spec_t <= 0.0:
						_spec_phase = 1
						_spec_t = 0.34
						_airborne = true
						_invuln_mist = true
						sprite.frame = 1
						sprite.scale = Vector2(0.84, 1.26)
						Fx.poof(main.fx_layer, global_position + Vector2(0.0, 6.0), 1.35)
						Sfx.play("whip", -4.0, 0.12)
				elif _spec_phase == 1:
					# Phase 1: Rocket skyward off the top of the camera (Jump F1)
					var t := clampf(1.0 - _spec_t / 0.34, 0.0, 1.0)
					_leap_height = t * t * 380.0
					sprite.position = Vector2(0.0, -_leap_height)
					queue_redraw()
					if _spec_t <= 0.0:
						_spec_phase = 2
						_spec_t = 0.56 if _enraged else 0.70
						_leap_height = 400.0
						sprite.position = Vector2(0.0, -_leap_height)
				elif _spec_phase == 2:
					# Phase 2: High off-camera — track player then lock target for fair dodge window
					if _spec_t > 0.18:
						global_position = global_position.lerp(pl.global_position, minf(1.0, delta * 7.5))
					queue_redraw()
					if _spec_t <= 0.0:
						_spec_phase = 3
						_spec_t = 0.22
						sprite.frame = 2
						sprite.scale = Vector2(0.86, 1.24)
						Sfx.play("dash", -4.0, 0.12)
				elif _spec_phase == 3:
					# Phase 3: Meteor dive smash down from the sky! (Jump F2 -> F3)
					var t := clampf(1.0 - _spec_t / 0.22, 0.0, 1.0)
					_leap_height = (1.0 - t * t) * 380.0
					sprite.position = Vector2(0.0, -_leap_height)
					queue_redraw()
					if _spec_t <= 0.0:
						_airborne = false
						_invuln_mist = false
						_leap_height = 0.0
						sprite.position = Vector2.ZERO
						sprite.frame = 3
						sprite.scale = Vector2(1.38, 0.66)
						queue_redraw()
						Fx.poof(main.fx_layer, global_position + Vector2(0.0, 8.0), 1.75)
						Fx.shockwave(main.fx_layer, global_position, 56.0, Color(0.35, 0.95, 0.45), 0.32)
						Sfx.play("bomb", -3.0, 0.08)
						# Heavy AoE slam hit on impact
						if global_position.distance_to(pl.global_position) <= 48.0 and pl.invuln <= 0.0:
							pl.take_damage(dmg * 1.35, global_position)
						# Radial venom splash puddles (no undodgeable expanding shockwave ring)
						var splashes := 8 if _enraged else 6
						for i in splashes:
							var sa := TAU * float(i) / float(splashes)
							_spawn_orb(global_position, Vector2.from_angle(sa) * 145.0, dmg * 0.80,
								Color(0.45, 0.95, 0.25), 6.0, 1.15, 0.0, 0, 2.5, 22.0)
						_spec_phase = 4
						_spec_t = 0.36
				else:
					# Phase 4: Crushing impact squash recovery
					var r := clampf(1.0 - _spec_t / 0.36, 0.0, 1.0)
					sprite.scale = Vector2(lerpf(1.38, 1.0, r), lerpf(0.66, 1.0, r))
					if _spec_t <= 0.0:
						sprite.scale = Vector2.ONE
						_spec_cycle += 1
						_end_special(1.35)

		"blink_slash":
			# The Reaper: fades briefly, blinks ahead of player, then lunges through.
			if _spec_phase == 0:
				_invuln_mist = true
				modulate = Color(0.7, 0.2, 0.3, 0.35)
				_spec_phase = 1
				_spec_t = 0.40
			elif _spec_phase == 1:
				if _spec_t <= 0.0:
					_invuln_mist = false
					modulate = Color(1, 1, 1)
					var ahead := pl.aim_dir if pl.aim_dir.length_squared() > 0.01 else Vector2.RIGHT
					global_position = pl.global_position + ahead * 105.0
					Fx.poof(main.fx_layer, global_position, 1.0)
					_lunge_dir = (pl.global_position - global_position).normalized()
					_spawn_telegraph(pl.global_position, 24.0, 0.32, 0.0, Color(0.95, 0.2, 0.25))
					sprite.play("Hit")
					_spec_phase = 2
					_spec_t = 0.32
			elif _spec_phase == 2:
				if _spec_t <= 0.0:
					sprite.play("Attack")
					Sfx.play("whip", -4.0)
					_spec_phase = 3
					_spec_t = 0.34
			else:
				global_position += _lunge_dir * speed * 4.2 * _slow_mult * delta
				if _spec_t <= 0.0:
					_end_special(1.1)

		"hellfire_cross":
			# Demon Lord (The Pyre / Gauntlet Finale — Very Difficult):
			#   - Even cycle: 5-6 rapid counter-rotating bullet-hell spiral pulses of 14-18
			#     fast fireballs + aimed snipe bursts so you cannot camp one safe lane!
			#   - Odd cycle:  staggered wave of 8-11 towering Pillars of Fire erupting
			#     from the ground along/around the player + a mid-wave 12-16 orb fire ring!
			if _spec_cycle % 2 == 0:
				if _spec_t <= 0.0:
					sprite.play("Attack")
					Sfx.play("shoot_fire", -3.0, 0.08)
					var n := 18 if _enraged else 14
					var spd := 210.0 if _enraged else 185.0
					var dir_sign := 1.0 if (_spec_count % 2 == 0) else -1.0
					var base := float(_spec_count) * (PI / float(n)) + dir_sign * 0.18
					for i in n:
						var a := base + TAU * float(i) / float(n)
						var orb = _spawn_orb(global_position, Vector2.from_angle(a) * spd, dmg * 0.95,
							Color(1.0, 0.32, 0.10), 7.5, 2.8)
						orb.core_color = Color(1.0, 0.95, 0.65)
					# Aimed fast snipe fan on alternating pulses to punish standing still
					if _spec_count % 2 == 1:
						var aim_a := (pl.global_position - global_position).angle()
						var fan := 5 if _enraged else 3
						for j in fan:
							var fa := aim_a + (float(j) - float(fan - 1) * 0.5) * 0.18
							var fast_orb = _spawn_orb(global_position, Vector2.from_angle(fa) * (spd + 45.0),
								dmg * 0.95, Color(1.0, 0.58, 0.12), 8.0, 2.6)
							fast_orb.core_color = Color(1.0, 0.98, 0.85)
					_spec_count += 1
					var pulses := 6 if _enraged else 5
					if _spec_count >= pulses:
						_spec_cycle += 1
						_end_special(0.65 if _enraged else 0.85)
					else:
						_spec_t = 0.24 if _enraged else 0.30
			else:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_count = 0
					_spec_t = 0.25
					sprite.play("Attack")
					Sfx.play("boss_roar", -4.0, 0.08)
				else:
					var total_pillars := 11 if _enraged else 8
					if _spec_t <= 0.0:
						var lead := pl.aim_dir * float(_spec_count % 4) * 28.0
						var jitter := Vector2.ZERO if _spec_count == 0 else Vector2(randf_range(-52.0, 52.0), randf_range(-46.0, 46.0))
						_spawn_fire_pillar(pl.global_position + lead + jitter, 0.58 if _enraged else 0.68, dmg * 1.10, 26.0)
						# Mid-wave simultaneous fireball ring to layer pressure with the fire pillars!
						if _spec_count == 3:
							Sfx.play("shoot_fire", -3.0)
							var rn := 16 if _enraged else 12
							for ri in rn:
								var ra := TAU * float(ri) / float(rn)
								var rorb = _spawn_orb(global_position, Vector2.from_angle(ra) * (195.0 if _enraged else 170.0),
									dmg * 0.90, Color(1.0, 0.36, 0.10), 7.5, 2.7)
								rorb.core_color = Color(1.0, 0.95, 0.65)
						_spec_count += 1
						if _spec_count >= total_pillars:
							_spec_cycle += 1
							_end_special(0.70 if _enraged else 0.90)
						else:
							_spec_t = 0.10 if _enraged else 0.13

		"cerberus_tri":
			# Cerberus (The Pyre Boss 1):
			#   - Gatekeeper Charge / Leap (when player is far away or on odd cycles):
			#     low-profile rush ending in a heavy paw slam + fiery shockwave ring.
			#   - Tri-Elemental Volley (even cycles): 3-head readable cadence:
			#     Head 1 = Ember arc, Head 2 = Necrotic/Void beam, Head 3 = Heavy slam!
			if _spec_phase == 0:
				# Decide combo on entry: far player triggers Gatekeeper Charge right away.
				var use_charge := (_dist > 155.0) or (_spec_cycle % 2 == 1)
				_spec_phase = 10 if use_charge else 1
				_spec_count = 0
				_spec_sub_t = 0.0
				_spec_angle = (pl.global_position - global_position).angle()
				_spec_t = 0.36 if use_charge else 0.30
				sprite.play("Attack")
				Sfx.play("boss_roar", -6.0, 0.08)
			elif _spec_phase == 1:
				# Tri-Elemental Volley: 1-2-3 head rhythm!
				if _spec_t <= 0.0:
					sprite.play("Attack")
					sprite.frame = 1
					var base_a := (pl.global_position - global_position).angle()
					sprite.flip_h = cos(base_a) < 0.0
					if _spec_count == 0:
						# Head 1: Ember Ranged Arc
						Sfx.play("shoot_fire", -3.0, 0.08)
						var fan := 6 if _enraged else 4
						for i in fan:
							var a := base_a + (float(i) - float(fan - 1) * 0.5) * 0.24
							var orb = _spawn_orb(global_position + Vector2(0, -4), Vector2.from_angle(a) * 160.0,
								dmg * 0.85, Color(1.0, 0.42, 0.10), 7.5, 2.5)
							orb.core_color = Color(1.0, 0.95, 0.65)
							if i == int(fan / 2):
								orb.trail_sheet = "demon_flames"
								orb.trail_interval = 0.22
								orb.trail_dur = 1.6
								orb.trail_r = 11.0
					elif _spec_count == 1:
						# Head 2: Necrotic / Void Beam (tight piercing stream of void bolts)
						Sfx.play("bolt", -3.0, 0.12)
						var bolts := 6 if _enraged else 5
						for i in bolts:
							var spd := 185.0 + float(i) * 20.0
							var orb = _spawn_orb(global_position, Vector2.from_angle(base_a) * spd,
								dmg * 0.82, Color(0.68, 0.24, 1.0), 6.8, 2.4)
							orb.core_color = Color(0.94, 0.82, 1.0)
					else:
						# Head 3: Heavy Slam (ground telegraph at player)
						Sfx.play("bomb", -4.0)
						Fx.poof(main.fx_layer, global_position, 1.3)
						_spawn_telegraph(pl.global_position, 32.0, 0.58 if _enraged else 0.68,
							dmg * 1.05, Color(1.0, 0.52, 0.16), 1.0, 0.0, 2.0)
					_spec_count += 1
					if _spec_count >= 3:
						_spec_cycle += 1
						_end_special(1.25)
					else:
						_spec_t = 0.44 if _enraged else 0.56
			elif _spec_phase == 10:
				# Gatekeeper Charge windup (low crouch)
				sprite.scale = Vector2(1.18, 0.82)
				_spec_angle = (pl.global_position - global_position).angle()
				sprite.flip_h = cos(_spec_angle) < 0.0
				if _spec_t <= 0.0:
					_spec_phase = 11
					_spec_t = 0.44
					sprite.scale = Vector2(1.22, 0.84)
					sprite.play("Charge" if sprite.sprite_frames.has_animation("Charge") else "Attack")
					Sfx.play("whip", -4.0, 0.10)
			else:
				# Low-profile Gatekeeper Rush -> heavy paw slam + shockwave ring!
				var spd := 315.0 if _enraged else 275.0
				global_position += Vector2.from_angle(_spec_angle) * spd * delta
				_spec_sub_t -= delta
				if _spec_sub_t <= 0.0:
					_spec_sub_t = 0.09
					Fx.poof(main.fx_layer, global_position, 0.55)
				if _spec_t <= 0.0 or global_position.distance_to(pl.global_position) < 26.0:
					sprite.scale = Vector2.ONE
					Sfx.play("bomb", -3.0)
					Fx.poof(main.fx_layer, global_position, 1.6)
					if global_position.distance_to(pl.global_position) <= 40.0 and pl.invuln <= 0.0:
						pl.take_damage(dmg * 0.95, global_position)
					_spec_cycle += 1
					_end_special(1.2)

		"buer_wheel":
			# Buer (The Pyre Boss 2):
			#   - Even cycle: Omni-Directional 72-degree Star Cartwheel bouncing off arena walls!
			#   - Odd cycle:  5-Spoke Clockwise Ember Spiral — plants & revs up (Attack F0),
			#                 loops Attack F1-F2 firing 5 rotating ember streams (matching its 5 legs),
			#                 then spins down on Attack F3.
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					if _spec_t <= 0.0:
						_spec_phase = 1
						var raw_a := (pl.global_position - global_position).angle()
						# Snap launch direction to a 72-degree star spoke (TAU / 5)!
						var star_step := TAU / 5.0
						_spec_angle = roundf(raw_a / star_step) * star_step
						_spec_t = 2.6 if _enraged else 2.2
						sprite.play("Attack")
						Sfx.play("whip", -4.0, 0.12)
				else:
					var roll_spd := 285.0 if _enraged else 240.0
					global_position += Vector2.from_angle(_spec_angle) * roll_spd * delta
					sprite.rotation += (11.5 if _enraged else 9.0) * delta
					# Bounce off arena/viewport edges in sudden 72-degree star deflections!
					var half: Vector2 = main.view_half() if main.has_method("view_half") else main.VIEW_HALF
					var ctr: Vector2 = main.view_center() if main.has_method("view_center") else pl.global_position
					var rel := global_position - ctr
					var bounced := false
					var vx := cos(_spec_angle)
					var vy := sin(_spec_angle)
					if rel.x < -half.x + 18.0 and vx < 0.0:
						vx = absf(vx)
						bounced = true
					elif rel.x > half.x - 18.0 and vx > 0.0:
						vx = -absf(vx)
						bounced = true
					if rel.y < -half.y + 18.0 and vy < 0.0:
						vy = absf(vy)
						bounced = true
					elif rel.y > half.y - 18.0 and vy > 0.0:
						vy = -absf(vy)
						bounced = true
					if bounced:
						var star_step := TAU / 5.0
						var refl := atan2(vy, vx)
						_spec_angle = roundf(refl / star_step) * star_step
						Sfx.play("hit", -5.0, 0.18)
						Fx.poof(main.fx_layer, global_position, 0.9)
					if _spec_t <= 0.0:
						_spec_cycle += 1
						_end_special(1.15)
			else:
				if _spec_phase == 0:
					# Telegraph: plant in place & rev up on Attack Frame 1 (index 0)
					if _spec_sub_t == 0.0:
						_spec_sub_t = 1.0
						_spec_t = 0.48
						_spec_angle = (pl.global_position - global_position).angle()
						sprite.play("Attack")
						sprite.stop()
						sprite.frame = 0
						Sfx.play("boss_roar", -5.0, 0.10)
					if _spec_t <= 0.0:
						_spec_phase = 1
						_spec_t = 2.8 if _enraged else 2.35
						_spec_sub_t = 0.0
				elif _spec_phase == 1:
					# Execution: loop Attack Frames 2-3 (indices 1-2) while firing 5 clockwise rotating ember streams
					sprite.frame = 1 if (int(_age * 10.0) % 2 == 0) else 2
					var spin_spd := 1.85 if _enraged else 1.45
					_spec_angle += spin_spd * delta
					_spec_sub_t -= delta
					if _spec_sub_t <= 0.0:
						_spec_sub_t = 0.13 if _enraged else 0.17
						var orb_spd := 200.0 if _enraged else 172.0
						for i in 5:
							var a := _spec_angle + TAU * float(i) / 5.0
							var spawn_p := global_position + Vector2.from_angle(a) * 14.0
							var orb = _spawn_orb(spawn_p, Vector2.from_angle(a) * orb_spd, dmg * 0.85,
								Color(1.0, 0.48, 0.12), 6.0, 2.5)
							orb.core_color = Color(1.0, 0.96, 0.72)
						Sfx.play("shoot_fire", -11.0, 0.18)
					if _spec_t <= 0.0:
						_spec_phase = 2
						_spec_t = 0.36
						sprite.frame = 3
				else:
					# Recovery: spin down on Attack Frame 4 (index 3)
					sprite.frame = 3
					if _spec_t <= 0.0:
						_spec_cycle += 1
						_end_special(1.25)

		"skull_inferno":
			# Dread Skull (Dungeon Finale): alternates between
			#   even cycle: jaw hinges wide open -> 3 aimed blazing mouth fireball volleys
			#   odd cycle:  summons a staggered wave of skeletal hands erupting from below
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					if _spec_count == 0:
						_spec_count = 1
						_spec_t = 0.42
						sprite.play("Attack")
						Sfx.play("boss_roar", -6.0, 0.08)
					queue_redraw()
					if _spec_t <= 0.0:
						_spec_phase = 1
						_spec_count = 0
						_spec_t = 0.0
						queue_redraw()
				else:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						sprite.frame = 1
						Sfx.play("shoot_fire", -3.0, 0.08)
						var mouth_pos := global_position + Vector2(0.0, 6.0)
						var base_a := (pl.global_position - mouth_pos).angle()
						var fan := 5 if _enraged else 3
						var spread := 0.22 if _enraged else 0.26
						var spd := 175.0 if _enraged else 155.0
						for i in fan:
							var a := base_a + (float(i) - float(fan - 1) * 0.5) * spread
							var orb = _spawn_orb(mouth_pos, Vector2.from_angle(a) * spd,
								dmg * 0.92, Color(1.0, 0.42, 0.10), 8.0, 2.6)
							orb.core_color = Color(1.0, 0.96, 0.72)
							if i == int(fan / 2):
								orb.trail_sheet = "demon_flames"
								orb.trail_interval = 0.22
								orb.trail_dur = 1.8
								orb.trail_r = 12.0
						_spec_count += 1
						if _spec_count >= 3:
							_spec_cycle += 1
							_end_special(1.2)
						else:
							_spec_t = 0.38 if _enraged else 0.44
			else:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_count = 0
					_spec_t = 0.35
					sprite.play("Attack")
					Sfx.play("boss_roar", -5.0, 0.06)
				else:
					var total_hands := 7 if _enraged else 5
					if _spec_t <= 0.0:
						var lead := pl.aim_dir * float(_spec_count) * 26.0
						var jitter := Vector2.ZERO if _spec_count == 0 else Vector2(randf_range(-38.0, 38.0), randf_range(-34.0, 34.0))
						_spawn_bone_hand(pl.global_position + lead + jitter, 0.62 if _enraged else 0.72, dmg * 0.95, 22.0)
						_spec_count += 1
						if _spec_count >= total_hands:
							if _enraged:
								# Enraged bonus: quick 3-fireball mouth snap-shot after summoning hands.
								sprite.play("Attack")
								sprite.frame = 2
								Sfx.play("shoot_fire", -4.0)
								var mouth_pos := global_position + Vector2(0.0, 6.0)
								var ba := (pl.global_position - mouth_pos).angle()
								for j in 3:
									var a := ba + (float(j) - 1.0) * 0.24
									var orb = _spawn_orb(mouth_pos, Vector2.from_angle(a) * 168.0,
										dmg * 0.85, Color(1.0, 0.42, 0.10), 7.5, 2.4)
									orb.core_color = Color(1.0, 0.96, 0.72)
							_spec_cycle += 1
							_end_special(1.25)
						else:
							_spec_t = 0.14 if _enraged else 0.17

		"blood_nova":
			# Vampire Lord: alternates between a 2-ring staggered crimson Blood Nova
			# (after invulnerable mist vanish) and a silent Bat flyby swarm.
			var cfg: Dictionary = DB.VAMPIRE_NOVA
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					_invuln_mist = true
					modulate = Color(0.9, 0.2, 0.35, 0.30)
					Fx.poof(main.fx_layer, global_position, 1.2)
					_spec_phase = 1
					_spec_t = 0.55 if _enraged else 0.70
				elif _spec_phase == 1:
					if _spec_t <= 0.0:
						# Arrive first with a brief visible mist wind-up so the player can react.
						global_position = pl.global_position + Vector2.from_angle(randf() * TAU) * 150.0
						modulate = Color(0.95, 0.28, 0.42, 0.65)
						Fx.poof(main.fx_layer, global_position, 1.1)
						Fx.sparkle(main.fx_layer, global_position, 1.2)
						_spec_phase = 2
						_spec_t = 0.38 if _enraged else 0.48
				elif _spec_phase == 2:
					if _spec_t <= 0.0:
						_invuln_mist = false
						modulate = Color(1, 1, 1)
						Fx.sparkle(main.fx_layer, global_position, 1.5)
						sprite.play("Attack")
						Sfx.play("boss_roar", -5.0)
						var n: int = int(cfg["orbs_enraged"]) if _enraged else int(cfg["orbs"])
						for i in n:
							var a := TAU * float(i) / float(n)
							_spawn_orb(global_position, Vector2.from_angle(a) * 115.0, dmg * 0.85,
								Color(0.95, 0.15, 0.32), 6.0, 3.4)
						_spec_count = 1
						if _spec_count >= int(cfg["rings"]):
							_spec_cycle += 1
							_end_special(1.5)
						else:
							_spec_phase = 3
							_spec_t = 0.48 if _enraged else 0.62
				else:
					if _spec_t <= 0.0:
						var n: int = int(cfg["orbs_enraged"]) if _enraged else int(cfg["orbs"])
						var half_step := PI / float(n) * float(_spec_count % 2)
						var orb_spd := 115.0 + float(_spec_count) * 15.0
						Fx.sparkle(main.fx_layer, global_position, 1.2)
						sprite.play("Attack")
						Sfx.play("shoot", -5.0, 0.08)
						for i in n:
							var a := half_step + TAU * float(i) / float(n)
							_spawn_orb(global_position, Vector2.from_angle(a) * orb_spd, dmg * 0.85,
								Color(1.0, 0.22, 0.42), 5.8, 3.4)
						_spec_count += 1
						if _spec_count >= int(cfg["rings"]):
							_spec_cycle += 1
							_end_special(1.5)
						else:
							_spec_t = 0.48 if _enraged else 0.62
			else:
				if _spec_t <= 0.0:
					sprite.play("Attack")
					Sfx.play("boss_roar", -4.0)
					Fx.poof(main.fx_layer, global_position, 1.4)
					var bat_count: int = int(cfg["bat_swarm_enraged"]) if _enraged else int(cfg["bat_swarm"])
					main.spawn_flyby_flock("Bat", bat_count)
					_spec_cycle += 1
					_end_special(1.3)

		"triple_pounce":
			# The Wendigo: chains 3 fast, telegraphed dashes (6 blistering dashes
			# when enraged) that overshoot the player so you must sidestep cleanly.
			var dash_spd := (520.0 if _enraged else 390.0) * _slow_mult
			if _spec_phase == 0:
				if _spec_sub_t < 0.5:
					var to_pl := pl.global_position - global_position
					var d := to_pl.length()
					_lunge_dir = to_pl / d if d > 0.001 else Vector2.RIGHT
					var travel := clampf(d + 75.0, 175.0, 330.0)
					_leap_target = global_position + _lunge_dir * travel
					_spec_sub_t = 1.0
					queue_redraw()
				sprite.flip_h = _lunge_dir.x < 0.0
				if _spec_t <= 0.0:
					var travel := global_position.distance_to(_leap_target)
					sprite.play("Attack")
					Sfx.play("whip", -4.0, 0.14 if _enraged else 0.08)
					Fx.poof(main.fx_layer, global_position, 0.9)
					_spec_phase = 1
					_spec_sub_t = 0.0
					_spec_t = travel / maxf(1.0, dash_spd)
					queue_redraw()
			else:
				sprite.flip_h = _lunge_dir.x < 0.0
				global_position += _lunge_dir * dash_spd * delta
				if _spec_t <= 0.0:
					_spec_count += 1
					if _spec_count >= (6 if _enraged else 3):
						_end_special(1.1 if _enraged else 1.25)
					else:
						sprite.play("Hit")
						_spec_phase = 0
						_spec_sub_t = 0.0
						_spec_t = 0.22 if _enraged else 0.32

		"ice_breath":
			# Frost Wyrm: alternates between a wide sweeping twin-stream frost breath
			# (chilling orbs + lingering frost pools) and a glacial lunge that drops
			# frost telegraphs before erupting in a frost ring + radial shards.
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						Sfx.play("freeze", -7.0)
						_spec_angle = (pl.global_position - global_position).angle()
						sprite.flip_h = cos(_spec_angle) < 0.0
						_spec_phase = 1
						_spec_t = 1.35 if _enraged else 1.20
						_spec_sub_t = 0.0
				else:
					_spec_sub_t -= delta
					if _spec_sub_t <= 0.0:
						_spec_sub_t = 0.09 if _enraged else 0.115
						var total := 14.0 if _enraged else 10.0
						var frac := clampf(float(_spec_count) / total, 0.0, 1.0)
						# Sweep from -48 deg to +48 deg and back slightly
						var sweep := sin(frac * PI * 1.15 - PI * 0.5) * 0.84
						var a := _spec_angle + sweep
						sprite.flip_h = cos(a) < 0.0
						var mouth_pos := global_position + Vector2(-14.0 if sprite.flip_h else 14.0, -9.0)
						_spec_count += 1
						var fast_orb = _spawn_orb(mouth_pos, Vector2.from_angle(a) * 225.0, dmg * 0.80,
							Color(0.55, 0.94, 1.0), 6.0, 1.9)
						fast_orb.slow_mult = 0.68
						fast_orb.slow_dur = 1.0
						var pool_orb = _spawn_orb(mouth_pos, Vector2.from_angle(a + 0.08) * 165.0, dmg * 0.75,
							Color(0.32, 0.78, 1.0), 6.5, 1.25, 0.0, 0, 2.0, 22.0)
						pool_orb.slow_mult = 0.65
						pool_orb.slow_dur = 1.2
						Sfx.play("bolt", -13.0, 0.18)
					if _spec_t <= 0.0:
						if _enraged:
							var fan_a := (pl.global_position - global_position).angle()
							for i in 5:
								var oa := fan_a + (float(i) - 2.0) * 0.22
								var orb = _spawn_orb(global_position, Vector2.from_angle(oa) * 210.0, dmg * 0.85,
									Color(0.65, 0.96, 1.0), 6.5, 2.0)
								orb.slow_mult = 0.65
								orb.slow_dur = 1.0
						_spec_cycle += 1
						_end_special(1.2)
			else:
				if _spec_phase == 0:
					_spec_angle = (pl.global_position - global_position).angle()
					_spec_phase = 1
					_spec_t = 0.38
					sprite.play("Hit")
					Sfx.play("freeze", -6.0, 0.1)
				elif _spec_phase == 1:
					if _spec_t <= 0.0:
						_spec_phase = 2
						_spec_t = 0.50
						_spec_sub_t = 0.0
						sprite.play("Attack")
						Sfx.play("dash", -5.0, 0.1)
				else:
					sprite.flip_h = cos(_spec_angle) < 0.0
					var lunge_spd := 275.0 if _enraged else 235.0
					position += Vector2.from_angle(_spec_angle) * lunge_spd * delta
					_spec_sub_t -= delta
					if _spec_sub_t <= 0.0:
						_spec_sub_t = 0.14 if _enraged else 0.17
						var h = _spawn_telegraph(global_position, 26.0, 0.72, dmg * 0.90,
							Color(0.42, 0.88, 1.0), 0.62, 1.2, 2.4)
						h.erupt_sfx = (_spec_count == 0)
						_spec_count += 1
					if _spec_t <= 0.0:
						_spawn_ring(global_position, 145.0, 155.0, dmg * 0.90, Color(0.48, 0.92, 1.0))
						var shards := 8 if _enraged else 6
						for i in shards:
							var sa := TAU * float(i) / float(shards)
							var orb = _spawn_orb(global_position, Vector2.from_angle(sa) * 190.0, dmg * 0.80,
								Color(0.60, 0.95, 1.0), 6.0, 2.0)
							orb.slow_mult = 0.65
							orb.slow_dur = 1.0
						Sfx.play("freeze", -5.0)
						_spec_cycle += 1
						_end_special(1.25)

		"glacial_barrage":
			# Ice Queen (final boss): cycles through 3 distinct cryo patterns:
			# 0) Blizzard Ring + rotating Cryo-Spiral waves
			# 1) Rapid aimed Ice Lance fan volleys + wide Glacial Shockwave
			# 2) Giant Spinning Snowflake Charge -> 360° Ice Shard Shatter
			var mode := _spec_cycle % 3
			if mode == 0:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_t = 0.42
					modulate = Color(0.78, 1.0, 1.35)
					sprite.play("Hit")
					Sfx.play("freeze", -4.0)
				elif _spec_phase == 1:
					if _spec_t <= 0.0:
						_spec_phase = 2
						_spec_count = 0
						_spec_angle = randf() * TAU
						_spec_t = 0.0
				else:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						if _spec_count == 0:
							var n := 8 if _enraged else 6
							for i in n:
								var a := TAU * float(i) / float(n)
								var pos := pl.global_position + Vector2.from_angle(a) * 85.0
								var h = _spawn_telegraph(pos, 28.0, 0.85, dmg * 0.95,
									Color(0.42, 0.90, 1.0), 0.60, 1.4, 3.0)
								h.erupt_sfx = (i == 0)
							_spawn_telegraph(pl.global_position, 28.0, 0.85, dmg * 0.95,
								Color(0.65, 0.96, 1.0), 0.60, 1.4, 3.0)
						else:
							var arms := 8 if _enraged else 6
							var rot := _spec_angle + float(_spec_count) * 0.35
							for i in arms:
								var sa := rot + TAU * float(i) / float(arms)
								var orb = _spawn_orb(global_position, Vector2.from_angle(sa) * 205.0, dmg * 0.85,
									Color(0.58, 0.95, 1.0), 6.5, 2.4)
								orb.slow_mult = 0.65
								orb.slow_dur = 1.1
							Sfx.play("bolt", -10.0, 0.15)
						_spec_count += 1
						if _spec_count >= 3:
							_spec_cycle += 1
							_end_special(1.25)
						else:
							_spec_t = 0.30 if _enraged else 0.38
			elif mode == 1:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_t = 0.38
					sprite.play("Hit")
					Sfx.play("freeze", -5.0, 0.15)
				else:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						var lead := pl.global_position + pl.aim_dir * 40.0
						var base_a := (lead - global_position).angle()
						var fan_n := 7 if _enraged else 5
						var ric := 1 if _enraged else 0
						for i in fan_n:
							var a := base_a + (float(i) - float(fan_n - 1) * 0.5) * 0.21
							var spd := 230.0 + float(i % 2) * 32.0
							var orb = _spawn_orb(global_position, Vector2.from_angle(a) * spd, dmg * 0.88,
								Color(0.50, 0.92, 1.0), 6.5, 2.3, 0.0, ric)
							orb.slow_mult = 0.65
							orb.slow_dur = 1.0
						Sfx.play("shoot", -6.0, 0.2)
						_spec_count += 1
						if _spec_count >= 3:
							_spawn_ring(global_position, 190.0, 170.0, dmg * 0.95, Color(0.45, 0.92, 1.0))
							_spec_cycle += 1
							_end_special(1.3)
						else:
							_spec_t = 0.28 if _enraged else 0.34
			else:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_t = 0.38
					modulate = Color(0.80, 0.95, 1.35)
					sprite.play("Hit")
					Sfx.play("freeze", -4.0)
				else:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						sprite.frame = 0
						var staff_pos := global_position + Vector2(-14.0 if sprite.flip_h else 14.0, -4.0)
						var h := BossHazard.new()
						main.world.add_child(h)
						var sf_spd := 285.0 if _enraged else 245.0
						var sf_shards := 16 if _enraged else 12
						h.setup_snowflake(main, staff_pos, dmg * 0.95, sf_spd, 0.42, 1.15, sf_shards, 1.65)
						Sfx.play("freeze", -5.0, 0.12)
						_spec_count += 1
						var total_flakes := 2 if _enraged else 1
						if _spec_count >= total_flakes:
							_spec_cycle += 1
							_end_special(1.35)
						else:
							_spec_t = 0.48

		"venom_lob":
			# Giant Scorpion: spits 2 rapid wide venom volleys toward predicted position leaving poison pools.
			if _spec_t <= 0.0:
				sprite.play("Attack")
				sprite.frame = 0
				Sfx.play("shoot", -5.0, 0.1)
				var lead := pl.global_position + pl.aim_dir * 45.0
				var base_a := (lead - global_position).angle() + (0.08 if _spec_count % 2 == 1 else -0.08)
				var n := 6 if _enraged else 5
				for i in n:
					var a := base_a + (float(i) - float(n - 1) * 0.5) * 0.24
					var spd := 150.0 + float(i % 2) * 24.0
					_spawn_orb(global_position, Vector2.from_angle(a) * spd, dmg * 0.85,
						Color(0.55, 0.95, 0.25), 6.5, 1.20, 0.0, 0, 3.0, 22.0)
				_spec_count += 1
				if _spec_count >= 2:
					_end_special(1.25)
				else:
					_spec_t = 0.36 if _enraged else 0.44

		"seismic_slam":
			# Sand Golem: alternates between repeated animated ground-pound tremors
			# (telegraphed impact zones all around to dodge) and throwing 2 Sandstorms
			# sweeping left and right toward the player.
			if _spec_cycle % 2 == 0:
				# Smooth squash/bounce recovery between repeated ground slams.
				sprite.scale = sprite.scale.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
				sprite.position = sprite.position.lerp(Vector2.ZERO, minf(1.0, delta * 9.0))
				if _spec_t <= 0.0:
					var slams := 4 if _enraged else 3
					sprite.play("Attack")
					sprite.frame = 0
					sprite.scale = Vector2(1.26, 0.76)
					sprite.position = Vector2(0.0, 3.0)
					Sfx.play("bomb", -5.0, 0.08)
					Fx.poof(main.fx_layer, global_position + Vector2(0.0, 8.0), 1.35)
					# Spawn telegraphed ground-strike zones around the arena + player to dodge.
					# Stagger delays & throttle per-zone FX/SFX to prevent frame spikes on eruption.
					var zones := 4 if _enraged else 3
					_spawn_telegraph(pl.global_position, 27.0, 0.80, dmg * 0.95, Color(0.88, 0.65, 0.32))
					for i in (zones - 1):
						var a := TAU * float(i) / float(zones - 1) + float(_spec_count) * 0.65 + randf_range(-0.22, 0.22)
						var center := global_position.lerp(pl.global_position, 0.45)
						var pos := center + Vector2.from_angle(a) * randf_range(54.0, 140.0)
						var h = _spawn_telegraph(pos, 27.0, 0.86 + float(i) * 0.06, dmg * 0.95, Color(0.88, 0.65, 0.32))
						h.erupt_fx = (i == 0)
						h.erupt_sfx = false
					_spec_count += 1
					if _spec_count >= slams:
						_spawn_ring(global_position, 140.0, 145.0, dmg * 1.05, Color(0.88, 0.68, 0.38))
						_spec_cycle += 1
						_end_special(1.4)
					else:
						_spec_t = 0.52 if _enraged else 0.64
			else:
				if _spec_t <= 0.0:
					sprite.play("Attack")
					sprite.frame = 0
					Sfx.play("boss_roar", -5.0)
					var base_a := (pl.global_position - global_position).angle()
					var storm_spd := 130.0 if _enraged else 115.0
					var storm_life := 4.8 if _enraged else 4.2
					for side: float in [-1.0, 1.0]:
						var a := base_a + side * 0.55
						var storm = _spawn_orb(global_position, Vector2.from_angle(a) * storm_spd, dmg * 0.90,
							Color(0.88, 0.72, 0.42), 12.0, storm_life, 0.75)
						storm.slow_mult = 0.72
						storm.slow_dur = 0.9
						storm.attach_sprite("sandstorm", 1.35)
					_spec_cycle += 1
					_end_special(1.4)

		"tomb_curse":
			# Pharaoh Lich: summons Mummies + spawns 2 staggered waves of cursed golden orbs
			# in areas around the player; orbs hover stationary briefly before launching at & following
			# the player (faster when enraged).
			if _spec_t <= 0.0:
				sprite.play("Attack")
				sprite.frame = 0
				if _spec_count == 0:
					Sfx.play("holy", -4.0)
					var m_count := 8 if _enraged else 6
					for i in m_count:
						var a := TAU * float(i) / float(m_count)
						_spawn_minion("Mummy", global_position + Vector2.from_angle(a) * 42.0)
					var orbs := 5 if _enraged else 4
					var wait := 0.50 if _enraged else 0.65
					var spd := 185.0 if _enraged else 125.0
					var hom := 3.2 if _enraged else 2.4
					var base_a := randf() * TAU
					for j in orbs:
						var a := base_a + TAU * float(j) / float(orbs) + randf_range(-0.22, 0.22)
						var spawn_pos := pl.global_position + Vector2.from_angle(a) * randf_range(95.0, 130.0)
						var h = _spawn_orb(spawn_pos, Vector2.ZERO, dmg * 0.95,
							Color(1.0, 0.82, 0.25), 8.0, 4.2 + wait, hom)
						h.wait_time = wait
						h.launch_speed = spd
					_spec_count = 1
					_spec_t = 0.55 if _enraged else 0.65
				else:
					Sfx.play("holy", -5.0, 0.12)
					var orbs2 := 5 if _enraged else 3
					var wait2 := 0.42 if _enraged else 0.55
					var spd2 := 195.0 if _enraged else 135.0
					var hom2 := 3.4 if _enraged else 2.6
					var base_a2 := randf() * TAU
					for j in orbs2:
						var a := base_a2 + TAU * float(j) / float(orbs2) + randf_range(-0.25, 0.25)
						var spawn_pos := pl.global_position + Vector2.from_angle(a) * randf_range(95.0, 135.0)
						var h = _spawn_orb(spawn_pos, Vector2.ZERO, dmg * 0.95,
							Color(1.0, 0.90, 0.35), 8.0, 4.0 + wait2, hom2)
						h.wait_time = wait2
						h.launch_speed = spd2
					_end_special(1.25)

		"prism_ricochet":
			# Crystal Wyrm: alternates between (0) 3 rapid criss-crossing prism shard
			# volleys (double-bouncing off screen edges) + prism burst telegraphs, and
			# (1) a high-speed prism dash shedding sideways ricochet shards into a
			# shockwave ring + radial shatter burst.
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					_spec_phase = 1
					_spec_t = 0.36
					modulate = Color(1.12, 0.85, 1.35)
					sprite.play("Hit")
					Sfx.play("freeze", -6.0, 0.25)
				else:
					if _spec_t <= 0.0:
						sprite.play("Attack")
						sprite.frame = 0
						var lead := pl.global_position + pl.aim_dir * 32.0
						var base_a := (lead - global_position).angle() + (0.14 if _spec_count % 2 == 1 else -0.14)
						var n := 7 if _enraged else 5
						var col := Color(0.38, 0.92, 1.0) if (_spec_count % 2 == 0) else Color(0.95, 0.35, 1.0)
						for i in n:
							var a := base_a + (float(i) - float(n - 1) * 0.5) * 0.26
							var spd := 220.0 + float(i % 2) * 28.0
							_spawn_orb(global_position, Vector2.from_angle(a) * spd, dmg * 0.85,
								col, 6.2, 3.6, 0.0, 2)
						Sfx.play("bolt", -6.0, 0.18)
						_spec_count += 1
						if _spec_count >= 3:
							var t_n := 4 if _enraged else 3
							for j in t_n:
								var ta := TAU * float(j) / float(t_n) + randf_range(-0.2, 0.2)
								var tpos := pl.global_position + Vector2.from_angle(ta) * randf_range(42.0, 88.0)
								var h = _spawn_telegraph(tpos, 26.0, 0.78, dmg * 0.95, Color(0.88, 0.42, 1.0))
								h.erupt_sfx = (j == 0)
							_spec_cycle += 1
							_end_special(1.2)
						else:
							_spec_t = 0.24 if _enraged else 0.30
			else:
				if _spec_phase == 0:
					_spec_angle = (pl.global_position - global_position).angle()
					_spec_phase = 1
					_spec_t = 0.38
					modulate = Color(1.25, 0.78, 1.35)
					sprite.play("Hit")
					Sfx.play("freeze", -5.0, 0.2)
				elif _spec_phase == 1:
					if _spec_t <= 0.0:
						_spec_phase = 2
						_spec_t = 0.46
						_spec_sub_t = 0.0
						sprite.play("Attack")
						Sfx.play("dash", -5.0, 0.12)
				else:
					var dash_spd := 305.0 if _enraged else 260.0
					position += Vector2.from_angle(_spec_angle) * dash_spd * delta
					_spec_sub_t -= delta
					if _spec_sub_t <= 0.0:
						_spec_sub_t = 0.11 if _enraged else 0.14
						var col := Color(0.40, 0.92, 1.0) if (_spec_count % 2 == 0) else Color(0.95, 0.38, 1.0)
						for side: float in [-1.0, 1.0]:
							var pa := _spec_angle + side * (PI * 0.5)
							_spawn_orb(global_position, Vector2.from_angle(pa) * 205.0, dmg * 0.80,
								col, 6.0, 3.0, 0.0, 1)
						Sfx.play("bolt", -12.0, 0.22)
						_spec_count += 1
					if _spec_t <= 0.0:
						_spawn_ring(global_position, 155.0, 165.0, dmg * 0.92, Color(0.88, 0.42, 1.0))
						var burst := 10 if _enraged else 8
						for i in burst:
							var ba := TAU * float(i) / float(burst)
							var bcol := Color(0.40, 0.94, 1.0) if (i % 2 == 0) else Color(0.95, 0.35, 1.0)
							_spawn_orb(global_position, Vector2.from_angle(ba) * 210.0, dmg * 0.85,
								bcol, 6.2, 3.2, 0.0, 1)
						Sfx.play("bomb", -6.0)
						_spec_cycle += 1
						_end_special(1.25)

		"shatter_spires":
			# Crystal Titan: alternates between (0) a screen-spanning cascading crystal spire line
			# flanked by crystal shard volleys, and (1) a 4-way X-shaped cascading crystal barrage.
			if _spec_t <= 0.0:
				sprite.play("Attack")
				sprite.frame = 0
				Sfx.play("bomb", -7.0)
				var line_dir := (pl.global_position - global_position).normalized()
				var base_a := line_dir.angle()
				if _spec_cycle % 2 == 0:
					# Extended spire line reaching ~368-414 px to the edge of the player's screen.
					var n := 9 if _enraged else 8
					for i in n:
						var pos := global_position + line_dir * float(i + 1) * 46.0
						var h = _spawn_telegraph(pos, 25.0, 0.42 + float(i) * 0.09, dmg * 0.95, Color(0.75, 0.40, 1.0))
						h.erupt_fx = (i % 2 == 0)
						h.erupt_sfx = (i % 2 == 0)
					# Flanking magenta crystal shards so the player can't trivially sidestep.
					var pairs := 3 if _enraged else 2
					for p_idx in pairs:
						var offset := 0.30 + float(p_idx) * 0.28
						for side: float in [-1.0, 1.0]:
							_spawn_orb(global_position, Vector2.from_angle(base_a + side * offset) * 168.0,
								dmg * 0.85, Color(0.88, 0.45, 1.0), 6.0, 2.8)
				else:
					# 4-way cross/X crystal cascade spanning ~320-384 px in all 4 directions.
					var arm_len := 6 if _enraged else 5
					for arm in 4:
						var arm_dir := Vector2.from_angle(base_a + float(arm) * (PI * 0.5))
						for i in arm_len:
							var pos := global_position + arm_dir * float(i + 1) * 64.0
							var h = _spawn_telegraph(pos, 25.0, 0.45 + float(i) * 0.11, dmg * 0.95, Color(0.80, 0.42, 1.0))
							h.erupt_fx = (i % 2 == 0 and arm % 2 == 0)
							h.erupt_sfx = (arm == 0 and i % 2 == 0)
					if _enraged:
						_spawn_ring(global_position, 155.0, 165.0, dmg * 0.95, Color(0.80, 0.42, 1.0))
				_spec_cycle += 1
				_end_special(1.25)

		"shell_spin":
			# Crystal Crab alternates two stationary/jump attacks (no spinning):
			#   even cycle: crouches stationary and fires alternating cyan/magenta crystal volleys.
			#   odd cycle: jumps up and down repeatedly, dropping crystals from the top onto telegraphs.
			if _spec_cycle % 2 == 0:
				if _spec_phase == 0:
					var pulse := 1.0 + 0.10 * sin(_spec_t * 28.0)
					sprite.scale = Vector2(pulse, 2.0 - pulse)
					modulate = Color(1.25, 1.10, 1.40)
					queue_redraw()
					if _spec_t <= 0.0:
						sprite.play("Attack")
						sprite.stop()
						sprite.frame = 1
						sprite.rotation = 0.0
						sprite.scale = Vector2(1.06, 0.92)
						modulate = Color(1.15, 1.08, 1.25)
						Sfx.play("boss_roar", -5.0)
						Fx.poof(main.fx_layer, global_position, 1.3)
						var burst_n := 8 if _enraged else 6
						for b in burst_n:
							var ba := _spec_angle + TAU * float(b) / float(burst_n)
							_spawn_orb(global_position, Vector2.from_angle(ba) * 155.0, dmg * 0.80,
								Color(0.90, 0.45, 1.0), 6.0, 2.5)
						_spec_phase = 1
						_spec_t = 2.7 if _enraged else 2.5
						_spec_sub_t = 0.0
						_spec_count = 0
				else:
					sprite.animation = "Attack"
					sprite.frame = 1
					sprite.rotation = 0.0
					var crouch_y := 0.90 + 0.04 * sin(_spec_t * 14.0)
					sprite.scale = Vector2(1.08, crouch_y)
					queue_redraw()
					_spec_sub_t -= delta
					if _spec_sub_t <= 0.0:
						_spec_sub_t = 0.16 if _enraged else 0.21
						_spec_angle += 0.52
						_spec_count += 1
						var arms := 4 if _enraged else 3
						var spd := 175.0 if _enraged else 160.0
						var col := Color(0.45, 0.95, 0.95) if (_spec_count % 2 == 0) else Color(0.90, 0.45, 1.0)
						for k in arms:
							var a := _spec_angle + TAU * float(k) / float(arms)
							_spawn_orb(global_position, Vector2.from_angle(a) * spd, dmg * 0.80, col, 6.0, 2.7)
						Sfx.play("shoot", -12.0, 0.2)
					if _spec_t <= 0.0:
						if _enraged:
							Fx.poof(main.fx_layer, global_position, 1.2)
							for b in 8:
								var ba := _spec_angle + TAU * float(b) / 8.0
								_spawn_orb(global_position, Vector2.from_angle(ba) * 170.0, dmg * 0.85,
									Color(0.45, 0.95, 0.95), 6.5, 2.6)
						_spec_cycle += 1
						_end_special(1.35)
			else:
				if _spec_phase == 0:
					sprite.animation = "Jump"
					sprite.stop()
					sprite.frame = 0
					sprite.rotation = 0.0
					sprite.scale = Vector2(1.08, 0.90)
					modulate = Color(1.20, 1.12, 1.35)
					queue_redraw()
					if _spec_t <= 0.0:
						_spec_phase = 1
						_spec_t = 0.68
						_spec_sub_t = 0.0
						_spec_count = 0
						_airborne = true
						Sfx.play("boss_roar", -6.0, 0.15)
				else:
					var jump_dur := 0.68
					var p := clampf(1.0 - _spec_t / jump_dur, 0.0, 1.0)
					_airborne = true
					_leap_height = 4.0 * p * (1.0 - p) * 56.0
					sprite.position = Vector2(0.0, -_leap_height)
					sprite.animation = "Jump"
					sprite.stop()
					sprite.frame = 1 if p < 0.25 else (2 if p < 0.78 else 3)
					sprite.scale = Vector2(0.94, 1.08) if p < 0.75 else Vector2(1.10, 0.88)
					queue_redraw()
					if _spec_sub_t == 0.0 and p >= 0.45:
						_spec_sub_t = 1.0
						var drops := 6 if _enraged else 4
						for d in drops:
							var off := Vector2.ZERO if d == 0 else Vector2(randf_range(-115.0, 115.0), randf_range(-75.0, 75.0))
							var drop_pos: Vector2 = pl.global_position + off
							var delay := 0.65
							_spawn_telegraph(drop_pos, 22.0, delay, dmg * 0.90, Color(0.45, 0.95, 0.95))
							_spawn_orb(drop_pos + Vector2(0.0, -210.0), Vector2(0.0, 210.0 / delay),
								dmg * 0.85, Color(0.90, 0.45, 1.0), 6.0, delay)
						Sfx.play("shoot", -10.0, 0.15)
					if _spec_t <= 0.0:
						Fx.poof(main.fx_layer, global_position, 1.1)
						_spec_count += 1
						var total_jumps := 4 if _enraged else 3
						if _spec_count < total_jumps:
							_spec_t = jump_dur
							_spec_sub_t = 0.0
							Sfx.play("boss_roar", -8.0, 0.2)
						else:
							_airborne = false
							_leap_height = 0.0
							sprite.position = Vector2.ZERO
							_spec_cycle += 1
							_end_special(1.35)

		_:
			_end_special(1.0)


# ---------------------------------------------------------------------------
# Hazard & summon helpers
# ---------------------------------------------------------------------------
func _spawn_orb(pos: Vector2, vel: Vector2, p_dmg: float, col: Color,
		r := 6.0, life := 3.0, homing := 0.0, ricochet := 0,
		zone_dur := 0.0, zone_r := 22.0):
	var h = BossHazardScript.new()
	main.world.add_child(h)
	h.setup_orb(main, pos, vel, p_dmg, col, r, life, homing, ricochet, zone_dur, zone_r)
	return h


func _spawn_telegraph(pos: Vector2, r: float, delay: float, p_dmg: float, col: Color,
		slow_m := 1.0, slow_d := 0.0, zone_dur := 0.0):
	var h = BossHazardScript.new()
	main.world.add_child(h)
	h.setup_telegraph(main, pos, r, delay, p_dmg, col, slow_m, slow_d, zone_dur)
	return h


func _spawn_ring(pos: Vector2, max_r: float, spd: float, p_dmg: float, col: Color) -> void:
	var h = BossHazardScript.new()
	main.world.add_child(h)
	h.setup_ring(main, pos, max_r, spd, p_dmg, col)


func _spawn_bone_hand(pos: Vector2, delay: float, p_dmg: float, r := 22.0):
	var h = BossHazardScript.new()
	main.world.add_child(h)
	h.setup_bone_hand(main, pos, delay, p_dmg, r)
	return h


func _spawn_fire_pillar(pos: Vector2, delay: float, p_dmg: float, r := 26.0):
	var h = BossHazardScript.new()
	main.world.add_child(h)
	h.setup_fire_pillar(main, pos, delay, p_dmg, r)
	return h


func _spawn_minion(enemy_id: String, pos: Vector2) -> void:
	if main == null or main.enemies.size() >= DB.MAX_ENEMIES:
		return
	main.spawn_enemy(enemy_id, pos, false, 0.35, main.current_section_scale())


# ---------------------------------------------------------------------------
# Boss Enrage — Trigger + Unique 3-Phase In-World VFX (no top banner)
# ---------------------------------------------------------------------------

## Debug helper: force-enrage the boss (or replay the VFX if already enraged without double-stacking stats).
func force_enrage() -> void:
	if dying:
		return
	if not _enraged:
		_trigger_enrage()
	else:
		_start_enrage_vfx()


func _trigger_enrage() -> void:
	_enraged = true
	speed *= 1.6
	dmg *= 1.3
	_start_enrage_vfx()


func _start_enrage_vfx() -> void:
	_enrage_vfx_t = 0.0
	_enrage_ember_cd = 0.0
	_enrage_draw_cd = 0.0
	_enrage_rays.clear()
	var ray_count := 12
	for i in ray_count:
		var ang := (TAU * float(i) / float(ray_count)) + randf_range(-0.10, 0.10)
		_enrage_rays.append({
			"dir": Vector2.from_angle(ang),
			"len": randf_range(20.0, 32.0),
			"hot": (i % 2 == 0),
		})
	for i in 8:
		var a := randf() * TAU
		_enrage_embers.append({
			"pos": Vector2.from_angle(a) * randf_range(4.0, 12.0),
			"vel": Vector2(randf_range(-22.0, 22.0), randf_range(-48.0, -18.0)),
			"t": 0.0,
			"life": randf_range(0.40, 0.78),
			"sz": 2.0,
		})
	Sfx.play("boss_roar", -2.0, 0.06)
	queue_redraw()


func _tick_enrage_vfx(delta: float) -> void:
	if not _enraged and _enrage_vfx_t < 0.0:
		return
	if _enrage_vfx_t >= 0.0:
		_enrage_vfx_t += delta
		if sprite != null:
			if _enrage_vfx_t < 0.12:
				sprite.modulate = Color(2.4, 0.30, 0.30)
				sprite.scale = Vector2(1.06, 0.92)
			elif _enrage_vfx_t < 0.28:
				sprite.modulate = Color(3.0, 3.0, 3.0)
				var pop := lerpf(1.18, 1.04, (_enrage_vfx_t - 0.12) / 0.16)
				sprite.scale = Vector2(pop, pop)
			elif _enrage_vfx_t < 0.48:
				var u := (_enrage_vfx_t - 0.28) / 0.20
				sprite.modulate = Color(lerpf(2.2, 1.15, u), lerpf(0.35, 0.78, u), lerpf(0.35, 0.78, u))
				sprite.scale = Vector2.ONE * lerpf(1.04, 1.0, u)
			else:
				sprite.scale = Vector2.ONE
		if _enrage_vfx_t >= 0.56:
			_enrage_vfx_t = -1.0
			_enrage_rays.clear()
			if sprite != null:
				sprite.scale = Vector2.ONE
	elif _enraged and sprite != null and not _invuln_mist:
		var pulse := 0.5 + 0.5 * sin(_age * 7.5)
		sprite.modulate = Color(1.0 + 0.22 * pulse, 0.80 - 0.08 * pulse, 0.80 - 0.08 * pulse)

	if _enraged:
		_enrage_ember_cd -= delta
		if _enrage_ember_cd <= 0.0 and _enrage_embers.size() < 6:
			_enrage_ember_cd = randf_range(0.18, 0.30)
			_enrage_embers.append({
				"pos": Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 6.0)),
				"vel": Vector2(randf_range(-8.0, 8.0), randf_range(-24.0, -14.0)),
				"t": 0.0,
				"life": randf_range(0.40, 0.65),
				"sz": 2.0,
			})
		for i in range(_enrage_embers.size() - 1, -1, -1):
			var em: Dictionary = _enrage_embers[i]
			em["t"] = float(em["t"]) + delta
			em["pos"] = em["pos"] + em["vel"] * delta
			if float(em["t"]) >= float(em["life"]):
				_enrage_embers.remove_at(i)

	if _enrage_vfx_t >= 0.0:
		queue_redraw()
	elif not _enrage_embers.is_empty():
		_enrage_draw_cd -= delta
		if _enrage_draw_cd <= 0.0:
			_enrage_draw_cd = 0.033
			queue_redraw()


func _draw_enrage_vfx() -> void:
	if not _enraged and _enrage_vfx_t < 0.0:
		return

	# Rising pixel ember sparks (snapped to 2px grid to match pixel-art style).
	for em in _enrage_embers:
		var lt := clampf(float(em["t"]) / maxf(0.01, float(em["life"])), 0.0, 1.0)
		var a := (1.0 - lt) * 0.90
		var p: Vector2 = em["pos"]
		var px := roundf(p.x / 2.0) * 2.0
		var py := roundf(p.y / 2.0) * 2.0
		var sz := 2.0 if lt < 0.6 else 1.0
		draw_rect(Rect2(px, py, sz, sz), Color(1.0, lerpf(0.75, 0.18, lt), 0.12, a))

	if _enrage_vfx_t < 0.0:
		return

	var t := _enrage_vfx_t
	var px_sz := 2.0

	# Phase A (0.00 - 0.12s): Contracting pixelated crimson pressure ring.
	if t < 0.12:
		var p := t / 0.12
		var r := lerpf(26.0, 14.0, p)
		var steps := 16
		var col := Color(1.0, 0.18, 0.18, 0.85)
		for i in steps:
			var pt := Vector2.from_angle(TAU * float(i) / float(steps)) * r
			draw_rect(Rect2(roundf(pt.x / px_sz) * px_sz, roundf(pt.y / px_sz) * px_sz, px_sz, px_sz), col)

	# Phase B (0.12 - 0.56s): Expanding pixelated crimson/orange spike ring.
	if t >= 0.12 and t <= 0.56:
		var p := (t - 0.12) / 0.44
		var ease_out := 1.0 - pow(1.0 - p, 2.5)
		var alpha := (1.0 - p)
		var ring_r := lerpf(10.0, 38.0, ease_out)
		var ring_col := Color(1.0, 0.24, 0.20, 0.90 * alpha)
		var ring_steps := 20
		for i in ring_steps:
			var pt := Vector2.from_angle(TAU * float(i) / float(ring_steps)) * ring_r
			draw_rect(Rect2(roundf(pt.x / px_sz) * px_sz, roundf(pt.y / px_sz) * px_sz, px_sz, px_sz), ring_col)
		# Pixel-stepped radial spikes fanning outward from the ring
		for ray in _enrage_rays:
			var dir: Vector2 = ray["dir"]
			var hot: bool = bool(ray["hot"])
			var r0 := ring_r - 2.0
			var spike_len := float(ray["len"]) * (0.55 + 0.45 * ease_out) * (1.0 - 0.45 * p)
			var segs := maxi(2, int(spike_len / 3.0))
			for s_i in segs:
				var f := float(s_i) / float(segs)
				var pt := dir * (r0 + spike_len * f)
				var bsz := (3.0 if (f < 0.35 and p < 0.55) else 2.0)
				var col := Color(1.0, lerpf(0.85, 0.24, f), lerpf(0.45, 0.12, f), 0.92 * alpha) if hot else Color(0.95, 0.14, 0.16, 0.85 * alpha)
				draw_rect(Rect2(roundf(pt.x / px_sz) * px_sz, roundf(pt.y / px_sz) * px_sz, bsz, bsz), col)
