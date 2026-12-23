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
var lob_return := false  # lobbed weapon arcs back to the player after the apex
var trail := false       # leaves burning ground behind as it travels
var weapon: Node = null  # owning weapon (for lifesteal flags etc.)
var weapon_id := ""      # owning weapon id for damage tracking
var main: Node = null
var sprite: AnimatedSprite2D
var _bolt_trail: AnimatedSprite2D = null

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
	lob_return = false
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
	if sheet_key == "bolt":
		if _bolt_trail == null:
			_bolt_trail = AnimatedSprite2D.new()
			_bolt_trail.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_bolt_trail.z_index = -1
			add_child(_bolt_trail)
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
		"lob":
			vel.y += gravity * delta
			position += vel * delta
			rotation += spin * delta
			# Boomerang Return (Axe Lv5): once the arc peaks, steer home for a
			# second hit on the way back.
			if lob_return and vel.y > -60.0:
				var pl := G.player
				if pl != null and pl.alive:
					vel = vel.move_toward((pl.global_position - global_position).normalized() * 360.0, 1800.0 * delta)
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
	match behavior:
		"lob": radius = 9.0
		"boomerang": radius = 10.0
		"homing": radius = 7.0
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
		Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id)
		Sfx.play("hit", -14.0, 0.15)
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
			0.90 if is_evo else 0.45, 0.0, 0.0, 0.0, 0.0, "demon_flames")


func _explode() -> void:
	if main == null:
		return
	Fx.explosion(main.fx_layer, global_position, maxf(1.0, explode_radius / 40.0))
	Sfx.play("bomb", -8.0)
	_boom_buf.clear()
	main.grid.query_circle(global_position, explode_radius, _boom_buf)
	for e in _boom_buf:
		if e != null and is_instance_valid(e) and e.alive:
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
	if main != null:
		main.release_proj(self)
