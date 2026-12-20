class_name StatusSystem
## Global Elemental Core & Reaction resolver (Phase 1).
## Pure static helpers + lightweight PlagueCloud inner node; zero per-enemy nodes.

const REACTION_ICD := 0.75
const PROC_CHANCE := 0.30
const CHAIN_RADIUS := 95.0
const FIRE_POP_RADIUS := 52.0
const VOID_WELL_RADIUS := 64.0
const VOID_WELL_CD := 2.40
const MAX_PLAGUE_CLOUDS := 6
const FIRE_POP_CAP := 140.0
const FROST_SHARD_CAP := 95.0
const PLAGUE_TICK_CAP := 45.0

static var force_proc_for_test := false

static var _buf: Array = []
static var _void_well_until := 0.0
static var _death_fx_bucket := 0
static var _fire_pops_in_bucket := 0
static var _frost_shatters_in_bucket := 0
static var _active_clouds: Array = []


static func reset_runtime() -> void:
	_void_well_until = 0.0
	_death_fx_bucket = 0
	_fire_pops_in_bucket = 0
	_frost_shatters_in_bucket = 0
	_active_clouds.clear()


## Called from Combat.hit() when the player has 1–2 Global Elemental Cores.
## `allow_mods` is false on secondary reaction/chain/corpse-pop hits so effects never loop.
static func on_hit(main: Node, target: Node2D, dmg: float, weapon_id: String, elems: Array) -> void:
	if main == null or target == null or not is_instance_valid(target):
		return
	if elems.is_empty():
		return
	var can_status := target.has_method("apply_status")
	var pos := target.global_position

	for m in elems:
		var elem_id := str(m)
		if not can_status:
			continue
		if not force_proc_for_test and randf() > PROC_CHANCE:
			continue
		var mcol: Color = DB.ELEMENTS.get(elem_id, {}).get("color", Color.WHITE)
		# Check for a reaction with an already-active status before applying the new element.
		var reacted := false
		if target.has_method("can_react") and target.can_react():
			for existing in active_elements(target):
				if existing == elem_id:
					continue
				var rx := DB.reaction_for(existing, elem_id)
				if not rx.is_empty():
					_resolve_reaction(main, target, pos, dmg, weapon_id, existing, elem_id, rx)
					reacted = true
					break
		if not reacted:
			target.apply_status(elem_id, dmg, weapon_id)
			if main.get("fx_layer") != null and elem_id == "lightning":
				Fx.elem_hit(main.fx_layer, pos + Vector2(0.0, -4.0), mcol, false)

		# Lightning: chains a jagged bolt to +1 nearby enemy on proc.
		if elem_id == "lightning":
			_trigger_chain(main, target, dmg * 0.55, weapon_id, CHAIN_RADIUS, mcol)

		# Void: creates a brief black-hole Gravity Well on proc (2.4s cooldown).
		elif elem_id == "void":
			if G.run_time < _void_well_until - VOID_WELL_CD:
				_void_well_until = 0.0
			if G.run_time >= _void_well_until:
				_void_well_until = G.run_time + VOID_WELL_CD
				_trigger_gravity_well(main, pos, dmg * 0.35, weapon_id, mcol)


