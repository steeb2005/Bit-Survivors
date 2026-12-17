class_name EnemySpawner
extends Node
## Drives the run: sectioned spawn waves, one-shot events, elites, boss
## schedule, global difficulty scaling. Calls into Main to actually spawn.
##
## The run is split into eras (DB.SPAWN_SECTIONS): early trash gives way to
## tougher foes, the weakest ids drop out, and the endgame is made of the
## strongest enemies plus elites and bosses. Each wave enters from one side
## of the screen, Vampire Survivors style.

var main: Node = null

var _map_id := ""
var _events: Array = []
var _sorted_bosses: Array = []
var _event_idx := 0
var _boss_idx := 0
var _elite_t := 45.0
var _wave_t := 0.0
var _wave_angle := 0.0
var _section_id := ""
var _section_start_t := 0.0
var _final_phase_t := 0.0
var _rand_event_t := 55.0
var _last_rand_event := ""
var _shrine_t := 115.0
var _endless_boss_t := 0.0
var _endless_boss_idx := 0
var _endless_loop_t := 300.0


func setup(p_main: Node) -> void:
	main = p_main
	_map_id = G.current_map_id()
	_events = DB.events_for_map(_map_id)
	_sorted_bosses = DB.boss_schedule_for_map(_map_id).duplicate(true)
	_event_idx = 0
	_boss_idx = 0
	_elite_t = 45.0
	_wave_t = 0.0
	_section_id = ""
	_section_start_t = 0.0
	_final_phase_t = 0.0
	_rand_event_t = randf_range(50.0, 68.0)
	_last_rand_event = ""
	_shrine_t = randf_range(105.0, 135.0)
	_endless_boss_t = 0.0
	_endless_boss_idx = 0
	_endless_loop_t = 300.0


func start_endless() -> void:
	_endless_boss_idx = 0
	_endless_boss_t = 90.0
	_endless_loop_t = 300.0
	_elite_t = 18.0
	_rand_event_t = 35.0
	_final_phase_t = 10.0


## Called on Gauntlet stage transitions to adopt the new map's roster & events
## while keeping the run clock and player build intact.
func reset_for_map(new_map_id: String) -> void:
	_map_id = new_map_id
	_events = DB.events_for_map(_map_id)
	_sorted_bosses = DB.boss_schedule_for_map(_map_id).duplicate(true)
	_event_idx = 0
	var t := G.run_time
	while _event_idx < _events.size() and float(_events[_event_idx]["t"]) < t:
		_event_idx += 1
	_boss_idx = 0
	_section_id = ""
	_wave_t = 1.2
	_elite_t = 28.0
	_rand_event_t = randf_range(40.0, 60.0)
	_shrine_t = randf_range(55.0, 80.0)


