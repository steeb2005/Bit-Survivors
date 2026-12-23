class_name BossHazard
extends Node2D
## Lightweight visual + damage primitive for unique boss signature attacks.
## Kinds:
##   "orb"       — moving enemy projectile (optional homing, ricochet, or pool on end)
##   "telegraph" — pulsing ground warning circle that bursts after `delay` (optional zone after)
##   "zone"      — short-lived damaging/slowing ground patch
##   "ring"      — expanding shockwave ring
##   "bone_hand" — ground fissure telegraph that erupts a skeletal hand from below
##   "fire_pillar" — volcanic vortex telegraph that erupts a towering pillar of fire
##   "heal_bulb" — destructible Buer herb bulb that heals the boss until broken
##   "snowflake" — Ice Queen spinning snowflake that charges the player and shatters into 360° ice shards
##   "grasping_roots" — Treant ground fissure telegraph that erupts gnarled grasping roots from below

var main: Node = null
var kind := "orb"
var damage := 12.0
var radius := 7.0
var color := Color(1.0, 0.35, 0.35)
var core_color := Color(1.0, 0.92, 0.85)
var vel := Vector2.ZERO
var lifetime := 3.0
var delay := 0.75
var homing := 0.0
var wait_time := 0.0
var launch_speed := 0.0
var ricochet_left := 0
var slow_mult := 1.0
var slow_dur := 0.0
var invert_dur := 0.0
var spawn_zone_dur := 0.0
var spawn_zone_r := 24.0
var trail_sheet := ""
var trail_interval := 0.24
var trail_dur := 2.2
var trail_r := 13.0
var max_radius := 130.0
var ring_speed := 150.0
var shard_count := 12
var shard_speed := 215.0
var _spin := 0.0

var erupt_fx := true
var erupt_sfx := true

var _age := 0.0
var _tick_t := 0.25
var _trail_t := 0.14
var _redraw_t := 0.0
var _hit_player := false
var _erupted := false
var _sprite: AnimatedSprite2D = null

# Destructible heal_bulb fields (compatible with main.breakables)
var alive := true
var hp := 55.0
var _max_hp := 55.0
var _heal_boss: Node2D = null
var _heal_pct := 0.03
var _bulb_flash := 0.0


func setup_orb(p_main: Node, pos: Vector2, p_vel: Vector2, p_dmg: float, p_col: Color,
		p_r := 6.0, p_life := 3.2, p_homing := 0.0, p_ricochet := 0,
		p_zone_dur := 0.0, p_zone_r := 22.0) -> void:
	main = p_main
	kind = "orb"
	position = pos
	vel = p_vel
	damage = p_dmg
	color = p_col
	radius = p_r
	lifetime = p_life
	homing = p_homing
	ricochet_left = p_ricochet
	spawn_zone_dur = p_zone_dur
	spawn_zone_r = p_zone_r
	z_index = 6
	queue_redraw()


