class_name Projectile
extends Node2D
## Pooled projectile with several behaviors driven by the weapon system:
## linear, lob (axe), flask (holy water delivery), homing (bolt),
## boomerang (out-and-back), strike (lightning visual).

var vel := Vector2.ZERO
var damage := 10.0
var pierce := 1
var knockback := 60.0
var lifetime := 1.5
var behavior := "linear"
var spin := 0.0
var gravity := 0.0
var explode_radius := 0.0
var rehit := -1.0        # >= 0: can hit the same enemy again after this many seconds
var homing_speed := 0.0
var ricochet := false    # bounce off the arena edges instead of expiring
var ricochet_bounces := 0
var ricochet_overcharge := false
var ricochet_split := false
var ricochet_seek := false
var _ricochet_hits := 0
var base_hit_radius := 0.0
var lifesteal := 0.0
var lifesteal_cap := 2.5
var _lifesteal_healed := 0.0
var arrow_rain := false
var _arrow_rain_done := false
var trail := false       # leaves burning ground behind as it travels
var ignite := false      # applies Fire Core burn + corpse explosion on kill
var weapon: Node = null  # owning weapon (for lifesteal flags etc.)
var weapon_id := ""      # owning weapon id for damage tracking
var main: Node = null
var sprite: AnimatedSprite2D
var _bolt_trail: AnimatedSprite2D = null
var _rico_trail: Line2D = null
var _rico_max_pts := 9

var _hits := {}          # instance_id -> time when re-hit is allowed
var _hit_buf: Array = [] # reusable grid-query buffer (no per-frame garbage)
var _boom_buf: Array = []
var _near_buf: Array = []
var _pierce_left := 1
var _flight_t := 0.0
var _retarget_t := 0.0
var _boomerang_phase := 0  # 0 out, 1 return
var _trail_t := 0.0
var _dead := false