func _physics_process(delta: float) -> void:
	if main == null or main.game_over or main.won or main.spawn_cinematic_active:
		return
	var t := G.run_time
	var minute := G.effective_run_minute()
	var section: Dictionary = DB.section_for_minute(minute, _map_id)

	# Era change: adopt the new roster, give the player a short breather and
	# tighten the elite cadence to the new section.
	if str(section["id"]) != _section_id:
		_section_id = str(section["id"])
		_section_start_t = t
		_wave_t = 0.8
		_elite_t = minf(_elite_t, maxf(5.0, float(section.get("elite_every", 60.0))))

	# Waves. One line per era -- the old timeline stacked four active lines
	# on top of each other, which is what produced the late-game walls.
	var span := maxf(1.0, float(section["end"]) - float(section["start"]))
	var progress := clampf((minute - float(section["start"])) / span, 0.0, 1.0)
	var interval := float(section["interval"]) * (1.0 - 0.15 * progress)
	if main.is_blood_moon():
		interval *= 0.60
	_wave_t -= delta
	if _wave_t <= 0.0:
		_wave_t = interval
		_spawn_wave(section, t)

	# One-shot events.
	while _event_idx < _events.size() and t >= float(_events[_event_idx]["t"]):
		_run_event(_events[_event_idx])
		_event_idx += 1

	# Periodic random events (flyby flocks, pincer ambushes, Blood Moon).
	_rand_event_t -= delta
	if _rand_event_t <= 0.0:
		if main.active_boss != null or main.enemies.size() >= DB.MAX_ENEMIES - 30:
			_rand_event_t = 15.0
		else:
			_trigger_random_event(section)
			_rand_event_t = randf_range(38.0, 56.0) if G.endless else randf_range(55.0, 80.0)

	# Periodic World Shrines every 105-135s (max 1 active, skipped while boss is active).
	_shrine_t -= delta
	if _shrine_t <= 0.0:
		if main.active_boss != null or (main.active_shrine != null and is_instance_valid(main.active_shrine)):
			_shrine_t = 15.0
		else:
			main.spawn_shrine()
			_shrine_t = randf_range(105.0, 135.0)

	# Boss schedule (waits if a boss is still alive).
	# In Gauntlet mode, bosses are awakened exclusively by touching Monoliths.
	if not G.endless:
		if not G.is_gauntlet() and _boss_idx < _sorted_bosses.size() and t >= float(_sorted_bosses[_boss_idx]["t"]) and main.active_boss == null:
			main.spawn_boss(str(_sorted_bosses[_boss_idx]["id"]))
			_boss_idx += 1
	else:
		# Endless loop escalation every 5 minutes.
		_endless_loop_t -= delta
		if _endless_loop_t <= 0.0:
			_endless_loop_t = 300.0
			G.endless_loop += 1
			if main.hud != null:
				main.hud.set_endless_loop(G.endless_loop)
				main.hud.banner(L.f("banner.endless_loop_fmt", [G.endless_loop]), UiText.COL_GOLD)
		# Looping bosses every 3 minutes (faster on higher loops).
		if main.active_boss == null:
			_endless_boss_t -= delta
			if _endless_boss_t <= 0.0:
				var boss_id := _pick_endless_boss_id()
				main.spawn_boss(boss_id)
				_endless_boss_idx += 1
				_endless_boss_t = maxf(90.0, 180.0 - 15.0 * float(G.endless_loop - 1))

	# Elites punctuate the run; the cadence comes from the current section.
	var elite_every := float(section.get("elite_every", 0.0))
	if elite_every > 0.0 and t > 120.0:
		if G.endless:
			elite_every = maxf(14.0, elite_every * maxf(0.45, 1.0 - 0.12 * float(G.endless_loop)))
		_elite_t -= delta
		if _elite_t <= 0.0:
			_elite_t = elite_every
			var elite_cnt := 1 + mini(2, int(float(G.endless_loop) / 2.0)) if G.endless else 1
			for _i in elite_cnt:
				_spawn_elite(section)

	# Endgame pressure after the final boss appears (and throughout Endless):
	# a steady stream of the strongest mobs, not a wall of weak ones.
	if (t >= 900.0 and main.active_boss != null) or G.endless:
		_final_phase_t -= delta
		if _final_phase_t <= 0.0:
			_final_phase_t = maxf(8.0, 15.0 - float(G.endless_loop) * 1.2) if G.endless else 15.0
			var pool := DB.section_pool(section, t - _section_start_t)
			var batch := 5 + mini(4, G.endless_loop) if G.endless else 5
			_spawn_batch(pool, batch, 0.0, DB.section_scale(section), true)


func _pick_endless_boss_id() -> String:
	if G.endless_loop <= 1 and not _sorted_bosses.is_empty():
		return str(_sorted_bosses[_endless_boss_idx % _sorted_bosses.size()]["id"])
	var all_ids := DB.BOSSES.keys()
	if all_ids.is_empty():
		return "Demon_Lord"
	return str(all_ids[randi() % all_ids.size()])


## One wave: every enemy of the batch enters from the same side of the
## screen, spread along an arc just outside the view.
func _spawn_wave(section: Dictionary, t: float) -> void:
	var pool: Array = DB.section_pool(section, t - _section_start_t)
	if pool.is_empty():
		return
	_spawn_batch(pool, int(section.get("batch", 1)), 0.0, DB.section_scale(section), true)


func _spawn_batch(pool: Array, batch: int, warmup: float, scale: Dictionary, wave_side := false) -> void:
	if pool.is_empty() or main.enemies.size() >= DB.MAX_ENEMIES:
		return
	var room: int = DB.MAX_ENEMIES - int(main.enemies.size())
	var count: int = mini(batch, room)
	if count <= 0:
		return
	if wave_side:
		_wave_angle = randf() * TAU
	for i in count:
		var id: String = str(pool[randi() % pool.size()])
		var pos: Vector2
		if wave_side:
			# Spread the batch along a short arc just outside the view.
			var spread := (float(i) - float(count - 1) * 0.5) * 0.13
			pos = _edge_pos(_wave_angle + spread)
		else:
			pos = main.ring_pos(0.0)
		main.spawn_enemy(id, pos, false, warmup, scale)