## Called from Enemy._die() to trigger spatial on-death elemental payoffs
## (Fire corpse explosion, Frost ice-shard shatter, Poison plague cloud).
static func on_enemy_died(main: Node, enemy: Node2D) -> void:
	if main == null or enemy == null or not is_instance_valid(enemy):
		return
	if not enemy.has_method("has_status"):
		return
	var pos := enemy.global_position
	var bucket := Time.get_ticks_msec() / 150
	if bucket != _death_fx_bucket:
		_death_fx_bucket = bucket
		_fire_pops_in_bucket = 0
		_frost_shatters_in_bucket = 0

	# Fire: Corpse Explosion (hollow ragged fire ring; capped so Elites don't nuke the screen
	# and does not infinitely re-spread Burn onto every survivor).
	if enemy.has_status("fire") and _fire_pops_in_bucket < 2:
		_fire_pops_in_bucket += 1
		var max_hp_val := float(enemy.get("max_hp")) if enemy.get("max_hp") != null else 20.0
		var pop_dmg := clampf(max_hp_val * 0.20, 14.0, FIRE_POP_CAP)
		_aoe_burst(main, pos, FIRE_POP_RADIUS, pop_dmg, 85.0, "")
		if main.get("fx_layer") != null:
			Fx.fire_ring(main.fx_layer, pos, FIRE_POP_RADIUS)
		Sfx.play("bomb", -12.0, 0.25)

	# Frost: Shatter into 4 piercing ice shards (capped against Elite HP spikes).
	if enemy.has_status("frost") and _frost_shatters_in_bucket < 3:
		_frost_shatters_in_bucket += 1
		var f_max_hp := float(enemy.get("max_hp")) if enemy.get("max_hp") != null else 20.0
		_spawn_ice_shards(main, pos, clampf(f_max_hp * 0.14, 10.0, FROST_SHARD_CAP))

	# Poison: Burst into a lingering Plague Cloud (capped against Elite HP spikes).
	if enemy.has_status("poison"):
		var p_max_hp := float(enemy.get("max_hp")) if enemy.get("max_hp") != null else 20.0
		_spawn_plague_cloud(main, pos, clampf(p_max_hp * 0.08, 5.0, PLAGUE_TICK_CAP))


## Returns the list of elemental statuses currently active on `target`.
static func active_elements(target: Node2D) -> Array[String]:
	var out: Array[String] = []
	if target == null or not is_instance_valid(target) or not target.has_method("has_status"):
		return out
	for elem in DB.ELEMENT_ORDER:
		if target.has_status(elem):
			out.append(elem)
	return out


static func _resolve_reaction(
		main: Node, target: Node2D, pos: Vector2, dmg: float,
		weapon_id: String, elem_a: String, elem_b: String, rx: Dictionary) -> void:
	var rx_id := str(rx.get("id", ""))
	var rx_name := str(rx.get("name", rx_id.to_upper()))
	var rx_col: Color = rx.get("color", Color.WHITE)
	var radius := float(rx.get("radius", 0.0))
	var mult := float(rx.get("mult", 1.5))

	if target.has_method("mark_reacted"):
		target.mark_reacted()

	if main.get("dmg_layer") != null:
		DamageNumber.spawn(main.dmg_layer, pos + Vector2(0.0, -24.0), rx_name + "!", rx_col, 12)
	if main.get("fx_layer") != null:
		Fx.synergy_burst(main.fx_layer, pos, rx_id, 1.85)

	match rx_id:
		"shatter":
			target.clear_status("frost")
			target.clear_status("lightning")
			_aoe_burst(main, pos, radius, dmg * mult, 140.0, weapon_id)
			if main.get("fx_layer") != null:
				Fx.shockwave(main.fx_layer, pos, radius, rx_col)
			Sfx.play("hit", -8.0, 0.25)

		"combust":
			var stacks: int = int(target.get("_poison_stacks")) if target.get("_poison_stacks") != null else 1
			target.clear_status("fire")
			target.clear_status("poison")
			var burst_dmg := dmg * (mult + 0.30 * float(maxi(stacks, 1)))
			_aoe_burst(main, pos, radius, burst_dmg, 100.0, weapon_id, "fire")
			if main.get("fx_layer") != null:
				Fx.explosion(main.fx_layer, pos, 1.0)
			Sfx.play("bomb", -10.0, 0.2)

		"melt":
			target.clear_status("fire")
			target.clear_status("frost")
			Combat.hit(main, target, dmg * mult, pos, 40.0, 2.0, weapon_id, true, false)
			if main.get("fx_layer") != null:
				Fx.poof(main.fx_layer, pos, 1.1)
			Sfx.play("hit", -8.0, 0.15)

		"singularity":
			target.clear_status("lightning")
			target.clear_status("void")
			_singularity_pull(main, pos, radius, dmg * mult, weapon_id)
			if main.get("fx_layer") != null:
				Fx.gravity_well(main.fx_layer, pos, radius, rx_col)
			Sfx.play("lightning", -10.0, 0.15)

		"blight":
			target.clear_status("void")
			var stacks: int = maxi(1, int(target.get("_poison_stacks")) if target.get("_poison_stacks") != null else 1)
			_spread_poison(main, target, pos, radius, dmg, weapon_id, stacks)
			if main.get("fx_layer") != null:
				Fx.shockwave(main.fx_layer, pos, radius, rx_col)
			Sfx.play("holy", -10.0, 0.2)

		"overload":
			target.clear_status("fire")
			target.clear_status("lightning")
			_aoe_burst(main, pos, radius, dmg * mult, 200.0, weapon_id)
			if main.get("fx_layer") != null:
				Fx.explosion(main.fx_layer, pos, 0.95)
			Sfx.play("bomb", -10.0, 0.25)

	var _unused := elem_a + elem_b


