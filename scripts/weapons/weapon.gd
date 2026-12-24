class_name Weapon
extends Node2D
## One equipped weapon instance. Behavior is data-driven from DB.WEAPONS:
##   nearest (knife), lob (axe), strike (lightning), whip, pool (holy water),
##   boomerang, orbit (sacred orb), homing (bolt), aura, linear (fireball).
## Handles its own cooldowns; spawns projectiles/pools/FX through Main.

var id := ""
var lvl := 1
var is_evolved := false
var stats := {}
var player: Player = null
var main: Node = null

var _t := 0.6
var _orbs: Array = []
var _orb_angle := 0.0
var _orb_rehit := {}
var _orb_rehit_clear_t := 0.0
var _orb_nova_t := 2.8
var _aura_sprite: AnimatedSprite2D = null
var _aura_evo_shown := false
var _aura_t := 0.0
var _aura_pulse_t := 2.2
var _javelins: Array = []
var _jav_tex_idle: Texture2D = null
var _jav_tex_atk: Texture2D = null
var _jav_tex_evo_atk: Texture2D = null
var _whip_back_pending := false
var _whip_back_t := 0.0
var _whip_back_side := -1
var _whip_back_healed := 0.0
var _whip_back_dir := Vector2.LEFT
var _burst_left := 0
var _burst_t := 0.0
var _burst_interval := 0.06
var _burst_kind := ""
var _burst_idx := 0
# Reusable grid-query buffers (the weapon used to allocate a fresh Array
# for every query, several times per frame).
var _buf: Array = []
var _near_buf: Array = []


func setup(p_main: Node, p_player: Player, p_id: String, p_lvl: int, p_evo: bool) -> void:
	main = p_main
	player = p_player
	id = p_id
	lvl = p_lvl
	is_evolved = p_evo
	if G != null and not G.elements_changed.is_connected(refresh):
		G.elements_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	# Kill any active javelin tweens cleanly if this weapon is sacrificed at a Blood Altar.
	for j in _javelins:
		var tw: Tween = j.get("tween")
		if tw != null and is_instance_valid(tw):
			tw.kill()


func refresh() -> void:
	# The authoritative level lives in the run state (G.weapons). The node can be
	# created before the player levels the weapon up, so `lvl` has to be
	# re-read here instead of relying on the value passed to setup(). Keeping a
	# stale level meant every level-specific mechanic (both_sides, chain,
	# ricochet, ...) never reached `stats` and never fired in gameplay.
	if G != null and G.weapons.has(id):
		lvl = int(G.weapons[id])
	stats = DB.weapon_stats(id, lvl, is_evolved)
	_t = 0.25  # fire soon after equip/upgrade
	match str(stats["behavior"]):
		"orbit":
			_rebuild_orbs()
		"aura":
			_rebuild_aura()
		"javelin":
			_rebuild_javelins()


func _physics_process(delta: float) -> void:
	if player == null or not player.alive or main == null:
		return
	if main.is_frozen():
		return
	match str(stats["behavior"]):
		"orbit":
			_orbit_tick(delta)
		"aura":
			_aura_tick(delta)
		"javelin":
			_javelin_tick(delta)
		_:
			if _whip_back_pending:
				_whip_back_t -= delta
				if _whip_back_t <= 0.0:
					_whip_back_pending = false
					_whip_lash(_whip_back_side, true)
			if _burst_left > 0:
				_burst_t -= delta
				if _burst_t <= 0.0:
					_burst_t = _burst_interval
					_burst_left -= 1
					_burst_idx += 1
					if _burst_kind == "knife":
						if is_evolved:
							_spawn_knife_row()
						else:
							_spawn_single_knife(_burst_idx)
					elif _burst_kind == "bolt":
						_spawn_single_bolt()
			_t -= delta
			if _t <= 0.0:
				_fire()
				var cd_mult := player.cooldown_mult() if player != null and player.has_method("cooldown_mult") else 1.0
				_t = float(stats["cooldown"]) * float(G.stats.get("cooldown", 1.0)) * cd_mult


# ---------------------------------------------------------------------------
# Firing
# ---------------------------------------------------------------------------
func _fire() -> void:
	match str(stats["behavior"]):
		"nearest":
			_fire_knives()
		"lob":
			_fire_axes()
		"strike":
			_fire_lightning()
		"whip":
			_fire_whip()
		"pool":
			_fire_holy_water()
		"boomerang":
			_fire_boomerangs()
		"homing":
			_fire_bolts()
		"linear":
			_fire_fireball()
		"ricochet":
			_fire_runestones()
		"bow":
			_fire_bow()
		"sawblade":
			_fire_sawblades()
		"chain_lightning":
			_fire_chain_lightning()
		"void_rift":
			_fire_void_rifts()


func _mod_tint(_strength := 0.70) -> Color:
	return Color.WHITE


func _spawn_proj(sheet_key: String, pos: Vector2) -> Projectile:
	var p: Projectile = main.acquire_proj()
	main.projectiles.add_child(p)
	p.setup_proj(main, sheet_key, pos)
	p.weapon_id = id
	p.modulate = _mod_tint(0.70)
	return p


func _nearest_target(max_r: float) -> Node2D:
	return main.grid.nearest_into(player.global_position, max_r, _near_buf)


func _fire_knives() -> void:
	# Fires straight where the player is facing in a tight staggered line
	# (not fanned out). Evo Blade Storm fires rapid 3-row barrages of blades.
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	_burst_idx = 0
	if is_evolved:
		_spawn_knife_row()
		_burst_kind = "knife"
		_burst_left = 1
		_burst_interval = 0.06
		_burst_t = _burst_interval
	else:
		_spawn_single_knife(0)
		if n > 1:
			_burst_kind = "knife"
			_burst_left = n - 1
			_burst_interval = 0.065
			_burst_t = _burst_interval


func _spawn_knife_row() -> void:
	for row_i in 3:
		_spawn_single_knife(row_i, row_i == 1)


func _spawn_single_knife(idx: int, play_sfx := true) -> void:
	var dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	var perp := Vector2(-dir.y, dir.x)
	var spacing := 9.0 if is_evolved else 4.5
	var lat := float((idx % 3) - 1) * spacing + randf_range(-2.5, 2.5)
	var fwd := randf_range(6.0, 22.0) if is_evolved else randf_range(8.0, 16.0)
	var p := _spawn_proj("knife_evo" if is_evolved else "knife", player.global_position + dir * fwd + perp * lat)
	p.vel = dir * float(stats["speed"])
	p.damage = float(stats["damage"])
	p.pierce = int(stats["pierce"])
	p._pierce_left = p.pierce
	p.lifetime = float(stats["lifetime"])
	p.knockback = float(stats["knockback"])
	p.rotation = dir.angle()
	p.weapon = self
	if stats.has("ricochet"):
		p.ricochet = true
	if play_sfx:
		Sfx.play("shoot", -9.0 if is_evolved else -8.0, 0.12 if is_evolved else 0.0)


func _fire_axes() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var g_area := float(G.stats.get("area", 1.0))
	for i in n:
		var p := _spawn_proj("axe_evo" if is_evolved else "axe", player.global_position + Vector2(randf_range(-6, 6), -6))
		if is_evolved:
			var a := TAU * float(i) / float(maxi(n, 1))
			p.behavior = "linear"
			p.vel = Vector2.from_angle(a) * float(stats["speed"])
			p.gravity = 0.0
			p.spin = 0.0
		else:
			p.behavior = "lob"
			p.vel = Vector2(player.aim_dir.x * randf_range(35.0, 120.0) + randf_range(-60.0, 60.0), randf_range(-470.0, -400.0))
			p.gravity = 880.0
			p.spin = randf_range(7.5, 11.0)
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.weapon = self
		# Explosive Impact (Lv6): burst on contact for AoE.
		p.explode_radius = maxf(p.explode_radius, float(stats.get("aoe", 0.0)))
		p.scale = Vector2.ONE * g_area
	Sfx.play("axe", -8.0)