func attach_sprite(sheet_key: String, p_scale := 1.0) -> void:
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteLib.strip_frames(sheet_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	_sprite.play("fx")
	_sprite.scale = Vector2.ONE * p_scale
	add_child(_sprite)
	queue_redraw()


func setup_telegraph(p_main: Node, pos: Vector2, p_r: float, p_delay: float, p_dmg: float,
		p_col: Color, p_slow_mult := 1.0, p_slow_dur := 0.0, p_zone_dur := 0.0) -> void:
	main = p_main
	kind = "telegraph"
	position = pos
	radius = p_r
	delay = p_delay
	damage = p_dmg
	color = p_col
	slow_mult = p_slow_mult
	slow_dur = p_slow_dur
	spawn_zone_dur = p_zone_dur
	spawn_zone_r = p_r
	z_index = 1
	queue_redraw()


func setup_zone(p_main: Node, pos: Vector2, p_r: float, p_dur: float, p_dmg: float,
		p_col: Color, p_slow_mult := 1.0, p_slow_dur := 0.0) -> void:
	main = p_main
	kind = "zone"
	position = pos
	radius = p_r
	lifetime = p_dur
	damage = p_dmg
	color = p_col
	slow_mult = p_slow_mult
	slow_dur = p_slow_dur
	z_as_relative = false
	z_index = -1
	if p_col.g > 0.70 and p_col.r > 0.35 and p_col.b < 0.45:
		var bub_frames := SpriteLib.strip_frames(
			"acid_bubble_pool",
			"res://assets/sprites/Weapons/Projectiles/Acid_Bubble_Pool.png",
			8, 16, 6, 7.5, true
		)
		var count := clampi(int(round(p_r * 0.28)), 5, 10)
		for i in count:
			var a := float(i) * (TAU / float(count)) + randf_range(-0.32, 0.32)
			var rr := p_r * sqrt(randf_range(0.08, 0.82))
			var b := AnimatedSprite2D.new()
			b.sprite_frames = bub_frames
			b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.position = Vector2(cos(a) * rr, sin(a) * rr - 5.0)
			b.scale = Vector2.ONE * randf_range(0.9, 1.3)
			b.play("fx")
			b.frame = i % 6
			b.speed_scale = randf_range(0.75, 1.25)
			add_child(b)
	elif p_col.b > 0.72 and p_col.b > p_col.r + 0.18:
		_attach_blizzard_pool_fx()
	queue_redraw()


func _attach_blizzard_pool_fx() -> void:
	z_as_relative = false
	z_index = -1
	var bliz_frames := SpriteLib.strip_frames(
		"blizzard_pool_fx",
		"res://assets/sprites/Weapons/Projectiles/Blizzard_Pool.png",
		48, 48, 8, 9.0, false
	)
	# Build looping vortex strip from active middle frames (2..5) after quick spawn.
	var loop_sf := SpriteFrames.new()
	if loop_sf.has_animation("default"):
		loop_sf.remove_animation("default")
	loop_sf.add_animation("fx")
	loop_sf.set_animation_speed("fx", 8.0)
	loop_sf.set_animation_loop("fx", true)
	for fi in [2, 3, 4, 5]:
		loop_sf.add_frame("fx", bliz_frames.get_frame_texture("fx", fi))
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = loop_sf
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * maxf(1.0, (radius * 2.15) / 48.0)
	_sprite.play("fx")
	add_child(_sprite)


func setup_flame_zone(p_main: Node, pos: Vector2, p_r: float, p_dur: float, p_dmg: float,
		sheet_key: String) -> void:
	main = p_main
	kind = "zone"
	position = pos
	radius = p_r
	lifetime = p_dur
	damage = p_dmg
	_tick_t = 0.25
	z_index = 0
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = SpriteLib.strip_frames(sheet_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
	_sprite.play("fx")
	_sprite.frame = randi() % int(meta[3])
	_sprite.flip_h = randf() < 0.5
	_sprite.offset = Vector2(0.0, -9.0)
	_sprite.scale = Vector2.ONE * randf_range(0.85, 1.05)
	add_child(_sprite)


func setup_ring(p_main: Node, pos: Vector2, p_max_r: float, p_speed: float, p_dmg: float,
		p_col: Color) -> void:
	main = p_main
	kind = "ring"
	position = pos
	radius = 14.0
	max_radius = p_max_r
	ring_speed = p_speed
	damage = p_dmg
	color = p_col
	z_index = 1
	queue_redraw()


func setup_bone_hand(p_main: Node, pos: Vector2, p_delay: float, p_dmg: float, p_r := 22.0) -> void:
	main = p_main
	kind = "bone_hand"
	position = pos
	delay = p_delay
	damage = p_dmg
	radius = p_r
	color = Color(1.0, 0.48, 0.18)
	slow_mult = 0.55
	slow_dur = 0.65
	lifetime = p_delay + 0.68
	z_index = 2
	queue_redraw()


func setup_fire_pillar(p_main: Node, pos: Vector2, p_delay: float, p_dmg: float, p_r := 26.0) -> void:
	main = p_main
	kind = "fire_pillar"
	position = pos
	delay = p_delay
	damage = p_dmg
	radius = p_r
	color = Color(1.0, 0.36, 0.10)
	lifetime = p_delay + 0.72
	z_index = 3
	queue_redraw()


func setup_grasping_roots(p_main: Node, pos: Vector2, p_delay: float, p_dmg: float,
		p_r := 26.0, p_slow_mult := 0.50, p_slow_dur := 1.5) -> void:
	main = p_main
	kind = "grasping_roots"
	position = pos
	delay = p_delay
	damage = p_dmg
	radius = p_r
	color = Color(0.28, 0.88, 0.36)
	slow_mult = p_slow_mult
	slow_dur = p_slow_dur
	lifetime = p_delay + 0.68
	z_index = 2
	queue_redraw()


func setup_snowflake(p_main: Node, pos: Vector2, p_dmg: float, p_speed := 250.0,
		p_wait := 0.42, p_life := 1.15, p_shards := 12, p_homing := 1.65) -> void:
	main = p_main
	kind = "snowflake"
	position = pos
	damage = p_dmg
	radius = 15.0
	color = Color(0.52, 0.94, 1.0)
	core_color = Color(0.95, 0.99, 1.0)
	vel = Vector2.ZERO
	wait_time = p_wait
	launch_speed = p_speed
	lifetime = p_wait + p_life
	homing = p_homing
	shard_count = p_shards
	shard_speed = 215.0
	slow_mult = 0.62
	slow_dur = 1.1
	_spin = randf() * TAU
	z_index = 6
	queue_redraw()


func setup_heal_bulb(p_main: Node, p_boss: Node2D, pos: Vector2, p_hp := 55.0,
		p_heal_pct := 0.03, p_dur := 6.5) -> void:
	main = p_main
	_heal_boss = p_boss
	kind = "heal_bulb"
	position = pos
	radius = 14.0
	hp = p_hp
	_max_hp = p_hp
	_heal_pct = p_heal_pct
	lifetime = p_dur
	color = Color(0.32, 0.95, 0.46)
	alive = true
	_tick_t = 0.85
	z_index = 3
	if main != null and not main.breakables.has(self):
		main.breakables.append(self)
	queue_redraw()


func _exit_tree() -> void:
	if main != null and main.breakables.has(self):
		main.breakables.erase(self)


func take_damage(amount: float) -> void:
	if kind != "heal_bulb" or not alive:
		return
	hp -= amount
	_bulb_flash = 0.12
	queue_redraw()
	if hp <= 0.0:
		alive = false
		if main != null:
			main.breakables.erase(self)
			if main.fx_layer != null:
				Fx.poof(main.fx_layer, global_position, 1.0)
		Sfx.play("hit", -5.0, 0.15)
		queue_free()


func _physics_process(delta: float) -> void:
	if main == null or main.game_over or main.won:
		queue_free()
		return
	if main.is_frozen():
		return
	var pl: Player = G.player
	if pl == null or not pl.alive:
		queue_free()
		return
	_age += delta
	match kind:
		"orb":
			_tick_orb(delta, pl)
		"telegraph":
			_tick_telegraph(delta, pl)
		"zone":
			_tick_zone(delta, pl)
		"ring":
			_tick_ring(delta, pl)
		"bone_hand":
			_tick_bone_hand(delta, pl)
		"fire_pillar":
			_tick_fire_pillar(delta, pl)
		"heal_bulb":
			_tick_heal_bulb(delta)
		"snowflake":
			_tick_snowflake(delta, pl)
		"grasping_roots":
			_tick_grasping_roots(delta, pl)


func _tick_orb(delta: float, pl: Player) -> void:
	if wait_time > 0.0 and _age < wait_time:
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 0.05
			queue_redraw()
		return
	if launch_speed > 0.0 and vel.length_squared() < 1.0:
		var to_p := pl.global_position - global_position
		var dir := to_p.normalized() if to_p.length_squared() > 0.001 else Vector2.RIGHT
		vel = dir * launch_speed
		queue_redraw()
	if homing > 0.0:
		var spd := vel.length()
		var desired := (pl.global_position - global_position).normalized() * spd
		vel = vel.lerp(desired, minf(1.0, homing * delta)).normalized() * spd
	position += vel * delta
	if _sprite != null:
		_sprite.modulate.a = clampf((lifetime - _age) / 0.4, 0.0, 1.0)
	if not trail_sheet.is_empty():
		_trail_t -= delta
		if _trail_t <= 0.0:
			_trail_t = trail_interval
			var z = get_script().new()
			main.world.add_child(z)
			z.setup_flame_zone(main, global_position, trail_r, trail_dur, damage * 0.45, trail_sheet)
	if ricochet_left > 0:
		var half: Vector2 = main.view_half() if main.has_method("view_half") else main.VIEW_HALF
		var ctr: Vector2 = main.view_center() if main.has_method("view_center") else pl.global_position
		var rel := global_position - ctr
		var bounced := false
		if rel.x < -half.x and vel.x < 0.0:
			vel.x = absf(vel.x)
			bounced = true
		elif rel.x > half.x and vel.x > 0.0:
			vel.x = -absf(vel.x)
			bounced = true
		if rel.y < -half.y and vel.y < 0.0:
			vel.y = absf(vel.y)
			bounced = true
		elif rel.y > half.y and vel.y > 0.0:
			vel.y = -absf(vel.y)
			bounced = true
		if bounced:
			ricochet_left -= 1
	var dist := global_position.distance_to(pl.global_position)
	if dist < radius + 6.0 and pl.invuln <= 0.0:
		pl.take_damage(damage, global_position)
		if slow_mult < 1.0 and slow_dur > 0.0:
			pl.apply_slow(slow_mult, slow_dur)
		_finish_orb()
		return
	if _age >= lifetime or dist > 560.0:
		_finish_orb()


func _finish_orb() -> void:
	if spawn_zone_dur > 0.0 and main != null:
		var z = get_script().new()
		main.world.add_child(z)
		z.setup_zone(main, global_position, spawn_zone_r, spawn_zone_dur, damage * 0.45, color, slow_mult, slow_dur)
	queue_free()


func _tick_telegraph(delta: float, pl: Player) -> void:
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 0.05
		queue_redraw()
	if _age < delay:
		return
	# Erupt!
	if erupt_fx:
		Fx.poof(main.fx_layer, global_position, clampf(radius / 22.0, 0.7, 1.5))
	if erupt_sfx:
		Sfx.play("hit", -8.0, 0.15)
	if global_position.distance_to(pl.global_position) <= radius + 5.0:
		pl.take_damage(damage, global_position)
		if slow_mult < 1.0 and slow_dur > 0.0:
			pl.apply_slow(slow_mult, slow_dur)
	if spawn_zone_dur > 0.0:
		kind = "zone"
		lifetime = spawn_zone_dur
		damage *= 0.45
		_age = 0.0
		_tick_t = 0.55
		_redraw_t = 0.0
		if color.b > 0.72 and color.b > color.r + 0.18 and _sprite == null:
			_attach_blizzard_pool_fx()
		queue_redraw()
	else:
		queue_free()


func _tick_zone(delta: float, pl: Player) -> void:
	if _age >= lifetime:
		queue_free()
		return
	if _sprite != null:
		var fade := clampf((lifetime - _age) / 0.45, 0.0, 1.0)
		_sprite.modulate.a = fade
	else:
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 0.05
			queue_redraw()
	var dist := global_position.distance_to(pl.global_position)
	if dist <= radius + 4.0:
		if slow_mult < 1.0 and slow_dur > 0.0:
			pl.apply_slow(slow_mult, 0.35)
		if invert_dur > 0.0:
			pl.apply_invert(invert_dur)
	_tick_t -= delta
	if _tick_t <= 0.0:
		_tick_t = 0.55
		if dist <= radius + 4.0 and pl.invuln <= 0.0:
			pl.take_damage(damage, global_position)


func _tick_ring(delta: float, pl: Player) -> void:
	radius += ring_speed * delta
	queue_redraw()
	if not _hit_player:
		var dist := global_position.distance_to(pl.global_position)
		if absf(dist - radius) <= 10.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
	if radius >= max_radius:
		queue_free()


func _tick_bone_hand(delta: float, pl: Player) -> void:
	if not _erupted:
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 0.05
			queue_redraw()
		if _age < delay:
			return
		# Erupt skeletal hand straight up from the bottom!
		_erupted = true
		var meta: Array = DB.PROJ_SHEETS["bone_hand"]
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = SpriteLib.strip_frames("bone_hand", meta[0], meta[1], meta[2], meta[3], meta[4], false)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.offset = Vector2(0.0, -13.0)
		_sprite.scale = Vector2.ONE * 1.4
		_sprite.flip_h = randf() < 0.5
		add_child(_sprite)
		_sprite.play("fx")
		queue_redraw()
		if erupt_fx:
			Fx.poof(main.fx_layer, global_position, 0.85)
		if erupt_sfx:
			Sfx.play("hit", -6.0, 0.14)
		if global_position.distance_to(pl.global_position) <= radius + 5.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			pl.apply_slow(slow_mult, slow_dur)
		return
	# Active grab window while the hand is fully raised (~0.24s after eruption).
	if not _hit_player and _age <= delay + 0.28:
		if global_position.distance_to(pl.global_position) <= radius + 4.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			pl.apply_slow(slow_mult, slow_dur)
	if _age >= lifetime:
		queue_free()


func _tick_fire_pillar(delta: float, pl: Player) -> void:
	if not _erupted:
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 0.05
			queue_redraw()
		if _age < delay:
			return
		# Erupt towering swirling Pillar of Fire skyward!
		_erupted = true
		var meta: Array = DB.PROJ_SHEETS["fire_pillar"]
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = SpriteLib.strip_frames("fire_pillar", meta[0], meta[1], meta[2], meta[3], meta[4], false)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.offset = Vector2(0.0, -28.0)
		_sprite.scale = Vector2.ONE * 1.65
		_sprite.flip_h = randf() < 0.5
		add_child(_sprite)
		_sprite.play("fx")
		queue_redraw()
		if erupt_fx:
			Fx.poof(main.fx_layer, global_position, 1.1)
		if erupt_sfx:
			Sfx.play("bomb", -7.0, 0.14)
		if global_position.distance_to(pl.global_position) <= radius + 5.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			if pl.has_method("apply_burn"):
				pl.apply_burn(1.8, 3.5)
		return
	# Active roaring pillar burn window (~0.32s after eruption).
	if not _hit_player and _age <= delay + 0.32:
		if global_position.distance_to(pl.global_position) <= radius + 4.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			if pl.has_method("apply_burn"):
				pl.apply_burn(1.8, 3.5)
	if _age >= lifetime:
		if main != null and main.world != null:
			var z = get_script().new()
			main.world.add_child(z)
			z.setup_flame_zone(main, global_position, radius * 0.65, 1.6, damage * 0.40, "demon_flames")
		queue_free()


func _tick_grasping_roots(delta: float, pl: Player) -> void:
	if not _erupted:
		_redraw_t -= delta
		if _redraw_t <= 0.0:
			_redraw_t = 0.05
			queue_redraw()
		if _age < delay:
			return
		# Erupt gnarled grasping roots straight up from the ground!
		_erupted = true
		var meta: Array = DB.PROJ_SHEETS["grasping_roots"]
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = SpriteLib.strip_frames("grasping_roots", meta[0], meta[1], meta[2], meta[3], meta[4], false)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.offset = Vector2(0.0, -12.0)
		_sprite.scale = Vector2.ONE * 1.55
		_sprite.flip_h = randf() < 0.5
		add_child(_sprite)
		_sprite.play("fx")
		queue_redraw()
		if erupt_fx:
			Fx.poof(main.fx_layer, global_position, 0.90)
		if erupt_sfx:
			Sfx.play("hit", -6.0, 0.14)
		if global_position.distance_to(pl.global_position) <= radius + 4.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			pl.apply_slow(slow_mult, slow_dur)
			if pl.has_method("apply_root"):
				pl.apply_root(0.75)
		return
	# Active snare window while the roots are fully raised (~0.30s after eruption).
	if not _hit_player and _age <= delay + 0.30:
		if global_position.distance_to(pl.global_position) <= radius + 4.0 and pl.invuln <= 0.0:
			_hit_player = true
			pl.take_damage(damage, global_position)
			pl.apply_slow(slow_mult, slow_dur)
			if pl.has_method("apply_root"):
				pl.apply_root(0.75)
	if _age >= lifetime:
		queue_free()


func _tick_snowflake(delta: float, pl: Player) -> void:
	var spin_rate := 5.5 if _age < wait_time else 10.5
	_spin += delta * spin_rate
	queue_redraw()
	if _age < wait_time:
		return
	if vel.length_squared() < 1.0:
		var to_p := pl.global_position - global_position
		var dir := to_p.normalized() if to_p.length_squared() > 0.001 else Vector2.RIGHT
		vel = dir * launch_speed
		Sfx.play("dash", -7.0, 0.14)
	elif homing > 0.0:
		var spd := vel.length()
		var desired := (pl.global_position - global_position).normalized() * spd
		vel = vel.lerp(desired, minf(1.0, homing * delta)).normalized() * spd
	position += vel * delta
	var dist := global_position.distance_to(pl.global_position)
	if dist < radius + 6.0 and pl.invuln <= 0.0:
		pl.take_damage(damage, global_position)
		if slow_mult < 1.0 and slow_dur > 0.0:
			pl.apply_slow(slow_mult, slow_dur)
		_shatter_snowflake()
		return
	# Detonate when reaching close proximity after charging or at end of flight
	if (_age >= wait_time + 0.25 and dist < 34.0) or _age >= lifetime or dist > 560.0:
		_shatter_snowflake()


func _shatter_snowflake() -> void:
	if main != null and main.world != null:
		var n := maxi(6, shard_count)
		for i in n:
			var a := _spin + TAU * float(i) / float(n)
			var orb = get_script().new()
			main.world.add_child(orb)
			orb.setup_orb(main, global_position, Vector2.from_angle(a) * shard_speed,
				damage * 0.80, Color(0.55, 0.94, 1.0), 5.0, 2.2)
			orb.slow_mult = 0.65
			orb.slow_dur = 1.0
		if main.fx_layer != null:
			Fx.shockwave(main.fx_layer, global_position, 44.0, Color(0.55, 0.94, 1.0), 0.28)
			Fx.sparkle(main.fx_layer, global_position, 1.35)
		Sfx.play("freeze", -4.0, 0.16)
	queue_free()


func _tick_heal_bulb(delta: float) -> void:
	if not alive or _age >= lifetime or _heal_boss == null or not is_instance_valid(_heal_boss) or not _heal_boss.alive:
		alive = false
		queue_free()
		return
	if _bulb_flash > 0.0:
		_bulb_flash = maxf(0.0, _bulb_flash - delta)
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 0.05
		queue_redraw()
	_tick_t -= delta
	if _tick_t <= 0.0:
		_tick_t = 0.95
		var heal_amt: float = _heal_boss.max_hp * _heal_pct
		_heal_boss.hp = minf(_heal_boss.max_hp, _heal_boss.hp + heal_amt)
		if main != null and main.hud != null:
			main.hud.update_boss(_heal_boss.hp, _heal_boss.max_hp)
		if main != null and main.fx_layer != null:
			Fx.sparkle(main.fx_layer, _heal_boss.global_position, 0.75)


func _draw() -> void:
	match kind:
		"orb":
			if _sprite != null:
				return
			if wait_time > 0.0 and _age < wait_time:
				var wp := clampf(_age / maxf(0.05, wait_time), 0.0, 1.0)
				draw_arc(Vector2.ZERO, lerpf(radius * 2.4, radius + 2.0, wp), 0.0, TAU, 16,
					Color(color.r, color.g, color.b, 0.35 + 0.55 * wp), 1.5)
			draw_circle(Vector2.ZERO, radius + 2.0, Color(color.r, color.g, color.b, 0.35))
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2.ZERO, maxf(2.0, radius * 0.45), core_color)
		"telegraph":
			var p := clampf(_age / maxf(0.05, delay), 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.14 + 0.18 * p))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 18, Color(color.r, color.g, color.b, 0.85), 1.8)
			draw_arc(Vector2.ZERO, radius * p, 0.0, TAU, 16, Color(1.0, 0.95, 0.85, 0.75), 1.4)
		"zone":
			if _sprite != null:
				return
			var fade := clampf((lifetime - _age) / 0.5, 0.0, 1.0)
			var pulse := 0.22 + 0.08 * sin(_age * 7.0)
			draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, pulse * fade))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 18, Color(color.r, color.g, color.b, 0.65 * fade), 1.5)
		"ring":
			var fade := clampf(1.0 - radius / maxf(1.0, max_radius), 0.15, 1.0)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(color.r, color.g, color.b, 0.85 * fade), 4.0)
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 36, Color(1.0, 0.95, 0.85, 0.6 * fade), 1.5)
		"bone_hand":
			if _erupted:
				return
			var p := clampf(_age / maxf(0.05, delay), 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius, Color(0.18, 0.06, 0.10, 0.25 + 0.25 * p))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 18, Color(color.r, color.g, color.b, 0.85), 1.8)
			draw_arc(Vector2.ZERO, radius * p, 0.0, TAU, 16, Color(0.95, 0.90, 0.78, 0.80), 1.5)
			# Jagged floor crack line across the center before hand bursts out
			var w := radius * 0.62 * (0.4 + 0.6 * p)
			draw_line(Vector2(-w, 1.0), Vector2(-w * 0.3, -2.0), Color(0.95, 0.45, 0.16, 0.9), 1.6)
			draw_line(Vector2(-w * 0.3, -2.0), Vector2(w * 0.35, 2.0), Color(1.0, 0.78, 0.30, 0.95), 1.6)
			draw_line(Vector2(w * 0.35, 2.0), Vector2(w, -1.0), Color(0.95, 0.45, 0.16, 0.9), 1.6)
		"fire_pillar":
			if _erupted:
				return
			var p := clampf(_age / maxf(0.05, delay), 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius, Color(0.85, 0.18, 0.05, 0.16 + 0.28 * p))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 20, Color(1.0, 0.42, 0.10, 0.90), 2.0)
			draw_arc(Vector2.ZERO, radius * p, 0.0, TAU, 16, Color(1.0, 0.90, 0.45, 0.85), 1.8)
			# Swirling volcanic fissure cross inside the warning ring
			var w := radius * 0.58 * (0.45 + 0.55 * p)
			var spin := _age * 4.0
			for k in 3:
				var a := spin + TAU * float(k) / 3.0
				var d := Vector2.from_angle(a)
				draw_line(-d * w * 0.35, d * w, Color(1.0, 0.72, 0.22, 0.85), 1.5)
		"grasping_roots":
			if _erupted:
				return
			var p := clampf(_age / maxf(0.05, delay), 0.0, 1.0)
			draw_circle(Vector2.ZERO, radius, Color(0.12, 0.34, 0.16, 0.20 + 0.24 * p))
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 18, Color(0.32, 0.92, 0.42, 0.88), 1.8)
			draw_arc(Vector2.ZERO, radius * p, 0.0, TAU, 16, Color(0.75, 1.0, 0.72, 0.82), 1.5)
			# Cracking emerald root fissures radiating from center before roots erupt
			var w := radius * 0.60 * (0.4 + 0.6 * p)
			draw_line(Vector2(-w, 2.0), Vector2(-w * 0.25, -2.0), Color(0.28, 0.88, 0.42, 0.92), 1.6)
			draw_line(Vector2(-w * 0.25, -2.0), Vector2(w * 0.30, 2.5), Color(0.65, 1.0, 0.72, 0.95), 1.6)
			draw_line(Vector2(w * 0.30, 2.5), Vector2(w, -1.5), Color(0.28, 0.88, 0.42, 0.92), 1.6)
		"snowflake":
			var scale_in := clampf(_age / maxf(0.08, wait_time), 0.25, 1.0)
			var r := radius * scale_in
			var outline := Color(0.133, 0.094, 0.188, 0.95) # #221830
			var ice_mid := Color(0.41, 0.78, 0.90)
			var ice_hi := Color(0.53, 0.94, 0.98)
			var ice_w := Color(0.94, 0.98, 1.0)
			# Soft icy aura + charge ring during summon
			draw_circle(Vector2.ZERO, r + 4.0, Color(0.45, 0.92, 1.0, 0.22))
			if _age < wait_time:
				draw_arc(Vector2.ZERO, lerpf(r * 2.1, r + 2.0, scale_in), 0.0, TAU, 20,
					Color(0.65, 0.96, 1.0, 0.35 + 0.50 * scale_in), 1.6)
			# Draw 6-pointed crystalline snowflake (outline pass then bright ice pass)
			for pass_i in 2:
				var col_arm := outline if pass_i == 0 else ice_hi
				var col_branch := outline if pass_i == 0 else ice_mid
				var w_arm := 4.0 if pass_i == 0 else 2.0
				var w_br := 3.2 if pass_i == 0 else 1.4
				for k in 6:
					var a := _spin + TAU * float(k) / 6.0
					var dir := Vector2.from_angle(a)
					var tip := dir * r
					draw_line(Vector2.ZERO, tip, col_arm, w_arm)
					# Two pairs of crystalline V-branches along each arm
					for frac: float in [0.52, 0.78]:
						var base_pt: Vector2 = dir * (r * frac)
						var blen: float = r * (0.34 if frac < 0.6 else 0.22)
						var b1: Vector2 = base_pt + Vector2.from_angle(a + 0.62) * blen
						var b2: Vector2 = base_pt + Vector2.from_angle(a - 0.62) * blen
						draw_line(base_pt, b1, col_branch, w_br)
						draw_line(base_pt, b2, col_branch, w_br)
			# Bright white crystalline core
			draw_circle(Vector2.ZERO, maxf(2.5, r * 0.28), ice_hi)
			draw_circle(Vector2.ZERO, maxf(1.5, r * 0.16), ice_w)
		"heal_bulb":
			var pulse := 0.5 + 0.5 * sin(_age * 8.0)
			# Emerald healing tether beam connecting bulb to Buer!
			if _heal_boss != null and is_instance_valid(_heal_boss):
				var to_b := to_local(_heal_boss.global_position)
				draw_line(Vector2.ZERO, to_b, Color(0.28, 0.96, 0.48, 0.35 + 0.25 * pulse), 3.0)
				draw_line(Vector2.ZERO, to_b, Color(0.85, 1.0, 0.80, 0.65), 1.2)
			var body_col := Color.WHITE if _bulb_flash > 0.0 else Color(0.24, 0.82, 0.38)
			draw_circle(Vector2.ZERO, radius + 3.0, Color(0.28, 0.95, 0.46, 0.20 + 0.14 * pulse))
			draw_circle(Vector2.ZERO, radius * 0.78, Color(0.10, 0.07, 0.14))
			draw_circle(Vector2.ZERO, radius * 0.66, body_col)
			draw_circle(Vector2(-2.0, -2.0), radius * 0.28, Color(0.82, 1.0, 0.72))
			# Mini HP bar below bulb so player knows it's destructible
			var pct := clampf(hp / maxf(1.0, _max_hp), 0.0, 1.0)
			draw_rect(Rect2(-11.0, 13.0, 22.0, 3.0), Color(0.08, 0.08, 0.10, 0.85))
			draw_rect(Rect2(-10.0, 13.5, 20.0 * pct, 2.0), Color(0.35, 0.95, 0.48))