static func _trigger_gravity_well(
		main: Node, pos: Vector2, dmg: float, weapon_id: String, col: Color) -> void:
	if main.get("grid") == null:
		return
	_buf.clear()
	main.grid.query_circle(pos, VOID_WELL_RADIUS, _buf, 12)
	for e in _buf:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.has_method("apply_pull"):
			e.apply_pull(pos, 220.0)
		if dmg > 0.0:
			Combat.hit(main, e, dmg, pos, 0.0, 1.0, weapon_id, false, false)
	if main.get("fx_layer") != null:
		Fx.gravity_well(main.fx_layer, pos, VOID_WELL_RADIUS, col)


static func _spawn_ice_shards(main: Node, pos: Vector2, shard_dmg: float) -> void:
	if not main.has_method("acquire_proj") or main.get("projectiles") == null:
		return
	var base_a := randf() * TAU
	var fcol: Color = DB.ELEMENTS["frost"]["color"]
	for i in 4:
		var dir := Vector2.from_angle(base_a + float(i) * (TAU / 4.0))
		var p: Projectile = main.acquire_proj()
		main.projectiles.add_child(p)
		p.setup_proj(main, "knife", pos)
		p.behavior = "linear"
		p.vel = dir * 320.0
		p.damage = shard_dmg
		p.pierce = 1
		p._pierce_left = 1
		p.lifetime = 0.50
		p.knockback = 45.0
		p.rotation = dir.angle()
		p.scale = Vector2.ONE * 0.78
		p.modulate = Color(fcol.r * 1.15, fcol.g * 1.15, fcol.b * 1.2, 0.95)
		p.weapon_id = ""  # secondary shard — does not re-trigger mods infinitely
	if main.get("fx_layer") != null:
		Fx.shockwave(main.fx_layer, pos, 34.0, fcol, 0.22)


static func _spawn_plague_cloud(main: Node, pos: Vector2, tick_dmg: float) -> void:
	if main.get("world") == null:
		return
	# Prune dead clouds and enforce hard cap so 300-enemy waves never spam pools.
	var kept: Array = []
	for c in _active_clouds:
		if c != null and is_instance_valid(c):
			kept.append(c)
	_active_clouds = kept
	if _active_clouds.size() >= MAX_PLAGUE_CLOUDS:
		return
	var cloud := PlagueCloud.new()
	cloud.setup(main, pos, tick_dmg)
	main.world.add_child(cloud)
	_active_clouds.append(cloud)