func setup_proj(p_main: Node, sheet_key: String, pos: Vector2) -> void:
	main = p_main
	position = pos
	vel = Vector2.ZERO
	_hits.clear()
	_pierce_left = 1
	_flight_t = 0.0
	_retarget_t = 0.0
	_boomerang_phase = 0
	_dead = false
	damage = 10.0
	pierce = 1
	knockback = 60.0
	lifetime = 1.5
	behavior = "linear"
	spin = 0.0
	gravity = 0.0
	explode_radius = 0.0
	rehit = -1.0
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color(1, 1, 1)
	z_index = 5
	# Projectiles are pooled and reused across weapons, so every per-weapon
	# mechanic flag has to be cleared here. Without this a recycled projectile
	# kept the previous weapon's behaviour (a knife's ricochet on a fireball,
	# a stale `weapon` reading another weapon's stats, ...).
	ricochet = false
	ricochet_bounces = 0
	ricochet_overcharge = false
	ricochet_split = false
	ricochet_seek = false
	_ricochet_hits = 0
	base_hit_radius = 0.0
	lifesteal = 0.0
	lifesteal_cap = 2.5
	_lifesteal_healed = 0.0
	arrow_rain = false
	ignite = false
	_arrow_rain_done = false
	trail = false
	weapon = null
	weapon_id = ""
	if sprite == null:
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	sprite.sprite_frames = SpriteLib.strip_frames(sheet_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	sprite.play("fx")
	sprite.frame = 0
	sprite.rotation = 0.0
	if sheet_key == "fireball":
		sprite.scale = Vector2(0.42, 0.42)
		sprite.offset = Vector2(-22, 0)
	else:
		sprite.scale = Vector2.ONE
		sprite.offset = Vector2.ZERO
	if sheet_key == "bolt" or sheet_key == "bolt_evo":
		if _bolt_trail == null:
			_bolt_trail = AnimatedSprite2D.new()
			_bolt_trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_bolt_trail.z_index = -1
			add_child(_bolt_trail)
		if sheet_key == "bolt_evo":
			_bolt_trail.sprite_frames = SpriteLib.strip_frames(
				"bolt_trail_evo",
				"res://assets/sprites/Weapons/Projectiles/Proj_Magic_Bolt_Trail_Evo.png",
				20, 16, 4, 16.0, true
			)
			_bolt_trail.position = Vector2(-11.0, 0.0)
		else:
			_bolt_trail.sprite_frames = SpriteLib.strip_frames(
				"bolt_trail",
				"res://assets/sprites/Weapons/Projectiles/Proj_Magic_Bolt_Trail.png",
				16, 16, 4, 12.0, true
			)
			_bolt_trail.position = Vector2(-7.5, 0.0)
		_bolt_trail.visible = true
		_bolt_trail.play("fx")
		_bolt_trail.frame = 0
	elif _bolt_trail != null:
		_bolt_trail.visible = false
	if sheet_key == "runestone" or sheet_key == "runestone_evo":
		var is_evo_r := sheet_key == "runestone_evo"
		if _rico_trail == null:
			_rico_trail = Line2D.new()
			_rico_trail.top_level = true
			_rico_trail.z_index = 4
			_rico_trail.joint_mode = Line2D.LINE_JOINT_SHARP
			_rico_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
			_rico_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
			var wc := Curve.new()
			wc.add_point(Vector2(0.0, 0.1))
			wc.add_point(Vector2(1.0, 1.0))
			_rico_trail.width_curve = wc
			add_child(_rico_trail)
		_rico_max_pts = 14 if is_evo_r else 7
		_rico_trail.width = 7.5 if is_evo_r else 3.0
		var grad := Gradient.new()
		if is_evo_r:
			grad.set_color(0, Color(0.40, 0.96, 1.0, 0.0))
			grad.add_point(0.55, Color(0.95, 0.36, 0.94, 0.65))
			grad.set_color(grad.get_point_count() - 1, Color(0.75, 1.0, 1.0, 0.95))
		else:
			grad.set_color(0, Color(0.28, 0.58, 0.72, 0.0))
			grad.set_color(1, Color(0.45, 0.96, 1.0, 0.85))
		_rico_trail.gradient = grad
		_rico_trail.clear_points()
		_rico_trail.add_point(global_position)
		_rico_trail.visible = true
	elif _rico_trail != null:
		_rico_trail.visible = false
		_rico_trail.clear_points()


func _physics_process(delta: float) -> void:
	if _dead or main == null:
		return
	# Flasks land on their own clock: check against the full airtime BEFORE the
	# shared countdown subtracts this frame. Comparing against the already
	# decremented lifetime made the flask burst at the apex (~half its arc) and
	# dropped the pool mid-air, short of the aimed spot.
	if behavior == "flask":
		_flight_t += delta
		if _flight_t >= lifetime:
			_land_flask()
			return
	lifetime -= delta
	if lifetime <= 0.0:
		_expire()
		return
	match behavior:
		"linear":
			position += vel * delta
			if spin != 0.0:
				rotation += spin * delta
			if ricochet:
				_bounce_edges()
			if trail:
				_trail_t -= delta
				if _trail_t <= 0.0:
					_trail_t = 0.18
					_drop_trail()
		"ricochet":
			position += vel * delta
			_bounce_edges()
			if _rico_trail != null:
				_rico_trail.add_point(global_position)
				while _rico_trail.get_point_count() > _rico_max_pts:
					_rico_trail.remove_point(0)
		"lob":
			vel.y += gravity * delta
			position += vel * delta
			rotation += spin * delta
		"flask":
			vel.y += gravity * delta
			position += vel * delta
			rotation += spin * delta
		"homing":
			# Ease-in slow out of the staff, then smoothly accelerate to cruising speed.
			_flight_t += delta
			var t := clampf(_flight_t / 0.36, 0.0, 1.0)
			var ease_v := t * t * (3.0 - 2.0 * t)
			var cur_spd := lerpf(homing_speed * 0.18, homing_speed * 1.05, ease_v)
			_retarget_t -= delta
			if _retarget_t <= 0.0:
				_retarget_t = 0.14
				var target: Node2D = main.grid.nearest_into(global_position, 520.0, _near_buf)
				if target != null:
					var desired := (target.global_position - global_position).normalized()
					var cur_dir := vel.normalized() if vel.length_squared() > 0.001 else desired
					vel = cur_dir.lerp(desired, 0.22).normalized() * cur_spd
					rotation = vel.angle()
			if vel.length_squared() > 0.001:
				vel = vel.normalized() * cur_spd
			position += vel * delta
		"boomerang":
			if _boomerang_phase == 0:
				vel = vel.move_toward(Vector2.ZERO, 720.0 * delta)
				if vel.length() < 20.0:
					_boomerang_phase = 1
			else:
				var pl := G.player
				if pl == null:
					_expire()
					return
				vel = vel.move_toward((pl.global_position - global_position).normalized() * 560.0, 1750.0 * delta)
				if global_position.distance_to(pl.global_position) < 22.0:
					_expire()
					return
			position += vel * delta
			rotation += 11.5 * delta
		"strike":
			pass  # static visual, damage applied on spawn
	_check_hits()


## Ricochet (Knife Lv5+ / Blade Storm): reflect off the visible screen bounds
## centered on the player so blades stay in view anywhere in the scrolling world.
func _bounce_edges() -> void:
	var half: Vector2 = main.VIEW_HALF
	var center: Vector2 = main.player.global_position if (main != null and main.player != null) else Vector2.ZERO
	var p := position
	var min_x := center.x - half.x
	var max_x := center.x + half.x
	var min_y := center.y - half.y
	var max_y := center.y + half.y
	if p.x < min_x:
		p.x = min_x
		vel.x = absf(vel.x)
	elif p.x > max_x:
		p.x = max_x
		vel.x = -absf(vel.x)
	if p.y < min_y:
		p.y = min_y
		vel.y = absf(vel.y)
	elif p.y > max_y:
		p.y = max_y
		vel.y = -absf(vel.y)
	if p != position:
		position = p
		rotation = vel.angle()


func _check_hits() -> void:
	# Flasks are pure delivery: the GroundPool they spawn does the damage, so a
	# mid-flight graze must not consume the flask before it lands (it would
	# leave no pool behind).
	if behavior == "strike" or behavior == "flask":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var radius := 8.0
	if base_hit_radius > 0.0:
		radius = base_hit_radius
	else:
		match behavior:
			"lob": radius = 9.0
			"boomerang": radius = 10.0
			"homing": radius = 7.0
			"ricochet": radius = 9.0 * scale.x
			_: radius = 6.0
	var found: Array = _hit_buf
	found.clear()
	# Projectiles scale their hit radius with the owning weapon's area, so
	# area upgrades (Boomerang Lv6, Axe Lv8, Fireball Lv7) actually widen them.
	if weapon != null and is_instance_valid(weapon):
		radius *= float(weapon.stats.get("area", 1.0)) * float(G.stats.get("area", 1.0))
	main.grid.query_circle(global_position, radius, found)
	main.hit_breakables_circle(global_position, radius, damage)
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		var eid: int = e.get_instance_id()
		if _hits.has(eid) and float(_hits[eid]) > now:
			continue
		_hits[eid] = now + rehit if rehit >= 0.0 else 1e9
		if ignite and e.has_method("apply_status"):
			e.apply_status("fire", damage, weapon_id)
		var dealt := Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id)
		if lifesteal > 0.0 and dealt > 0.0 and _lifesteal_healed < lifesteal_cap and G.player != null and G.player.alive:
			var gain := minf(dealt * lifesteal, lifesteal_cap - _lifesteal_healed)
			_lifesteal_healed += gain
			G.player.heal(gain, false)
		Sfx.play("hit", -14.0, 0.15)
		if arrow_rain and not _arrow_rain_done:
			_arrow_rain_done = true
			_spawn_arrow_rain(e.global_position)
		if behavior == "ricochet":
			_ricochet_hits += 1
			if ricochet_bounces > 0:
				ricochet_bounces -= 1
				damage *= 1.08
				if ricochet_split and (_ricochet_hits % 3 == 0):
					_spawn_prism_shard(e.global_position, eid)
				_redirect_ricochet(e.global_position, eid)
				return
			if ricochet_overcharge:
				explode_radius = 48.0
				_explode()
				return
			_expire()
			return
		if behavior == "homing" and weapon != null and is_instance_valid(weapon) \
				and int(weapon.stats.get("split", 0)) > 0:
			_split_shards(e.global_position)
		if explode_radius > 0.0:
			_explode()
			return
		if rehit < 0.0:
			_pierce_left -= 1
			if _pierce_left <= 0:
				_expire()
				return