func _fire_lightning() -> void:
	var on_screen: Array = main.enemies_on_screen(40)
	if on_screen.is_empty():
		_t = 0.4  # retry soon instead of wasting the cooldown
		return
	on_screen.shuffle()
	var n := mini(int(stats["count"]), on_screen.size())
	var radius := 26.0 * float(stats["area"]) * float(G.stats.get("area", 1.0))
	var struck: Array = []
	for i in n:
		var e: Node2D = on_screen[i]
		var hits := 2 if stats.has("double_strike") else 1
		for h in hits:
			main.lightning_strike(e.global_position, float(stats["damage"]), radius, float(stats["knockback"]), id, is_evolved)
		struck.append(e)
		# Chain Lightning (Lv5): each bolt arcs to one nearby foe it has not
		# already hit this volley.
		if stats.has("chain"):
			var near: Array = _buf
			near.clear()
			main.grid.query_circle(e.global_position, radius * 2.2, near)
			for o in near:
				if o == null or not is_instance_valid(o) or not o.alive:
					continue
				if struck.has(o):
					continue
				main.lightning_strike(o.global_position, float(stats["damage"]) * 0.7, radius, float(stats["knockback"]), id, is_evolved)
				struck.append(o)
				break
	Sfx.play("lightning", -6.0)


## Which sides the whip lashes this shot: the side the player is aiming at,
## plus the opposite one once the Lv4 "Two-Way Lash" flag is live.
func whip_sides() -> Array:
	return [1 if player.aim_dir.x >= 0 else -1]


func _fire_whip() -> void:
	# Crescent Blade / Crimson Rend: player-anchored sweeping fan slash aimed
	# in any 360° direction toward the nearest enemy.
	var target := _nearest_target(520.0)
	var base_dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	_whip_back_healed = 0.0
	_whip_back_pending = false
	_whip_lash(1 if base_dir.x >= 0.0 else -1, false, base_dir)


func _whip_lash(_side: int, _is_back: bool, aim_dir_override := Vector2.ZERO) -> void:
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var base_dir := aim_dir_override
	if base_dir.length_squared() < 0.001:
		base_dir = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	base_dir = base_dir.normalized()
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var reach := (74.0 if is_evolved else 78.0) * area
	var half_deg := 52.0
	var cos_half := cos(deg_to_rad(half_deg))
	var vis_scale := (reach / 46.0) * (1.06 if is_evolved else 1.0)
	var ls := float(stats.get("lifesteal", 0.0))
	var heal_cap := 4.0 if is_evolved else 2.5
	var dmg := float(stats["damage"])
	var kb := float(stats["knockback"])
	var mt := _mod_tint(0.75)
	var hit_reach := reach + 14.0
	for i in n:
		var spread := (float(i) - float(n - 1) * 0.5) * deg_to_rad(28.0)
		var dir := base_dir.rotated(spread)
		var hit_ids: Dictionary = {}
		var found: Array = _buf
		found.clear()
		main.grid.query_circle(player.global_position, hit_reach, found)
		main.hit_breakables_circle(player.global_position + dir * (reach * 0.5), reach * 0.52, dmg)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var to_e: Vector2 = e.global_position - player.global_position
			var d := to_e.length()
			if d > 22.0 and (to_e / d).dot(dir) < cos_half:
				continue
			hit_ids[e.get_instance_id()] = true
			var dealt := Combat.hit(main, e, dmg, player.global_position, kb, 2.0, id)
			if ls > 0.0 and dealt > 0.0 and _whip_back_healed < heal_cap:
				var gain := minf(dealt * ls, heal_cap - _whip_back_healed)
				_whip_back_healed += gain
				player.heal(gain, false)
		var arc := SwordSlashArc.new()
		arc.reach = reach
		arc.hit_reach = hit_reach
		arc.half_angle = deg_to_rad(half_deg)
		arc.cos_half = cos_half
		arc.rotation = dir.angle()
		arc.slash_dir = dir
		arc.tint = mt
		arc.is_evo = is_evolved
		arc.z_index = 8
		arc.main_ref = main
		arc.player_ref = player
		arc.weapon_id = id
		arc.damage = dmg
		arc.knockback = kb
		arc.lifesteal = ls
		arc.heal_cap = heal_cap
		arc.healed = _whip_back_healed
		arc.hit_ids = hit_ids
		player.add_child(arc)
	Sfx.play("whip", -8.0, 0.04)


class SwordSlashArc extends Node2D:
	var reach := 78.0
	var hit_reach := 92.0
	var half_angle := 0.90
	var cos_half := 0.615
	var slash_dir := Vector2.RIGHT
	var tint := Color.WHITE
	var is_evo := false
	var main_ref: Node = null
	var player_ref: Node2D = null
	var weapon_id := ""
	var damage := 0.0
	var knockback := 0.0
	var lifesteal := 0.0
	var heal_cap := 2.5
	var healed := 0.0
	var hit_ids: Dictionary = {}
	var _hit_buf: Array = []
	var _t := 0.0
	const DURATION := 0.18
	const SEGS := 16

	func _physics_process(_delta: float) -> void:
		if main_ref == null or player_ref == null or not is_instance_valid(player_ref) or main_ref.is_frozen():
			return
		var p_pos: Vector2 = player_ref.global_position
		_hit_buf.clear()
		main_ref.grid.query_circle(p_pos, hit_reach, _hit_buf)
		for e in _hit_buf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if hit_ids.has(eid):
				continue
			var to_e: Vector2 = e.global_position - p_pos
			var d: float = to_e.length()
			if d > 22.0 and (to_e / d).dot(slash_dir) < cos_half:
				continue
			hit_ids[eid] = true
			var dealt: float = Combat.hit(main_ref, e, damage, p_pos, knockback, 2.0, weapon_id)
			if lifesteal > 0.0 and dealt > 0.0 and healed < heal_cap and player_ref.alive:
				var gain := minf(dealt * lifesteal, heal_cap - healed)
				healed += gain
				player_ref.heal(gain, false)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= DURATION:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_t / DURATION, 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - p, 2.4)
		var fade := 1.0 - pow(p, 1.6)
		var r_out := lerpf(reach * 0.42, reach, ease_out)
		var r_mid := r_out * 0.72
		var r_in := r_out * 0.30
		var col_in: Color
		var col_mid: Color
		var col_out: Color
		if is_evo:
			# Bold crimson-red -> vivid scarlet -> bright red-white (clearly visible from base to edge).
			col_in = Color(0.75 * tint.r, 0.08 * tint.g, 0.12 * tint.b, 0.12 * fade)
			col_mid = Color(1.0 * tint.r, 0.18 * tint.g, 0.24 * tint.b, 0.62 * fade)
			col_out = Color(1.0 * tint.r, 0.42 * tint.g, 0.46 * tint.b, 0.94 * fade)
		else:
			# Bright icy white-blue wedge (clearly visible from handle base to crisp white edge).
			col_in = Color(0.65 * tint.r, 0.85 * tint.g, 1.0 * tint.b, 0.08 * fade)
			col_mid = Color(0.84 * tint.r, 0.94 * tint.g, 1.0 * tint.b, 0.56 * fade)
			col_out = Color(0.98 * tint.r, 0.99 * tint.g, 1.0 * tint.b, 0.94 * fade)
		# Build the entire 2-band fan wedge in ONE single triangle-array draw call (zero lag).
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var indices := PackedInt32Array()
		for i in range(SEGS + 1):
			var t := float(i) / float(SEGS)
			var a := lerpf(-half_angle, half_angle, t)
			var e := sin(t * PI)
			var d := Vector2(cos(a), sin(a))
			pts.append(d * r_in); cols.append(col_in)
			pts.append(d * r_mid); cols.append(Color(col_mid.r, col_mid.g, col_mid.b, col_mid.a * e))
			pts.append(d * r_out); cols.append(Color(col_out.r, col_out.g, col_out.b, col_out.a * e))
		for i in range(SEGS):
			var b := i * 3
			# Inner -> Mid quad
			indices.append(b); indices.append(b + 3); indices.append(b + 4)
			indices.append(b); indices.append(b + 4); indices.append(b + 1)
			# Mid -> Outer quad
			indices.append(b + 1); indices.append(b + 4); indices.append(b + 5)
			indices.append(b + 1); indices.append(b + 5); indices.append(b + 2)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, pts, cols)
		if is_evo:
			# Twin-fan crimson echo arcs + bold bright crimson-white leading outer edge.
			draw_arc(Vector2.ZERO, r_out * 0.86, -half_angle * 0.98, half_angle * 0.98, 22,
					Color(1.0 * tint.r, 0.20 * tint.g, 0.26 * tint.b, 0.78 * fade), 2.6)
			draw_arc(Vector2.ZERO, r_out * 0.72, -half_angle * 0.90, half_angle * 0.90, 18,
					Color(0.92 * tint.r, 0.12 * tint.g, 0.18 * tint.b, 0.56 * fade), 2.0)
			draw_arc(Vector2.ZERO, r_out, -half_angle, half_angle, 24,
					Color(1.0 * tint.r, 0.68 * tint.g, 0.72 * tint.b, 1.0 * fade), 4.6 * (1.0 - 0.28 * p))
		else:
			# Crisp white-blue echo arcs + bold bright white leading outer crescent edge.
			draw_arc(Vector2.ZERO, r_out * 0.88, -half_angle * 0.96, half_angle * 0.96, 20,
					Color(0.84 * tint.r, 0.94 * tint.g, 1.0 * tint.b, 0.65 * fade), 2.0)
			draw_arc(Vector2.ZERO, r_out * 0.76, -half_angle * 0.88, half_angle * 0.88, 18,
					Color(0.72 * tint.r, 0.88 * tint.g, 1.0 * tint.b, 0.45 * fade), 1.5)
			# Crisp pure white leading outer crescent edge.
			draw_arc(Vector2.ZERO, r_out, -half_angle, half_angle, 24,
					Color(1.0 * tint.r, 1.0 * tint.g, 1.0 * tint.b, 1.0 * fade), 4.0 * (1.0 - 0.28 * p))


