class_name GroundPool
extends Node2D
## Holy Water / Fireball flame pool: ticks AoE damage while it burns.
## Flames are batch-drawn via draw_texture_rect_region() (zero child
## AnimatedSprite2D nodes) at the sheet's native 10 fps for minimal overhead
## even when many evolved pools overlap with large crowds.

static var _tex_cache: Dictionary = {}

var main: Node = null
var radius := 34.0
var damage := 7.0
var interval := 0.4
var duration := 3.5
var knockback := 0.0
var slow := 0.0
var creep_speed := 0.0
var weapon_id := ""

var _t := 0.25
var _life := 0.0
var _anim_t := 0.0
var _tick_count := 0
var _creep_t := 0.0
var _creep_dir := Vector2.ZERO
var _hit_buf: Array = []
var _near_buf: Array = []
var _is_holy_pool := false
var _tex: Texture2D = null
var _cell_w := 16.0
var _cell_h := 24.0
var _frame_count := 6
var _fps := 10.0
var _flames: Array = []  # [{pos, scale, flip, frame_off, speed, col}]


static func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]


func setup(p_main: Node, pos: Vector2, p_radius: float, p_damage: float, p_interval: float, p_duration: float, kb: float, p_slow := 0.0, p_creep := 0.0, _p_unused := 0.0, p_sheet_key := "holy_flames") -> void:
	main = p_main
	position = pos
	radius = p_radius
	damage = p_damage
	interval = p_interval
	# Slight duration jitter so a 7-pool evo ring doesn't expire on the exact same frame.
	duration = p_duration + (randf_range(-0.08, 0.08) if p_duration > 1.0 else 0.0)
	knockback = kb
	slow = p_slow
	creep_speed = p_creep
	_life = 0.0
	_anim_t = 0.0
	_tick_count = 0
	# Stagger initial damage tick across pools so simultaneous flasks don't
	# run all spatial-grid queries and hits on the exact same physics frame.
	_t = randf_range(0.05, maxf(interval, 0.1))
	_creep_t = 0.0
	_creep_dir = Vector2.ZERO
	_flames.clear()

	var sheet_key := p_sheet_key if DB.PROJ_SHEETS.has(p_sheet_key) else "holy_flames"
	_is_holy_pool = (sheet_key == "holy_flames" or sheet_key == "holy_flames_evo")
	var meta: Array = DB.PROJ_SHEETS[sheet_key]
	_tex = _get_tex(str(meta[0]))
	_cell_w = float(meta[1])
	_cell_h = float(meta[2])
	_frame_count = maxi(1, int(meta[3]))
	_fps = maxf(1.0, float(meta[4]))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var total := 0
	var max_r_frac := 0.72
	var sep_frac := 0.42
	if _is_holy_pool:
		total = clampi(int(round(radius * 0.36)), 10, 16)
		max_r_frac = 0.96
		sep_frac = 0.26
	else:
		total = 3 if radius <= 22.0 else (7 if radius >= 44.0 else 5)

	var positions := _scatter_positions(total, max_r_frac, sep_frac)
	var base_s := clampf(radius / 52.0, 0.72, 0.95) if _is_holy_pool else clampf(radius / 42.0, 0.65, 1.1)
	for i in positions.size():
		var sc: float
		var col: Color
		if _is_holy_pool:
			var is_medium := (i % 3 == 0)
			sc = base_s * (randf_range(0.52, 0.68) if is_medium else randf_range(0.32, 0.46))
			col = Color(0.95, 1.0, 1.1, randf_range(0.42, 0.64) if is_medium else randf_range(0.30, 0.52))
		else:
			sc = base_s * randf_range(0.68, 1.22)
			col = Color(1.0, 1.0, 1.0, randf_range(0.85, 1.0))
		_flames.append({
			"pos": positions[i],
			"scale": sc,
			"flip": randf() < 0.5,
			"frame_off": randi() % _frame_count,
			"speed": randf_range(0.75, 1.35),
			"col": col,
		})
	queue_redraw()
	# z 0 keeps the flames above the Ground tiles (world draws after ground at
	# equal z) and y-sorted with enemies, but below pickups (1) and player (2).
	z_index = 0


## Organic random scatter inside the circular AoE with minimum spacing so flames
## do not clump on top of each other, sorted by Y so nearer flames draw in front.
func _scatter_positions(total: int, max_r_frac := 0.72, sep_frac := 0.42) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	var min_sep := radius * sep_frac
	for i in total:
		var best := Vector2.ZERO
		var best_dist := -1.0
		for _try in 8:
			var r := radius * sqrt(randf_range(0.02, max_r_frac))
			var cand := Vector2.from_angle(randf() * TAU) * r
			var nearest := 1e9
			for p in positions:
				nearest = minf(nearest, cand.distance_to(p))
			if nearest >= min_sep:
				best = cand
				break
			if nearest > best_dist:
				best_dist = nearest
				best = cand
		positions.append(best)
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	return positions


func _draw() -> void:
	if _is_holy_pool:
		draw_circle(Vector2.ZERO, radius, Color(0.50, 0.70, 0.96, 0.22))
	if _tex == null:
		return
	for f in _flames:
		var frame := (int(floor(_life * _fps * float(f["speed"]))) + int(f["frame_off"])) % _frame_count
		var sc: float = float(f["scale"])
		var dw := _cell_w * sc
		var dh := _cell_h * sc
		var pos: Vector2 = f["pos"]
		# Anchor like AnimatedSprite2D with offset = (0, -10).
		var dst := Rect2(pos.x - dw * 0.5, pos.y - dh * 0.5 - 10.0 * sc, dw, dh)
		var src := Rect2(float(frame) * _cell_w, 0.0, -_cell_w if bool(f["flip"]) else _cell_w, _cell_h)
		draw_texture_rect_region(_tex, dst, src, f["col"])


func _physics_process(delta: float) -> void:
	_life += delta
	if _life >= duration:
		Fx.poof(main.fx_layer, global_position, 0.9)
		queue_free()
		return
	# Step flame animation at ~10 fps (matching the sheet's native fps).
	_anim_t -= delta
	if _anim_t <= 0.0:
		_anim_t = 0.10
		queue_redraw()
	if creep_speed > 0.0 and main != null and not main.is_frozen():
		_creep_t -= delta
		if _creep_t <= 0.0:
			_creep_t = 0.25
			var target: Node2D = main.grid.nearest_into(global_position, 220.0, _near_buf)
			if target != null and is_instance_valid(target):
				var to_t := target.global_position - global_position
				_creep_dir = to_t.normalized() if to_t.length_squared() > 16.0 else Vector2.ZERO
			else:
				_creep_dir = Vector2.ZERO
		if _creep_dir != Vector2.ZERO:
			position += _creep_dir * creep_speed * delta
	_t -= delta
	if _t > 0.0 or main == null:
		return
	_t = interval
	_hit_buf.clear()
	main.grid.query_circle(global_position, radius, _hit_buf)
	# Only check breakables on the first tick and every 4th tick thereafter.
	if _tick_count % 4 == 0:
		main.hit_breakables_circle(global_position, radius, damage)
	_tick_count += 1
	var nums_shown := 0
	for e in _hit_buf:
		if e != null and is_instance_valid(e) and e.alive:
			var show_n := nums_shown < 3
			Combat.hit(main, e, damage, global_position, knockback, 2.0, weapon_id, show_n)
			if show_n:
				nums_shown += 1
			if slow > 0.0:
				e.apply_slow(slow, 0.7)