static func _aoe_burst(
		main: Node, pos: Vector2, radius: float, burst_dmg: float,
		kb: float, weapon_id: String, spread_elem := "") -> void:
	if main.get("grid") == null:
		return
	_buf.clear()
	main.grid.query_circle(pos, radius, _buf, 12)
	for e in _buf:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, burst_dmg, pos, kb, 2.0, weapon_id, true, false)
		if spread_elem != "" and e.alive and e.has_method("apply_status"):
			e.apply_status(spread_elem, burst_dmg * 0.5, weapon_id)


static func _singularity_pull(
		main: Node, pos: Vector2, radius: float, burst_dmg: float, weapon_id: String) -> void:
	if main.get("grid") == null:
		return
	_buf.clear()
	main.grid.query_circle(pos, radius, _buf, 12)
	for e in _buf:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.has_method("apply_pull"):
			e.apply_pull(pos, 220.0)
		Combat.hit(main, e, burst_dmg, pos, 0.0, 2.0, weapon_id, true, false)


static func _spread_poison(
		main: Node, origin: Node2D, pos: Vector2, radius: float,
		dmg: float, weapon_id: String, stacks: int) -> void:
	if main.get("grid") == null:
		return
	_buf.clear()
	main.grid.query_circle(pos, radius, _buf, 6)
	var spread := 0
	for e in _buf:
		if e == origin or e == null or not is_instance_valid(e) or not e.alive:
			continue
		if e.has_method("apply_status"):
			for _i in stacks:
				e.apply_status("poison", dmg, weapon_id)
			spread += 1
			if spread >= 5:
				break


static func _trigger_chain(
		main: Node, origin: Node2D, arc_dmg: float, weapon_id: String, radius: float,
		arc_col := Color(1.0, 0.92, 0.30)) -> void:
	if main.get("grid") == null:
		return
	_buf.clear()
	main.grid.query_circle(origin.global_position, radius, _buf, 8)
	var best: Node2D = null
	var best_d2 := INF
	for e in _buf:
		if e == origin or e == null or not is_instance_valid(e) or not e.alive:
			continue
		var d2 := origin.global_position.distance_squared_to(e.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = e
	if best != null:
		Combat.hit(main, best, arc_dmg, origin.global_position, 20.0, 2.0, weapon_id, true, false)
		if main.get("fx_layer") != null:
			Fx.chain_arc(main.fx_layer, origin.global_position + Vector2(0.0, -4.0), best.global_position + Vector2(0.0, -4.0), arc_col)
			Fx.elem_hit(main.fx_layer, best.global_position + Vector2(0.0, -4.0), arc_col, false)


## Lightweight lingering toxic puddle spawned by Poison Core on enemy death.
class PlagueCloud extends Node2D:
	var main: Node = null
	var radius := 36.0
	var tick_dmg := 8.0
	var life := 3.0
	var _tick_t := 0.25
	var _qbuf: Array = []
	var _sprite: AnimatedSprite2D = null

	func setup(p_main: Node, pos: Vector2, p_dmg: float) -> void:
		main = p_main
		position = pos
		tick_dmg = p_dmg
		z_index = -1
		var meta: Array = DB.FX_SHEETS["elem_poison_cloud"]
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = SpriteLib.strip_frames("elem_poison_cloud", meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.scale = Vector2.ONE * (radius * 2.15 / float(meta[1]))
		_sprite.play("fx")
		add_child(_sprite)

	func _physics_process(delta: float) -> void:
		life -= delta
		if life <= 0.0 or main == null:
			queue_free()
			return
		if _sprite != null:
			_sprite.modulate.a = clampf(life / 0.6, 0.0, 1.0) * 0.88
		_tick_t -= delta
		if _tick_t > 0.0:
			return
		_tick_t = 0.35
		if main.get("grid") == null:
			return
		_qbuf.clear()
		main.grid.query_circle(global_position, radius, _qbuf, 10)
		for e in _qbuf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			Combat.hit(main, e, tick_dmg, global_position, 0.0, 1.0, "", false, false)
			if e.alive and e.has_method("apply_status"):
				e.apply_status("poison", tick_dmg * 2.0, "")