## Arrow Storm evo: first hit drops 3 falling energy arrows around the impact spot.
func _spawn_arrow_rain(impact_pos: Vector2) -> void:
	if main == null:
		return
	var dmg_sub := damage * 0.55
	for i in 3:
		var ox := (float(i) - 1.0) * 18.0 + randf_range(-6.0, 6.0)
		var spawn_pos := impact_pos + Vector2(ox, -110.0 - randf_range(0.0, 26.0))
		var s: Projectile = main.acquire_proj()
		main.projectiles.add_child(s)
		s.setup_proj(main, "bow_evo", spawn_pos)
		s.behavior = "linear"
		s.vel = Vector2(0.0, 460.0)
		s.rotation = PI * 0.5
		s.damage = dmg_sub
		s.pierce = 1
		s._pierce_left = 1
		s.lifetime = 0.42
		s.knockback = knockback * 0.35
		s.scale = Vector2.ONE * 0.90
		s.arrow_rain = false
		s.weapon = null
		s.weapon_id = weapon_id


## Runestone / Prism Shatter: evolved shards seek nearest un-hit enemy within
## range; base Runestones bounce off in a random direction after hitting.
func _redirect_ricochet(from_pos: Vector2, skip_eid: int) -> void:
	var spd := maxf(220.0, vel.length())
	if ricochet_seek:
		_near_buf.clear()
		main.grid.query_circle(from_pos, 260.0, _near_buf)
		var best: Node2D = null
		var best_d2 := INF
		for c in _near_buf:
			if c == null or not is_instance_valid(c) or not c.alive:
				continue
			var cid: int = c.get_instance_id()
			if cid == skip_eid or _hits.has(cid):
				continue
			var d2 := from_pos.distance_squared_to(c.global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = c
		if best != null:
			vel = (best.global_position - from_pos).normalized() * spd
			return
	vel = Vector2.from_angle(randf() * TAU) * spd


## Prism Shatter evo: spawns a small mini bouncing shard that cannot split again.
func _spawn_prism_shard(from_pos: Vector2, skip_eid: int) -> void:
	var dir := vel.normalized().rotated(randf_range(0.6, 1.3) * (1.0 if randi() % 2 == 0 else -1.0))
	var s: Projectile = main.acquire_proj()
	main.projectiles.add_child(s)
	s.setup_proj(main, "runestone_evo", from_pos)
	s.behavior = "ricochet"
	s.vel = dir * maxf(280.0, vel.length() * 1.05)
	s.damage = damage * 0.55
	s.ricochet = true
	s.ricochet_bounces = 2
	s.ricochet_overcharge = false
	s.ricochet_split = false
	s.ricochet_seek = true
	s.lifetime = 1.6
	s.knockback = knockback * 0.45
	s.scale = Vector2.ONE * 0.65
	s._hits[skip_eid] = 1e9
	s.weapon = null
	s.weapon_id = weapon_id


## Split Bolt (Magic Bolt Lv5): on the first hit the bolt breaks into two
## smaller seeking shards that pick their own targets.
func _split_shards(from_pos: Vector2) -> void:
	var dmg := damage * 0.45
	for i in 2:
		var dir := vel.normalized().rotated(deg_to_rad(70.0) * (1.0 if i == 0 else -1.0))
		var s: Projectile = main.acquire_proj()
		main.projectiles.add_child(s)
		s.setup_proj(main, "bolt", from_pos)
		s.behavior = "homing"
		s.vel = dir * 260.0
		s.homing_speed = 260.0
		s.damage = dmg
		s.pierce = 1
		s._pierce_left = 1
		s.lifetime = 0.9
		s.knockback = knockback * 0.4
		s.rotation = dir.angle()
		s.scale = Vector2.ONE * 0.7
		# Shards do not split again.
		s.weapon = null
		s.weapon_id = weapon_id


## Burning Trail (Fireball Lv4): short-lived fire patches along the flight
## path, so the bolt denies ground as well as piercing.
func _drop_trail() -> void:
	if main == null or weapon == null or not is_instance_valid(weapon):
		return
	var st: Dictionary = weapon.stats
	var is_evo: bool = weapon.is_evolved
	var pool := GroundPool.new()
	main.world.add_child(pool)
	pool.weapon_id = weapon_id
	pool.setup(main, global_position, 24.0 if is_evo else 18.0, float(st["damage"]) * 0.35, 0.25,
			(0.90 if is_evo else 0.45) * float(G.stats.get("duration", 1.0)), 0.0, 0.0, 0.0, 0.0, "demon_flames")


func _explode() -> void:
	if main == null:
		return
	Fx.explosion(main.fx_layer, global_position, maxf(1.0, explode_radius / 40.0))
	Sfx.play("bomb", -8.0)
	_boom_buf.clear()
	main.grid.query_circle(global_position, explode_radius, _boom_buf)
	for e in _boom_buf:
		if e != null and is_instance_valid(e) and e.alive:
			if ignite and e.has_method("apply_status"):
				e.apply_status("fire", damage, weapon_id)
			Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id)
	_release()


func _land_flask() -> void:
	if main != null and weapon != null:
		main.spawn_pool(global_position, weapon.id, weapon.stats, weapon.lvl, weapon.is_evolved)
	Fx.poof(main.fx_layer if main != null else null, global_position, 0.8)
	_release()


func _expire() -> void:
	if explode_radius > 0.0:
		_explode()
		return
	_release()


func _release() -> void:
	if _dead:
		return
	_dead = true
	if _rico_trail != null:
		_rico_trail.visible = false
		_rico_trail.clear_points()
	if main != null:
		main.release_proj(self)