func _fire_holy_water() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var base_angle := randf() * TAU
	var ring_r := (205.0 if is_evolved else 88.0) * clampf(float(G.stats.get("area", 1.0)), 0.9, 1.35)
	for i in n:
		var a := base_angle + TAU * float(i) / float(maxi(n, 1))
		if n > 1:
			a += randf_range(-0.03, 0.03) if is_evolved else randf_range(-0.08, 0.08)
		var dist := ring_r * (randf_range(0.96, 1.04) if is_evolved else (randf_range(0.92, 1.08) if n > 1 else randf_range(0.75, 1.05)))
		var target := player.global_position + Vector2.from_angle(a) * dist
		var p := _spawn_proj("flask", player.global_position + Vector2(0, -8))
		p.behavior = "flask"
		p.vel = (target - p.position) / float(stats["lifetime"])
		p.vel.y -= 230.0 if is_evolved else 180.0  # arc up before gravity brings it down
		p.gravity = 560.0
		p.spin = 7.5
		p.lifetime = float(stats["lifetime"])
		p.weapon = self
	Sfx.play("holy", -8.0)


func _fire_boomerangs() -> void:
	var target := _nearest_target(620.0)
	var base_dir: Vector2 = player.aim_dir
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	for i in n:
		var dir := base_dir.rotated((i - (n - 1) * 0.5) * deg_to_rad(14.0))
		var p := _spawn_proj("boomerang_evo" if is_evolved else "boomerang", player.global_position)
		p.behavior = "boomerang"
		if is_evolved:
			p.spin = 0.0
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.rehit = float(stats["interval"])
		p.lifetime = float(stats["lifetime"]) * float(G.stats.get("duration", 1.0))
		p.knockback = float(stats["knockback"])
		p.weapon = self
	Sfx.play("shoot", -10.0, 0.2)


func _fire_bolts() -> void:
	# Fires straight at the nearest enemy; evo Arcane Torrent fires single bolts
	# rapidly (~17/sec) so each bolt overlaps the tail of the previous one.
	_spawn_single_bolt()
	if not is_evolved:
		var n := int(stats["count"]) + int(G.stats.get("echo", 0))
		if n > 1:
			_burst_kind = "bolt"
			_burst_left = n - 1
			_burst_interval = 0.09
			_burst_t = _burst_interval


func _spawn_single_bolt() -> void:
	var target := _nearest_target(640.0)
	var dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	if target != null:
		dir = (target.global_position - player.global_position).normalized()
	if is_evolved:
		dir = dir.rotated(randf_range(-0.03, 0.03))
	# Spawn one character-length away from the player with randomized scatter in that zone.
	var perp := Vector2(-dir.y, dir.x)
	var spawn_pos := player.global_position + dir * randf_range(16.0, 26.0) + perp * randf_range(-10.0, 10.0)
	var p := _spawn_proj("bolt_evo" if is_evolved else "bolt", spawn_pos)
	p.behavior = "homing"
	p.homing_speed = float(stats["speed"])
	p.vel = dir * (p.homing_speed * 0.18)
	p.damage = float(stats["damage"])
	p.pierce = int(stats["pierce"])
	p._pierce_left = p.pierce
	p.lifetime = float(stats["lifetime"])
	p.knockback = float(stats["knockback"])
	p.rotation = dir.angle()
	p.weapon = self
	Sfx.play("bolt", -14.0 if is_evolved else -10.0, 0.12 if is_evolved else 0.0)


func _fire_sawblades() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var dmg := float(stats["damage"])
	var dur := float(stats["duration"]) * float(G.stats.get("duration", 1.0))
	var interval := float(stats["interval"])
	var kb := float(stats["knockback"])
	var slow := float(stats.get("slow", 0.0))
	var rad := float(stats.get("radius", 16.0))
	var candidates: Array = []
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(player.global_position, 280.0, found)
	for e in found:
		if e != null and is_instance_valid(e) and e.alive:
			candidates.append(e)
	var pl_pos := player.global_position
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return pl_pos.distance_squared_to(a.global_position) < pl_pos.distance_squared_to(b.global_position))
	# Pick up to n well-spaced enemy targets so shurikens land on distinct clusters.
	var targets: Array[Vector2] = []
	for e in candidates:
		if targets.size() >= n:
			break
		var ep: Vector2 = e.global_position
		var too_close := false
		for tp in targets:
			if tp.distance_squared_to(ep) < 36.0 * 36.0:
				too_close = true
				break
		if not too_close:
			targets.append(ep)
	for e in candidates:
		if targets.size() >= n:
			break
		var ep: Vector2 = e.global_position
		if not targets.has(ep):
			targets.append(ep)
	var fallback_ang := randf() * TAU
	var meta: Array = DB.PROJ_SHEETS["aura_evo" if is_evolved else "aura"]
	for i in n:
		var dest: Vector2
		if i < targets.size():
			if is_evolved:
				# Evo (Tempest Star): lands directly on top of enemy clusters.
				dest = targets[i]
			else:
				# Base (Shuriken): throws out toward the enemy's direction at fixed range.
				var dir := (targets[i] - pl_pos).normalized()
				dest = pl_pos + dir * randf_range(76.0, 108.0)
		else:
			var a := fallback_ang + TAU * float(i) / float(maxi(n, 1))
			dest = pl_pos + Vector2.from_angle(a) * randf_range(76.0, 108.0)
		var sb := SawbladeNode.new()
		sb.main_ref = main
		sb.weapon_id = id
		sb.start_pos = pl_pos
		sb.target_pos = dest
		sb.damage = dmg
		sb.duration = dur
		sb.interval = interval
		sb.knockback = kb
		sb.slow = slow
		sb.pull = 45.0 if is_evolved else 0.0
		sb.radius = rad
		sb.is_evo = is_evolved
		sb.meta = meta
		sb.vis_scale = 0.78
		main.world.add_child(sb)
	Sfx.play("axe", -9.0, 0.14 if is_evolved else 0.04)