## A point just outside the visible rectangle, in the given direction.
## Spawning at the screen edge (instead of a fixed ring) keeps the walk-in
## time short and makes the wave read as "enemies coming from that side".
func _edge_pos(angle: float) -> Vector2:
	var half: Vector2 = main.view_half()
	var dir := Vector2.from_angle(angle)
	var tx := half.x / maxf(0.001, absf(dir.x))
	var ty := half.y / maxf(0.001, absf(dir.y))
	var t := minf(tx, ty) + 52.0
	return main.view_center() + dir * t


## One elite from the current era's roster (preferring dedicated map elites
## when available), closing in from the edge.
func _spawn_elite(section: Dictionary) -> void:
	if main.enemies.size() >= DB.MAX_ENEMIES:
		return
	var dedicated: Array = section.get("dedicated_elites", [])
	var roster: Array = DB.section_roster(section)
	var id := ""
	if not dedicated.is_empty() and (roster.is_empty() or randf() < 0.65):
		id = str(dedicated[randi() % dedicated.size()])
	elif not roster.is_empty():
		id = str(roster[randi() % roster.size()])
	if id.is_empty():
		return
	var scale: Dictionary = DB.section_scale(section)
	var elite_scale: Dictionary = DB.section_elite_scale(section)
	main.spawn_enemy(id, _edge_pos(randf() * TAU), true, 0.0, scale, elite_scale)
	main.hud.toast(L.f("banner.elite_fmt", [id.replace("_", " ").to_upper()]))


## Force a wave right now (used by the headless enemy test).
func debug_spawn_wave(map_id := "") -> void:
	var mid := map_id if not map_id.is_empty() else _map_id
	var section: Dictionary = DB.section_for_minute(float(G.run_time) / 60.0, mid)
	_spawn_wave(section, G.run_time)


## Sync spawner state after a dev time-skip (F6) so the era, spawn rate,
## carry-over roster, elite cadence, one-shot events and boss schedule match
## normal progression at `t` without dumping skipped past events all at once.
func sync_to_time(t: float) -> void:
	var minute := t / 60.0
	var section: Dictionary = DB.section_for_minute(minute, _map_id)
	_section_id = str(section["id"])
	_section_start_t = float(section.get("start", 0.0)) * 60.0
	_wave_t = minf(_wave_t, 0.5)
	var elite_every := float(section.get("elite_every", 60.0))
	if elite_every > 0.0:
		_elite_t = minf(_elite_t, maxf(5.0, elite_every))
	while _event_idx < _events.size() and float(_events[_event_idx]["t"]) <= t:
		_event_idx += 1
	while _boss_idx < _sorted_bosses.size() and float(_sorted_bosses[_boss_idx]["t"]) < t:
		var b_id := str(_sorted_bosses[_boss_idx]["id"])
		if bool(DB.BOSSES.get(b_id, {}).get("final", false)):
			break
		_boss_idx += 1
	if t >= 900.0:
		_final_phase_t = 0.0
	_rand_event_t = minf(_rand_event_t, 20.0)


func _trigger_random_event(section: Dictionary) -> void:
	var roll := randf()
	var pick := "flyby"
	if roll < 0.50:
		pick = "flyby"
	elif roll < 0.80:
		pick = "pincer"
	else:
		pick = "blood_moon"
	# Avoid firing the same non-flyby event twice in a row or stacking Blood Moon.
	if pick == "blood_moon" and (main.is_blood_moon() or _last_rand_event == "blood_moon"):
		pick = "flyby"
	elif pick == "pincer" and _last_rand_event == "pincer":
		pick = "flyby"
	_last_rand_event = pick
	match pick:
		"flyby":
			var fb: Dictionary = DB.MAP_FLYBY_EVENTS.get(_map_id, DB.MAP_FLYBY_EVENTS["Dungeon"])
			main.spawn_event_flyby(str(fb["id"]), int(fb["count"]), str(fb["banner"]))
		"pincer":
			var pool: Array = section.get("pool", [])
			if not pool.is_empty():
				var id := str(pool[randi() % pool.size()])
				main.spawn_event_pincer(id, 18)
		"blood_moon":
			main.start_blood_moon(18.0)


func _run_event(ev: Dictionary) -> void:
	match str(ev["type"]):
		"ring":
			main.spawn_event_ring(str(ev["id"]), int(ev["count"]))
		"rush":
			main.spawn_event_rush(str(ev["id"]), int(ev["count"]))
		"swarm":
			main.spawn_event_swarm(str(ev["id"]), int(ev["count"]))
		"boss":
			if main.active_boss == null:
				main.spawn_boss(str(ev["id"]))
		"goblin":
			main.spawn_event_goblin()
		"fountain":
			main.spawn_event_fountain()
		"elite_wave":
			main.spawn_event_elite_wave(int(ev.get("count", 3)))