class SawbladeNode extends Node2D:
	var main_ref: Node = null
	var weapon_id := ""
	var start_pos := Vector2.ZERO
	var target_pos := Vector2.ZERO
	var damage := 10.0
	var duration := 2.6
	var interval := 0.35
	var knockback := 35.0
	var slow := 0.0
	var pull := 0.0
	var radius := 18.0
	var is_evo := false
	var meta: Array = []
	var vis_scale := 1.0
	var _t := 0.0
	var _landed := false
	var _tick_t := 0.05
	var _tick_count := 0
	var _spr: AnimatedSprite2D = null
	var _hit_buf: Array = []
	const TRAVEL := 0.28

	func _ready() -> void:
		position = start_pos
		z_index = 4
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = SpriteLib.strip_frames(str(meta[0]), str(meta[0]), int(meta[1]), int(meta[2]), int(meta[3]), float(meta[4]) * (1.25 if is_evo else 1.0), true)
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2.ONE * vis_scale
		_spr.play("fx")
		add_child(_spr)

	func _physics_process(delta: float) -> void:
		if main_ref == null or main_ref.is_frozen():
			return
		_t += delta
		if _t <= TRAVEL:
			var p := clampf(_t / TRAVEL, 0.0, 1.0)
			var ease_v := 1.0 - pow(1.0 - p, 2.5)
			position = start_pos.lerp(target_pos, ease_v)
		elif not _landed:
			_landed = true
			position = target_pos
		if _t >= TRAVEL + duration:
			Fx.poof(main_ref.fx_layer, global_position, 0.65)
			queue_free()
			return
		# Subtle scale fade-out in final 0.25 s.
		var rem := (TRAVEL + duration) - _t
		if rem < 0.25 and _spr != null:
			var k := clampf(rem / 0.25, 0.0, 1.0)
			_spr.scale = Vector2.ONE * (vis_scale * k)
		_tick_t -= delta
		if _tick_t > 0.0:
			return
		_tick_t = interval
		_hit_buf.clear()
		main_ref.grid.query_circle(global_position, radius, _hit_buf)
		if _tick_count % 3 == 0:
			main_ref.hit_breakables_circle(global_position, radius, damage)
		_tick_count += 1
		for e in _hit_buf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			Combat.hit(main_ref, e, damage, global_position, knockback, 2.0, weapon_id)
			if slow > 0.0:
				e.apply_slow(slow, 0.5)
			if pull > 0.0 and e.has_method("apply_pull"):
				e.apply_pull(global_position, pull)


func _fire_chain_lightning() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var dmg := float(stats["damage"])
	var kb := float(stats["knockback"])
	var chains := int(stats.get("chains", 0))
	var cast_range := float(stats.get("radius", 240.0)) * clampf(area, 0.9, 1.4)
	var chain_range := 115.0 * clampf(area, 0.9, 1.5)
	var pl_pos := player.global_position
	var cast_origin := pl_pos + Vector2(0.0, -10.0)

	if is_evolved:
		var spd := float(stats.get("speed", 60.0))
		var dur := float(stats.get("duration", 4.0)) * float(G.stats.get("duration", 1.0))
		var interval := float(stats.get("interval", 0.30))
		var zap_r := 125.0 * clampf(area, 0.9, 1.45)
		var first := _nearest_target(420.0)
		var base_dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
		if first != null:
			var to_f := first.global_position - pl_pos
			if to_f.length_squared() > 1.0:
				base_dir = to_f.normalized()
		var meta: Array = DB.PROJ_SHEETS["storm_orb"]
		for i in n:
			var spread := 0.0 if n == 1 else (float(i) - float(n - 1) * 0.5) * 0.55
			var orb := StormOrbNode.new()
			orb.main_ref = main
			orb.weapon_id = id
			orb.start_pos = cast_origin
			orb.dir = base_dir.rotated(spread)
			orb.speed = spd
			orb.damage = dmg
			orb.duration = dur
			orb.interval = interval
			orb.zap_radius = zap_r
			orb.chains = chains
			orb.knockback = kb
			orb.meta = meta
			orb.vis_scale = 0.92
			main.world.add_child(orb)
		Sfx.play("lightning", -10.0, 0.14)
		return

	var used: Dictionary = {}
	var any_hit := false
	for _b in n:
		_buf.clear()
		main.grid.query_circle(pl_pos, cast_range, _buf)
		var target: Node2D = null
		var best_d := INF
		for e in _buf:
			if e == null or not is_instance_valid(e) or not e.alive or used.has(e.get_instance_id()):
				continue
			var d := pl_pos.distance_squared_to(e.global_position)
			if d < best_d:
				best_d = d
				target = e
		if target == null:
			continue
		any_hit = true
		var from_pos := cast_origin
		var cur_dmg := dmg
		var cur_target := target
		for step in (1 + maxi(0, chains)):
			if cur_target == null or not is_instance_valid(cur_target) or not cur_target.alive:
				break
			used[cur_target.get_instance_id()] = true
			var to_pos := cur_target.global_position + Vector2(0.0, -6.0)
			_spawn_lightning_arc(main, from_pos, to_pos, false)
			Combat.hit(main, cur_target, cur_dmg, from_pos, kb, 2.0, id)
			from_pos = to_pos
			cur_dmg *= 0.85
			if step >= chains:
				break
			_buf.clear()
			main.grid.query_circle(cur_target.global_position, chain_range, _buf)
			var next_t: Node2D = null
			var next_d := INF
			for e in _buf:
				if e == null or not is_instance_valid(e) or not e.alive or used.has(e.get_instance_id()):
					continue
				var d := cur_target.global_position.distance_squared_to(e.global_position)
				if d < next_d:
					next_d = d
					next_t = e
			cur_target = next_t
	if any_hit:
		Sfx.play("lightning", -9.0, 0.08)


static func _spawn_lightning_arc(main_ref: Node, a: Vector2, b: Vector2, is_evo: bool) -> void:
	if main_ref == null or main_ref.fx_layer == null:
		return
	var arc := ChainLightningArc.new()
	arc.from_pt = a
	arc.to_pt = b
	arc.is_evo = is_evo
	main_ref.fx_layer.add_child(arc)


class ChainLightningArc extends Node2D:
	var from_pt := Vector2.ZERO
	var to_pt := Vector2.ZERO
	var is_evo := false
	var _pts := PackedVector2Array()
	var _t := 0.0
	const LIFE := 0.19

	func _ready() -> void:
		z_index = 9
		_build_points()

	func _build_points() -> void:
		_pts.clear()
		var seg := to_pt - from_pt
		var dist := seg.length()
		if dist < 2.0:
			_pts.append(from_pt)
			_pts.append(to_pt)
			return
		var steps := clampi(int(dist / 16.0), 4, 12)
		var perp := Vector2(-seg.y, seg.x).normalized()
		_pts.append(from_pt)
		for i in range(1, steps):
			var u := float(i) / float(steps)
			var jitter := randf_range(-10.0, 10.0) * (1.0 - absf(u - 0.5) * 0.4)
			_pts.append(from_pt.lerp(to_pt, u) + perp * jitter)
		_pts.append(to_pt)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _pts.size() < 2:
			return
		var k := clampf(1.0 - (_t / LIFE), 0.0, 1.0)
		var outer := Color(0.18, 0.72, 1.0, 0.38 * k)
		var mid := Color(0.95, 0.90, 0.35, 0.85 * k) if is_evo else Color(0.28, 0.88, 1.0, 0.90 * k)
		var core := Color(1.0, 1.0, 1.0, 0.98 * k)
		draw_polyline(_pts, outer, 6.0 * (0.65 + 0.35 * k), false)
		draw_polyline(_pts, mid, 2.8, false)
		draw_polyline(_pts, core, 1.2, false)


class StormOrbNode extends Node2D:
	var main_ref: Node = null
	var weapon_id := ""
	var start_pos := Vector2.ZERO
	var dir := Vector2.RIGHT
	var speed := 60.0
	var damage := 20.0
	var duration := 4.5
	var interval := 0.30
	var zap_radius := 125.0
	var chains := 2
	var knockback := 35.0
	var meta: Array = []
	var vis_scale := 0.92
	var _t := 0.0
	var _tick_t := 0.08
	var _spr: AnimatedSprite2D = null
	var _hit_buf: Array = []

	func _ready() -> void:
		position = start_pos
		z_index = 6
		_spr = AnimatedSprite2D.new()
		_spr.sprite_frames = SpriteLib.strip_frames(str(meta[0]), str(meta[0]), int(meta[1]), int(meta[2]), int(meta[3]), float(meta[4]), true)
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2.ONE * vis_scale
		_spr.play("fx")
		add_child(_spr)

	func _physics_process(delta: float) -> void:
		if main_ref == null or main_ref.is_frozen():
			return
		_t += delta
		position += dir * speed * delta
		if _t >= duration:
			Fx.poof(main_ref.fx_layer, global_position, 0.75)
			queue_free()
			return
		var rem := duration - _t
		if rem < 0.30 and _spr != null:
			var k := clampf(rem / 0.30, 0.0, 1.0)
			_spr.scale = Vector2.ONE * (vis_scale * k)
		_tick_t -= delta
		if _tick_t > 0.0:
			return
		_tick_t = interval
		_hit_buf.clear()
		main_ref.grid.query_circle(global_position, zap_radius, _hit_buf)
		var used: Dictionary = {}
		var cur_pos := global_position
		var cur_dmg := damage
		var hits := 0
		var max_hits := 1 + maxi(0, chains)
		while hits < max_hits:
			var best: Node2D = null
			var best_d := INF
			for e in _hit_buf:
				if e == null or not is_instance_valid(e) or not e.alive or used.has(e.get_instance_id()):
					continue
				var d := cur_pos.distance_squared_to(e.global_position)
				if d < best_d:
					best_d = d
					best = e
			if best == null:
				break
			used[best.get_instance_id()] = true
			var to_pos := best.global_position + Vector2(0.0, -6.0)
			Weapon._spawn_lightning_arc(main_ref, cur_pos, to_pos, true)
			Combat.hit(main_ref, best, cur_dmg, global_position, knockback, 2.0, weapon_id)
			if best.has_method("apply_slow"):
				best.apply_slow(0.78, 0.35)
			cur_pos = to_pos
			cur_dmg *= 0.85
			hits += 1


func _fire_void_rifts() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var dmg := float(stats["damage"])
	var dur := float(stats["duration"]) * float(G.stats.get("duration", 1.0))
	var interval := float(stats["interval"])
	var pull := float(stats.get("speed", 55.0))
	var rad := float(stats.get("radius", 68.0)) * clampf(area, 0.85, 2.1)
	var implode := stats.has("implode")
	var pl_pos := player.global_position
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(pl_pos, 280.0, found)
	var candidates: Array = []
	for e in found:
		if e != null and is_instance_valid(e) and e.alive:
			candidates.append(e)
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return pl_pos.distance_squared_to(a.global_position) < pl_pos.distance_squared_to(b.global_position))
	var targets: Array[Vector2] = []
	for e in candidates:
		if targets.size() >= n:
			break
		var ep: Vector2 = e.global_position
		var too_close := false
		for tp in targets:
			if tp.distance_squared_to(ep) < 72.0 * 72.0:
				too_close = true
				break
		if not too_close:
			targets.append(ep)
	for e in candidates:
		if targets.size() >= n:
			break
		var ep: Vector2 = e.global_position
		if not targets.has(ep):
			targets.append(ep)
	var fallback_ang := randf() * TAU
	var meta: Array = DB.PROJ_SHEETS["void_rift_evo" if is_evolved else "void_rift"]
	for i in n:
		var dest: Vector2
		if i < targets.size():
			dest = targets[i]
		else:
			var a := fallback_ang + TAU * float(i) / float(maxi(n, 1))
			dest = pl_pos + Vector2.from_angle(a) * randf_range(85.0, 125.0)
		var vr := VoidRiftNode.new()
		vr.main_ref = main
		vr.weapon_id = id
		vr.position = dest
		vr.damage = dmg
		vr.duration = dur
		vr.interval = interval
		vr.pull_strength = pull
		vr.radius = rad
		vr.implode = implode
		vr.is_evo = is_evolved
		vr.meta = meta
		main.world.add_child(vr)
	Sfx.play("lightning", -13.0, -0.25 if is_evolved else -0.15)


class VoidRiftNode extends Node2D:
	var main_ref: Node = null
	var weapon_id := ""
	var damage := 10.0
	var duration := 2.0
	var interval := 0.40
	var pull_strength := 55.0
	var radius := 68.0
	var implode := false
	var is_evo := false
	var meta: Array = []
	var _t := 0.0
	var _tick_t := 0.05
	var _hit_ids: Dictionary = {}
	var _target_scale := 1.0
	var _spr: AnimatedSprite2D = null
	var _hit_buf: Array = []

	func _ready() -> void:
		z_index = 2
		var scale_mult := 0.68 if is_evo else 0.50
		_target_scale = clampf(radius * scale_mult / float(meta[1]), 0.80, 1.85)
		_spr = AnimatedSprite2D.new()
		var anim_key := "void_rift_loop" if is_evo else "void_rift_brief"
		var anim_fps := float(meta[4]) * 1.2 if is_evo else 12.0
		_spr.sprite_frames = SpriteLib.strip_frames(anim_key, str(meta[0]), int(meta[1]), int(meta[2]), int(meta[3]), anim_fps, is_evo)
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2.ONE * (_target_scale * 0.50)
		_spr.modulate = Color(1.0, 1.0, 1.0, 0.98) if is_evo else Color(0.95, 0.90, 1.0, 0.92)
		_spr.play("fx")
		add_child(_spr)
		var tw := create_tween()
		tw.tween_property(_spr, "scale", Vector2.ONE * _target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _physics_process(delta: float) -> void:
		if main_ref == null or main_ref.is_frozen():
			return
		_t += delta
		if _spr != null:
			_spr.rotation -= delta * (2.6 if is_evo else 1.4)
		if _t >= duration:
			if implode:
				_do_implode()
			else:
				Fx.poof(main_ref.fx_layer, global_position, 0.55)
			queue_free()
			return
		var rem := duration - _t
		if rem < 0.20 and _spr != null:
			var k := clampf(rem / 0.20, 0.0, 1.0)
			_spr.scale = Vector2.ONE * (_target_scale * maxf(0.15, k))
		# Continuous visible suction toward the rift center every physics frame.
		var pull_spd := pull_strength * (1.10 if is_evo else 1.35)
		var core_r := maxf(10.0, float(meta[1]) * 0.24 * _target_scale)
		var core_r_sq := core_r * core_r
		_hit_buf.clear()
		main_ref.grid.query_circle(global_position, radius, _hit_buf)
		for e in _hit_buf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var d: float = e.global_position.distance_to(global_position)
			if d > 2.0:
				var resist := 0.35 if bool(e.get("elite")) else 1.0
				e.global_position = e.global_position.move_toward(global_position, minf(d - 1.0, pull_spd * resist * delta))
			# Base: hit each enemy once as soon as it enters the dark core (no pulsing).
			if not is_evo:
				var eid: int = e.get_instance_id()
				if not _hit_ids.has(eid) and e.global_position.distance_squared_to(global_position) <= core_r_sq:
					_hit_ids[eid] = true
					if e.has_method("apply_status"):
						e.apply_status("void", damage, weapon_id)
					Combat.hit(main_ref, e, damage, global_position, 0.0, 2.0, weapon_id)
		if not is_evo:
			return
		_tick_t -= delta
		if _tick_t > 0.0:
			return
		_tick_t = interval
		# Evo: pulse damage + void mark on enemies inside the dark singularity core.
		for e in _hit_buf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			if e.global_position.distance_squared_to(global_position) > core_r_sq:
				continue
			if e.has_method("apply_status"):
				e.apply_status("void", damage, weapon_id)
			Combat.hit(main_ref, e, damage, global_position, 0.0, 2.0, weapon_id)

	func _do_implode() -> void:
		_hit_buf.clear()
		main_ref.grid.query_circle(global_position, radius * 1.15, _hit_buf)
		var burst_dmg := damage * (2.5 if is_evo else 1.8)
		for e in _hit_buf:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			if e.has_method("apply_pull"):
				e.apply_pull(global_position, pull_strength * 1.6)
			if e.has_method("apply_status"):
				e.apply_status("void", burst_dmg, weapon_id)
			Combat.hit(main_ref, e, burst_dmg, global_position, 0.0, 2.0, weapon_id)
		# Clean magenta collapse pop (do not spawn Fx.gravity_well which uses the base void sprite).
		Fx.poof(main_ref.fx_layer, global_position, 0.95)
		Sfx.play("bomb", -11.0, 0.30)


func _fire_bow() -> void:
	var target := _nearest_target(520.0)
	var base_dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var sheet := "bow_evo" if is_evolved else "bow"
	var spd := float(stats["speed"])
	var dmg := float(stats["damage"])
	var pierce := int(stats["pierce"])
	var life := float(stats["lifetime"]) * float(G.stats.get("duration", 1.0))
	var kb := float(stats["knockback"])
	var rain := stats.has("arrow_rain")
	for i in n:
		var spread := (float(i) - float(n - 1) * 0.5) * deg_to_rad(5.5)
		var dir := base_dir.rotated(spread)
		var p := _spawn_proj(sheet, player.global_position + dir * 10.0)
		p.behavior = "linear"
		p.vel = dir * spd
		p.rotation = dir.angle()
		p.damage = dmg
		p.pierce = pierce
		p._pierce_left = pierce
		p.lifetime = life
		p.knockback = kb
		p.arrow_rain = rain
		p.scale = Vector2.ONE * (0.82 if is_evolved else 1.0)
		p.weapon = self
	Sfx.play("shoot", -8.0, 0.14 if is_evolved else 0.02)


func _fire_runestones() -> void:
	var target := _nearest_target(520.0)
	var base_dir: Vector2 = player.aim_dir.normalized() if player.aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	if target != null:
		base_dir = (target.global_position - player.global_position).normalized()
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var sheet := "runestone_evo" if is_evolved else "runestone"
	for i in n:
		var spread := (float(i) - float(n - 1) * 0.5) * deg_to_rad(18.0)
		var dir := base_dir.rotated(spread)
		var p := _spawn_proj(sheet, player.global_position + dir * 8.0)
		p.behavior = "ricochet"
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.ricochet = true
		p.ricochet_bounces = int(stats["pierce"])
		p.ricochet_overcharge = stats.has("overcharge")
		p.ricochet_split = stats.has("prism_split")
		p.ricochet_seek = is_evolved
		p.scale = Vector2.ONE * (1.0 if is_evolved else 0.72)
		p.lifetime = float(stats["lifetime"]) * float(G.stats.get("duration", 1.0))
		p.knockback = float(stats["knockback"])
		p.weapon = self
	Sfx.play("shoot", -9.0, 0.16 if is_evolved else 0.05)


func _fire_fireball() -> void:
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	var fb_scale := 1.85 if is_evolved else clampf(float(stats["area"]) * 0.85, 1.0, 1.35)
	for i in n:
		var dir := player.aim_dir.rotated((i - (n - 1) * 0.5) * deg_to_rad(10.0))
		var p := _spawn_proj("fireball_evo" if is_evolved else "fireball", player.global_position + dir * 10.0)
		p.behavior = "linear"
		p.scale = Vector2.ONE * fb_scale
		p.vel = dir * float(stats["speed"])
		p.damage = float(stats["damage"])
		p.pierce = int(stats["pierce"])
		p._pierce_left = p.pierce
		p.lifetime = float(stats["lifetime"])
		p.knockback = float(stats["knockback"])
		p.explode_radius = float(stats["aoe"])
		p.rotation = dir.angle()
		p.weapon = self
		if stats.has("trail"):
			p.trail = true
		if stats.has("ignite"):
			p.ignite = true
	Sfx.play("shoot_fire", -8.0)


# ---------------------------------------------------------------------------
# Persistent behaviors
# ---------------------------------------------------------------------------
func _rebuild_orbs() -> void:
	for o in _orbs:
		o.queue_free()
	_orbs.clear()
	_orb_rehit.clear()
	var n := int(stats["count"]) + int(G.stats.get("echo", 0))
	for i in n:
		var s := AnimatedSprite2D.new()
		var key := "orbit_evo" if is_evolved else "orbit"
		var meta: Array = DB.PROJ_SHEETS[key]
		s.sprite_frames = SpriteLib.strip_frames(key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
		s.play("fx")
		s.z_index = 4
		var sc := 1.25 * float(stats["area"]) * float(G.stats.get("area", 1.0))
		s.scale = Vector2.ONE * sc
		s.modulate = _mod_tint(0.72)
		add_child(s)
		_orbs.append(s)


func _orbit_tick(delta: float) -> void:
	var r := float(stats["radius"]) * float(G.stats.get("area", 1.0))
	var spin := float(stats["spin"])
	if stats.has("spin_mult"):
		spin *= float(stats["spin_mult"])
	_orb_angle += spin * delta
	_orb_rehit_clear_t -= delta
	if _orb_rehit_clear_t <= 0.0:
		_orb_rehit_clear_t = 5.0
		if _orb_rehit.size() > 400:
			_orb_rehit.clear()
	# Nova Pulse (Lv7): every 2.5s each orb bursts outward, damaging whatever
	# sits close to it. Turns the passive shield into an active weapon.
	if stats.has("nova"):
		_orb_nova_t -= delta
		if _orb_nova_t <= 0.0:
			_orb_nova_t = 2.8
			_orb_nova_burst()
	var now := Time.get_ticks_msec() / 1000.0
	var n := _orbs.size()
	if n == 0:
		return
	for i in n:
		var a := _orb_angle + TAU * float(i) / float(n)
		var pos := player.global_position + Vector2.from_angle(a) * r
		var orb: AnimatedSprite2D = _orbs[i]
		orb.position = to_local(pos)
		orb.rotation = 0.0
		var found: Array = _buf
		found.clear()
		main.grid.query_circle(pos, 10.0 * float(stats["area"]) * float(G.stats.get("area", 1.0)), found)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if _orb_rehit.has(eid) and float(_orb_rehit[eid]) > now:
				continue
			_orb_rehit[eid] = now + float(stats["interval"])
			Combat.hit(main, e, float(stats["damage"]), pos, float(stats["knockback"]), 2.0, id)
			Sfx.play("hit", -16.0, 0.2)


## Nova Pulse burst: damage + FX around every orb.
func _orb_nova_burst() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var burst_r := 44.0 * float(G.stats.get("area", 1.0))
	for orb in _orbs:
		if orb == null or not is_instance_valid(orb):
			continue
		var pos := to_global(orb.position)
		Fx.sparkle(main.fx_layer, pos, 1.1)
		var found: Array = _buf
		found.clear()
		main.grid.query_circle(pos, burst_r, found)
		for e in found:
			if e == null or not is_instance_valid(e) or not e.alive:
				continue
			var eid: int = e.get_instance_id()
			if _orb_rehit.has(eid) and float(_orb_rehit[eid]) > now:
				continue
			_orb_rehit[eid] = now + 0.25
			Combat.hit(main, e, float(stats["damage"]) * 0.6, pos, float(stats["knockback"]), 2.0, id)
	Sfx.play("hit", -14.0, 0.25)


func _rebuild_aura() -> void:
	var aura_key := "aura_evo" if is_evolved else "aura"
	if _aura_sprite == null:
		_aura_sprite = AnimatedSprite2D.new()
		var meta: Array = DB.PROJ_SHEETS[aura_key]
		_aura_sprite.sprite_frames = SpriteLib.strip_frames(aura_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_aura_sprite.play("fx")
		_aura_sprite.modulate = Color(1, 1, 1, 0.55)
		_aura_evo_shown = is_evolved
		# Absolute z -1 sits strictly above Ground (-2) and below World entities
		# (enemies at 0, pickups at 1, player/boss/props at 2).
		_aura_sprite.z_as_relative = false
		_aura_sprite.z_index = -1
		add_child(_aura_sprite)
	elif _aura_evo_shown != is_evolved:
		_aura_evo_shown = is_evolved
		var meta: Array = DB.PROJ_SHEETS[aura_key]
		_aura_sprite.sprite_frames = SpriteLib.strip_frames(aura_key, meta[0], meta[1], meta[2], meta[3], meta[4], true)
		_aura_sprite.play("fx")


func _aura_tick(delta: float) -> void:
	var r := float(stats["radius"]) * float(stats["area"]) * float(G.stats.get("area", 1.0))
	_aura_sprite.scale = Vector2.ONE * (r * 2.0 / float(DB.PROJ_SHEETS["aura"][1]))
	_aura_t -= delta
	# Holy Burst (Lv3): periodic radiant burst dealing bonus holy damage to
	# every foe inside the field (no knockback).
	if stats.has("holy_burst"):
		_aura_pulse_t -= delta
		if _aura_pulse_t <= 0.0:
			_aura_pulse_t = 2.2
			var burst_dmg := float(stats["damage"]) * 1.6
			var burst: Array = _buf
			burst.clear()
			main.grid.query_circle(player.global_position, r, burst)
			main.hit_breakables_circle(player.global_position, r, burst_dmg)
			for e in burst:
				if e == null or not is_instance_valid(e) or not e.alive:
					continue
				Combat.hit(main, e, burst_dmg, player.global_position, 0.0, 2.0, id)
			Fx.sparkle(main.fx_layer, player.global_position, clampf(r / 30.0, 0.8, 2.0))
			Sfx.play("holy", -14.0, 0.25)
	if _aura_t > 0.0:
		return
	_aura_t = float(stats["interval"])
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(player.global_position, r, found)
	main.hit_breakables_circle(player.global_position, r, float(stats["damage"]))
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, float(stats["damage"]), player.global_position, float(stats["knockback"]), 2.0, id)
		if stats.has("slow") and e.has_method("apply_slow"):
			# Holy Ground (Lv5): foes inside the field trudge along.
			e.apply_slow(float(stats["slow"]), 0.7)
	# Gentle pulse so the field reads as active (base Halo stays bright and crisp over tiles).
	var pulse := (0.55 + 0.18 * absf(sin(G.run_time * 3.0))) if is_evolved else (0.78 + 0.17 * absf(sin(G.run_time * 3.0)))
	var mt := _mod_tint(0.75)
	_aura_sprite.modulate = Color(mt.r, mt.g, mt.b, pulse)


# ---------------------------------------------------------------------------
# Javelin (persistent two-phase hover + straight-line dash attacker)
# ---------------------------------------------------------------------------
func _rebuild_javelins() -> void:
	if _jav_tex_idle == null:
		_jav_tex_idle = load(str(DB.PROJ_SHEETS["javelin"][0]))
	if _jav_tex_atk == null:
		_jav_tex_atk = load(str(DB.PROJ_SHEETS["javelin_attack"][0]))
	if _jav_tex_evo_atk == null:
		_jav_tex_evo_atk = load(str(DB.PROJ_SHEETS["javelin_evo_attack"][0]))
	var is_laser: bool = is_evolved or stats.has("laser_dash")
	var idle_tex: Texture2D = _jav_tex_atk if is_laser else _jav_tex_idle
	var target_n := int(stats["count"])
	var sc := float(stats["area"]) * float(G.stats.get("area", 1.0))
	# Trim excess javelins if level was lowered (e.g. during tests).
	while _javelins.size() > target_n:
		var old: Dictionary = _javelins.pop_back()
		var sp: Sprite2D = old.get("sprite")
		if sp != null and is_instance_valid(sp):
			sp.queue_free()
	# Add new javelins until we reach count.
	var base_pos := player.global_position if player != null else global_position
	while _javelins.size() < target_n:
		var idx := _javelins.size()
		var sp := Sprite2D.new()
		sp.texture = idle_tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.top_level = true
		sp.z_as_relative = false
		sp.z_index = 5
		var off := _javelin_reset_offset(idx)
		sp.global_position = base_pos + off
		sp.scale = Vector2.ONE * sc
		add_child(sp)
		_javelins.append({
			"sprite": sp,
			"attacking": false,
			"targets": [],
			"angle": Vector2.RIGHT,
			"reset_pos": base_pos + off,
			"attack_t": 0.45 + float(idx) * 0.55,
			"dash_t": 0.0,
			"reset_t": 3.0,
			"hit_ids": {},
			"tween": null,
		})
	# Keep scale & resting texture in sync for existing javelins.
	for j in _javelins:
		var sp: Sprite2D = j["sprite"]
		if sp != null and is_instance_valid(sp):
			sp.scale = Vector2.ONE * sc
			if not bool(j["attacking"]):
				sp.texture = idle_tex
				sp.modulate = Color.WHITE


func _javelin_reset_offset(idx: int) -> Vector2:
	var dirs := [Vector2(50.0, 0.0), Vector2(-50.0, 0.0), Vector2(0.0, 50.0), Vector2(0.0, -50.0)]
	return dirs[(randi() + idx) % 4]


func _javelin_tick(delta: float) -> void:
	if _javelins.is_empty():
		return
	var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
	var spd := float(stats["speed"])
	var hit_r := 12.0 * area
	var is_laser: bool = is_evolved or stats.has("laser_dash")
	for i in _javelins.size():
		var j: Dictionary = _javelins[i]
		var sp: Sprite2D = j["sprite"]
		if sp == null or not is_instance_valid(sp):
			continue
		sp.scale = Vector2.ONE * area
		if bool(j["attacking"]):
			# Attack phase: dash in a straight line piercing every enemy hit.
			var ang: Vector2 = j["angle"]
			var prev_pos := sp.global_position
			sp.global_position += ang * spd * delta
			var step_dist := prev_pos.distance_to(sp.global_position)
			var steps := maxi(1, int(ceil(step_dist / maxf(hit_r * 0.75, 8.0))))
			var hit_ids: Dictionary = j["hit_ids"]
			for s_i in range(1, steps + 1):
				var sample_pos := prev_pos.lerp(sp.global_position, float(s_i) / float(steps))
				var found: Array = _buf
				found.clear()
				main.grid.query_circle(sample_pos, hit_r, found)
				main.hit_breakables_circle(sample_pos, hit_r, float(stats["damage"]))
				for e in found:
					if e == null or not is_instance_valid(e) or not e.alive:
						continue
					var eid: int = e.get_instance_id()
					if hit_ids.has(eid):
						continue
					hit_ids[eid] = true
					Combat.hit(main, e, float(stats["damage"]), sample_pos, float(stats["knockback"]), 2.0, id)
			if is_laser:
				_javelin_update_laser(j, sp.global_position)
			j["dash_t"] = float(j["dash_t"]) - delta
			if float(j["dash_t"]) <= 0.0:
				_javelin_release_laser(j)
				var targets: Array = j["targets"]
				if not targets.is_empty():
					targets.remove_at(0)
				if not targets.is_empty():
					if stats.has("jav_burst"):
						_javelin_turn_burst(sp.global_position, area)
					_javelin_begin_dash(j)
				else:
					_javelin_end_attack(j)
		else:
			# Idle / follow phase: hover around the player and wait for cooldown.
			sp.modulate = Color.WHITE
			j["reset_t"] = float(j["reset_t"]) - delta
			if float(j["reset_t"]) <= 0.0:
				j["reset_t"] = 3.0
				j["reset_pos"] = player.global_position + _javelin_reset_offset(i)
			var reset_pos: Vector2 = j["reset_pos"]
			var dist_from_player := sp.global_position.distance_to(player.global_position)
			var ret_spd := (spd * 0.55 if is_laser else spd) if dist_from_player > 260.0 else (120.0 if is_laser else 35.0)
			if sp.global_position.distance_to(reset_pos) > 2.0:
				sp.global_position += sp.global_position.direction_to(reset_pos) * ret_spd * delta
			if dist_from_player > 1.0:
				sp.rotation = sp.global_position.direction_to(player.global_position).angle() + deg_to_rad(45.0)
			j["attack_t"] = float(j["attack_t"]) - delta
			if float(j["attack_t"]) <= 0.0:
				_javelin_start_attack(j)


func _javelin_start_attack(j: Dictionary) -> void:
	var on_screen: Array = main.enemies_on_screen(40)
	if on_screen.is_empty():
		j["attack_t"] = 0.4
		return
	var targets: Array = j["targets"]
	targets.clear()
	var n_paths := maxi(1, int(stats["paths"]))
	var last_e: Node2D = null
	for _k in n_paths:
		var pick: Node2D = on_screen[randi() % on_screen.size()]
		if on_screen.size() > 1 and pick == last_e:
			pick = on_screen[(on_screen.find(pick) + 1) % on_screen.size()]
		last_e = pick
		targets.append(pick.global_position)
	j["attacking"] = true
	var sp: Sprite2D = j["sprite"]
	var is_laser: bool = is_evolved or stats.has("laser_dash")
	sp.texture = _jav_tex_evo_atk if is_laser else _jav_tex_atk
	_javelin_begin_dash(j)


func _javelin_begin_dash(j: Dictionary) -> void:
	var sp: Sprite2D = j["sprite"]
	var targets: Array = j["targets"]
	var tgt: Vector2 = targets[0]
	var ang := sp.global_position.direction_to(tgt)
	if ang.length_squared() < 0.001:
		ang = Vector2.RIGHT
	var is_laser: bool = is_evolved or stats.has("laser_dash")
	var spd := float(stats["speed"])
	j["angle"] = ang
	if is_laser:
		j["dash_t"] = clampf((sp.global_position.distance_to(tgt) + 120.0) / maxf(spd, 1.0), 0.14, 0.34)
		sp.modulate = Color.WHITE
		var area := float(stats["area"]) * float(G.stats.get("area", 1.0))
		_javelin_spawn_laser(j, sp.global_position, area)
	else:
		j["dash_t"] = 0.90
		sp.modulate = Color.WHITE
	(j["hit_ids"] as Dictionary).clear()
	var prev_tw = j.get("tween")
	if prev_tw is Tween and prev_tw.is_valid():
		prev_tw.kill()
	var tw := create_tween()
	var target_rot := ang.angle() + deg_to_rad(45.0)
	var rot_dur := 0.04 if is_laser else 0.2
	tw.tween_property(sp, "rotation", target_rot, rot_dur).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	j["tween"] = tw
	Sfx.play("shoot", -9.0 if is_laser else -10.0, 0.45 if is_laser else 0.25)


func _javelin_end_attack(j: Dictionary) -> void:
	_javelin_release_laser(j)
	j["attacking"] = false
	var sp: Sprite2D = j["sprite"]
	var is_laser: bool = is_evolved or stats.has("laser_dash")
	if sp != null and is_instance_valid(sp):
		sp.texture = _jav_tex_atk if is_laser else _jav_tex_idle
		sp.modulate = Color.WHITE
	var cd_mult := player.cooldown_mult() if player != null and player.has_method("cooldown_mult") else 1.0
	j["attack_t"] = float(stats["cooldown"]) * float(G.stats.get("cooldown", 1.0)) * cd_mult


func _javelin_spawn_laser(j: Dictionary, origin: Vector2, area: float) -> void:
	_javelin_release_laser(j)
	if main == null or main.fx_layer == null:
		return
	var outer := Line2D.new()
	outer.width = 9.0 * area
	outer.default_color = Color(0.35, 0.85, 1.0, 0.65)
	outer.begin_cap_mode = Line2D.LINE_CAP_ROUND
	outer.end_cap_mode = Line2D.LINE_CAP_ROUND
	outer.z_index = 6
	outer.points = PackedVector2Array([origin, origin])
	main.fx_layer.add_child(outer)

	var core := Line2D.new()
	core.width = 3.5 * area
	core.default_color = Color(1.0, 1.0, 1.0, 0.98)
	core.begin_cap_mode = Line2D.LINE_CAP_ROUND
	core.end_cap_mode = Line2D.LINE_CAP_ROUND
	core.z_index = 7
	core.points = PackedVector2Array([origin, origin])
	main.fx_layer.add_child(core)

	j["beam_outer"] = outer
	j["beam_core"] = core


func _javelin_update_laser(j: Dictionary, tip: Vector2) -> void:
	var outer = j.get("beam_outer")
	if outer is Line2D and is_instance_valid(outer) and outer.get_point_count() >= 2:
		outer.set_point_position(1, tip)
	var core = j.get("beam_core")
	if core is Line2D and is_instance_valid(core) and core.get_point_count() >= 2:
		core.set_point_position(1, tip)


func _javelin_release_laser(j: Dictionary) -> void:
	for k in ["beam_outer", "beam_core"]:
		var ln = j.get(k)
		if ln is Line2D and is_instance_valid(ln):
			var line: Line2D = ln
			var tw := line.create_tween()
			tw.set_parallel(true)
			tw.tween_property(line, "modulate:a", 0.0, 0.22)
			tw.tween_property(line, "width", 0.5, 0.22)
			tw.chain().tween_callback(line.queue_free)
		j.erase(k)


## Lv6 shockwave emitted when a javelin snaps to its next target.
func _javelin_turn_burst(pos: Vector2, area: float) -> void:
	var burst_r := 42.0 * area
	var burst_dmg := float(stats["damage"]) * 0.75
	Fx.sparkle(main.fx_layer, pos, clampf(area, 0.9, 1.8))
	var found: Array = _buf
	found.clear()
	main.grid.query_circle(pos, burst_r, found)
	main.hit_breakables_circle(pos, burst_r, burst_dmg)
	for e in found:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit(main, e, burst_dmg, pos, float(stats["knockback"]) * 0.5, 2.0, id)
	Sfx.play("hit", -14.0, 0.3)
