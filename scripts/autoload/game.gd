extends Node
## Autoload "G" â€” global game state, run stats, meta-progression, save data, input map.

signal xp_changed(xp: int, needed: int)
signal leveled_up(level: int)
signal gold_changed
signal kills_changed
signal stats_changed
signal elements_changed
signal cheats_changed(enabled: bool)
signal run_ended(win: bool)
signal meta_changed

const SAVE_PATH := "user://savegame.cfg"

# --- Run state ---
var hero_id := "Knight"
var run_active := false
var run_time := 0.0
var level := 1
var xp := 0
var xp_needed := 5
var kills := 0
var gold := 0
var gold_earned_run := 0
var weapons := {}          # id -> level
var passives := {}         # id -> rank
var evolved := {}          # weapon id -> true
var elements: Array[String] = [] # up to DB.ELEMENT_CORE_MAX global elemental cores
var weapon_damage := {}    # weapon id -> total damage dealt this run
var weapon_start_time := {}# weapon id -> run_time when acquired
var rerolls := 1
var biome := "Grass"
var map_id := ""             # map picked on the map-select screen ("" = none)
var run_mode := "classic"    # "classic" or "gauntlet"
var gauntlet_sequence: Array[String] = []
var gauntlet_stage := 0
var gauntlet_monoliths_cleared := 0
var stats := {}            # computed final stats
var bonus_max_hp := 0      # from Vitality level-up bonuses
var shrine_might_bonus := 0.0 # from Blood Altar shrines
var blood_crit_bonus := 0.0   # permanent Blood Altar crit bonus
var blood_max_hp_mult := 1.0  # permanent Blood Altar max HP scar
var blood_speed_mult := 1.0   # permanent Blood Altar speed scar (floor 0.85)
var blood_magnet_mult := 1.0  # permanent Blood Altar magnet scar (floor 0.50)
var blood_dmg_taken_mult := 1.0 # permanent Blood Altar fragility scar (cap 1.60)
var blood_enemy_spd_mult := 1.0 # permanent Blood Altar enemy haste scar (cap 1.36)
var curse_might_mult := 1.0   # temporary Greed Obelisk debuff multiplier
var curse_might_until := 0.0
var curse_enemy_spd_mult := 1.0
var curse_enemy_spd_until := 0.0
var endless := false
var endless_loop := 0
var _gold_banked_run := 0
var player: Node2D = null  # set by Main

# --- Persistence ---
var best_time := 0.0
var best_endless_time := 0.0
var best_endless_loop := 0
var map_cleared := {}          # map_id -> true
var map_best_time := {}        # map_id -> float
var map_best_loop := {}        # map_id -> int
var gauntlet_cleared := false
var gauntlet_best_stage := 0
var gauntlet_best_time := 0.0
var bestiary := {}             # enemy_or_boss_id -> int kills
var best_kills := 0
var total_gold := 0
var runs_played := 0
var music_on := true
var sfx_on := true
var music_vol := 1.0
var sfx_vol := 1.0
var damage_numbers := true
var fullscreen := true
var allow_cheats := false
var meta := {}               # meta upgrade id -> owned rank (persistent)

var smoketest := false
var pending_levels := 0

# Explicit preload instead of a global class_name: the weapon mechanic test
# must run on a fresh checkout, where Godot's global class cache has not been
# rebuilt yet.
const WeaponMechanicTest = preload("res://scripts/tools/weapon_mechanic_test.gd")
const EnemySpawnTest = preload("res://scripts/tools/enemy_spawn_test.gd")
const UiTest = preload("res://scripts/tools/ui_test.gd")



func _enter_tree() -> void:
	_setup_input()


func _ready() -> void:
	_load_save()
	var user_args := OS.get_cmdline_user_args()
	if user_args.is_empty() and DisplayServer.get_name() != "headless":
		set_fullscreen(fullscreen, false)
	if user_args.has("--smoketest"):
		smoketest = true
		_run_smoketest()
	elif OS.get_cmdline_user_args().has("--weapontest"):
		_run_weapon_test()
	elif OS.get_cmdline_user_args().has("--enemytest"):
		_run_enemy_test()
	elif OS.get_cmdline_user_args().has("--uitest"):
		_run_ui_test()
	elif OS.get_cmdline_user_args().has("--demofight"):
		_run_demofight()
	elif OS.get_cmdline_user_args().has("--demoend"):
		_run_demoend()
	elif OS.get_cmdline_user_args().has("--uishot"):
		_run_uishot()


func _process(delta: float) -> void:
	if run_active and not get_tree().paused:
		run_time += delta


# ---------------------------------------------------------------------------
# Input map (registered in code so project.godot stays simple)
# ---------------------------------------------------------------------------
func _setup_input() -> void:
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("pause", [KEY_ESCAPE, KEY_P])
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		InputMap.action_set_deadzone(a, 0.3)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _add_key_action(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _add_joy_axis(action: String, axis: int, value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------------------
# Run lifecycle
# ---------------------------------------------------------------------------
func new_run(p_hero: String) -> void:
	hero_id = p_hero
	run_active = true
	run_time = 0.0
	level = 1
	xp = 0
	xp_needed = DB.xp_for_level(1)
	kills = 0
	gold = 15 * meta_rank("greed")   # Greed shop upgrade: start with gold
	gold_earned_run = 0
	weapons.clear()
	passives.clear()
	evolved.clear()
	elements.clear()
	weapon_damage.clear()
	weapon_start_time.clear()
	pending_levels = 0
	bonus_max_hp = 0
	shrine_might_bonus = 0.0
	blood_crit_bonus = 0.0
	blood_max_hp_mult = 1.0
	blood_speed_mult = 1.0
	blood_magnet_mult = 1.0
	blood_dmg_taken_mult = 1.0
	blood_enemy_spd_mult = 1.0
	curse_might_mult = 1.0
	curse_might_until = 0.0
	curse_enemy_spd_mult = 1.0
	curse_enemy_spd_until = 0.0
	endless = false
	endless_loop = 0
	gauntlet_stage = 0
	gauntlet_monoliths_cleared = 0
	_gold_banked_run = 0
	runs_played += 1
	if is_gauntlet():
		gauntlet_sequence = build_gauntlet_sequence()
		map_id = gauntlet_sequence[0]
		biome = map_id
	elif map_id != "" and DB.MAPS.has(map_id):
		# A map was picked on the map-select screen: honour it.
		biome = map_id
	else:
		# No pick (direct launch / headless tests): keep the old random roll.
		var roll := randi() % 100
		if roll < 40:
			biome = "Grass"
		elif roll < 65:
			biome = "Dungeon"
		elif roll < 85:
			biome = "Snow"
		else:
			biome = "Sand"
	var start_w := str(DB.HEROES[hero_id]["weapon"])
	weapons[start_w] = 1 + meta_rank("mastery")  # Mastery shop upgrade
	weapon_start_time[start_w] = 0.0
	weapon_damage[start_w] = 0.0
	_recalc_rerolls()
	recalc_stats()
	gold_changed.emit()
	kills_changed.emit()
	xp_changed.emit(xp, xp_needed)


## The map the current run uses: the explicit pick when there is one, else the
## biome that was rolled for the run (direct launches / headless tests).
func current_map_id() -> String:
	if map_id != "" and DB.MAPS.has(map_id):
		return map_id
	return biome


## Picks the map for the next run. Unknown ids are ignored.
func select_map(id: String) -> void:
	if DB.MAPS.has(id):
		map_id = id
		biome = id


func set_run_mode(mode: String) -> void:
	run_mode = "gauntlet" if mode == "gauntlet" else "classic"


func is_gauntlet() -> bool:
	return run_mode == "gauntlet"


func build_gauntlet_sequence() -> Array[String]:
	var seq: Array[String] = []
	for section in DB.GAUNTLET_SECTIONS:
		var group: Array[String] = []
		for m in section:
			group.append(str(m))
		group.shuffle()
		for m in group:
			seq.append(m)
	return seq


func gauntlet_section_number() -> int:
	return DB.gauntlet_section_of_map(current_map_id())


func is_gauntlet_final_stage() -> bool:
	if not is_gauntlet():
		return false
	return gauntlet_sequence.is_empty() or gauntlet_stage >= gauntlet_sequence.size() - 1


func has_next_gauntlet_map() -> bool:
	return is_gauntlet() and gauntlet_stage + 1 < gauntlet_sequence.size()


func advance_gauntlet_map() -> String:
	if not has_next_gauntlet_map():
		return current_map_id()
	gauntlet_stage += 1
	gauntlet_monoliths_cleared = 0
	map_id = gauntlet_sequence[gauntlet_stage]
	biome = map_id
	return map_id


func effective_run_minute() -> float:
	var base := float(run_time) / 60.0
	if is_gauntlet():
		return maxf(base, float(gauntlet_stage) * 3.0)
	return base


func _recalc_rerolls() -> void:
	rerolls = 1 + int(passives.get("luck", 0) / 2.0)


func enter_endless() -> void:
	endless = true
	endless_loop = maxi(endless_loop, 1)
	run_active = true


func end_run(win: bool) -> void:
	if not run_active:
		return
	run_active = false
	var mid := current_map_id()
	if is_gauntlet():
		var reached := gauntlet_stage + 1
		gauntlet_best_stage = maxi(gauntlet_best_stage, reached)
		if win:
			gauntlet_cleared = true
			if gauntlet_best_time <= 0.0 or run_time < gauntlet_best_time:
				gauntlet_best_time = run_time
	elif win and not mid.is_empty():
		map_cleared[mid] = true
	if run_time > best_time:
		best_time = run_time
	if not is_gauntlet() and not mid.is_empty() and run_time > float(map_best_time.get(mid, 0.0)):
		map_best_time[mid] = run_time
	if endless:
		if run_time > best_endless_time:
			best_endless_time = run_time
		best_endless_loop = maxi(best_endless_loop, endless_loop)
		if not mid.is_empty() and endless_loop > int(map_best_loop.get(mid, 0)):
			map_best_loop[mid] = endless_loop
	best_kills = maxi(best_kills, kills)
	var delta_gold := maxi(0, gold_earned_run - _gold_banked_run)
	total_gold += delta_gold
	_gold_banked_run = gold_earned_run
	_save()
	run_ended.emit(win)


func map_is_cleared(id: String) -> bool:
	return bool(map_cleared.get(id, false))


func map_best_run_time(id: String) -> float:
	return float(map_best_time.get(id, 0.0))


func map_best_endless_loop(id: String) -> int:
	return int(map_best_loop.get(id, 0))


func record_bestiary(id: String) -> void:
	if id.is_empty():
		return
	bestiary[id] = int(bestiary.get(id, 0)) + 1


# ---------------------------------------------------------------------------
# Stats
# ---------------------------------------------------------------------------
func recalc_stats() -> void:
	var hero: Dictionary = DB.HEROES[hero_id]
	var mods: Dictionary = hero["mods"]
	var p := passives
	stats = {
		"max_hp": maxf(40.0, (float(mods.get("max_hp", 100)) + 25.0 * float(p.get("max_hp", 0)) + 10.0 * float(meta.get("vigor", 0)) + float(bonus_max_hp)) * blood_max_hp_mult),
		"speed": 108.0 * float(mods.get("speed_mult", 1.0)) * (1.0 + 0.08 * float(p.get("move_speed", 0))) * (1.0 + 0.03 * float(meta.get("swiftness", 0))) * maxf(0.85, blood_speed_mult),
		"might": float(mods.get("might_mult", 1.0)) * (1.0 + 0.12 * float(p.get("might", 0))) * (1.0 + 0.04 * float(meta.get("power", 0))) * (1.0 + shrine_might_bonus) * curse_might_mult,
		"armor": int(mods.get("armor", 0)) + int(p.get("armor", 0)) + int(meta.get("plating", 0)),
		"regen": float(mods.get("regen_add", 0.0)) + 0.3 * float(p.get("regen", 0)),
		"magnet": 60.0 * float(mods.get("magnet_mult", 1.0)) * (1.0 + 0.25 * float(p.get("magnet", 0))) * maxf(0.50, blood_magnet_mult),
		"cooldown": maxf(0.25, 1.0 - 0.06 * float(p.get("cooldown", 0))),
		"area": 1.0 * float(mods.get("area_mult", 1.0)) * (1.0 + 0.10 * float(p.get("area", 0))),
		"luck": float(mods.get("luck_add", 0.0)) + float(p.get("luck", 0)),
		"growth": float(mods.get("growth_mult", 1.0)) * (1.0 + 0.08 * float(p.get("growth", 0))),
		"duration": 1.0 + 0.15 * float(p.get("duration", 0)),
		"echo": (1 if int(p.get("echo", 0)) >= 2 else 0) + (1 if int(p.get("echo", 0)) >= 5 else 0),
		"crit": minf(1.0, 0.05 + 0.03 * float(p.get("luck", 0)) + blood_crit_bonus),
	}
	stats_changed.emit()


func add_xp(n: int) -> void:
	if not run_active:
		return
	xp += int(round(float(n) * stats.get("growth", 1.0)))
	var leveled := false
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = DB.xp_for_level(level)
		pending_levels += 1
		leveled = true
	if leveled:
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_needed)


func add_gold(n: int) -> void:
	if n <= 0:
		return
	var mult := 1.5 if endless else 1.0
	var amount := maxi(1, int(round(float(n) * mult)))
	gold += amount
	gold_earned_run += amount
	gold_changed.emit()


func add_kill(enemy_id := "") -> void:
	kills += 1
	if not enemy_id.is_empty():
		record_bestiary(enemy_id)
	kills_changed.emit()


func record_damage(weapon_id: String, amount: float) -> void:
	if weapon_id.is_empty() or amount <= 0.0:
		return
	weapon_damage[weapon_id] = float(weapon_damage.get(weapon_id, 0.0)) + amount
	if not weapon_start_time.has(weapon_id):
		weapon_start_time[weapon_id] = run_time


func get_elements() -> Array[String]:
	return elements


func has_element(elem_id: String) -> bool:
	return elements.has(elem_id)


func add_element(elem_id: String) -> bool:
	if not DB.ELEMENTS.has(elem_id):
		return false
	if elements.has(elem_id) or elements.size() >= DB.ELEMENT_CORE_MAX:
		return false
	elements.append(elem_id)
	elements_changed.emit()
	return true


## Equip a Global Elemental Core from the Forge Anvil. If both slots are full,
## replaces the oldest core so the Forge is always rewarding.
func equip_element_core(elem_id: String) -> bool:
	if not DB.ELEMENTS.has(elem_id) or elements.has(elem_id):
		return false
	if elements.size() >= DB.ELEMENT_CORE_MAX:
		elements.pop_front()
	elements.append(elem_id)
	elements_changed.emit()
	return true


func clear_elements() -> void:
	elements.clear()
	elements_changed.emit()


func active_reaction() -> Dictionary:
	if elements.size() < 2:
		return {}
	return DB.reaction_for(elements[0], elements[1])


# ---------------------------------------------------------------------------
# Level-up choices (weighted sampling, 3 options)
# ---------------------------------------------------------------------------
func build_choices() -> Array:
	var pool: Array = []
	for id in weapons.keys():
		var lvl := int(weapons[id])
		if lvl >= 8:
			if DB.evolution_ready(id, weapons, evolved, passives):
				pool.append({"kind": "evo", "id": id, "w": 4.0})
			elif lvl < DB.WEAPON_MAX:
				pool.append({"kind": "weapon", "id": id, "w": 0.8})
		else:
			pool.append({"kind": "weapon", "id": id, "w": 3.0})
	if weapons.size() < DB.MAX_WEAPONS:
		for id in DB.WEAPONS:
			if not weapons.has(id) and DB.weapon_allowed_for_hero(str(id), hero_id):
				pool.append({"kind": "new_weapon", "id": id, "w": 1.6})
	for id in DB.PASSIVES:
		var lvl := int(passives.get(id, 0))
		if lvl > 0 and lvl < DB.PASSIVE_MAX:
			pool.append({"kind": "passive", "id": id, "w": 2.2 if lvl < 5 else 0.8})
		elif lvl == 0 and passives.size() < DB.MAX_PASSIVES:
			pool.append({"kind": "new_passive", "id": id, "w": 1.4})
	if pool.is_empty():
		return [
			{"kind": "bonus", "id": "feast", "w": 1.0},
			{"kind": "bonus", "id": "treasure", "w": 1.0},
			{"kind": "bonus", "id": "vitality", "w": 1.0},
		]
	var picks: Array = []
	var src := pool.duplicate()
	while picks.size() < 3 and not src.is_empty():
		var total := 0.0
		for c in src:
			total += float(c["w"])
		var roll := randf() * total
		var chosen: Dictionary = src[0]
		for c in src:
			roll -= float(c["w"])
			if roll <= 0.0:
				chosen = c
				break
		src.erase(chosen)
		picks.append(chosen)
	return picks


func choice_title(c: Dictionary) -> String:
	match c["kind"]:
		"weapon":
			return str(DB.WEAPONS[c["id"]]["name"])
		"new_weapon":
			return str(DB.WEAPONS[c["id"]]["name"])
		"evo":
			return str(DB.WEAPONS[c["id"]]["evo"]["name"])
		"passive", "new_passive":
			return str(DB.PASSIVES[c["id"]]["name"])
		"bonus":
			match c["id"]:
				"feast": return L.t("choice.feast")
				"treasure": return L.t("choice.treasure")
				"vitality": return L.t("choice.vitality")
	return "???"


func choice_desc(c: Dictionary) -> String:
	match c["kind"]:
		"weapon":
			var id: String = c["id"]
			var lvl := int(G.weapons.get(id, 0))
			return DB.weapon_upgrade_desc(id, lvl)
		"new_weapon":
			return str(DB.WEAPONS[c["id"]]["desc"])
		"evo":
			return str(DB.WEAPONS[c["id"]]["evo"]["desc"])
		"passive":
			return str(DB.PASSIVES[c["id"]]["desc"])
		"new_passive":
			return str(DB.PASSIVES[c["id"]]["desc"])
		"bonus":
			match c["id"]:
				"feast": return L.t("choice.feast_desc")
				"treasure": return L.t("choice.treasure_desc")
				"vitality": return L.t("choice.vitality_desc")
	return ""


func choice_level_text(c: Dictionary) -> String:
	match c["kind"]:
		"weapon":
			return L.f("levelup.lv_fmt", [int(weapons.get(c["id"], 0) + 1)])
		"new_weapon":
			return L.t("levelup.new")
		"evo":
			return L.t("levelup.evolution")
		"passive":
			return L.f("levelup.rank_fmt", [int(passives.get(c["id"], 0) + 1)])
		"new_passive":
			return L.t("levelup.new")
		"bonus":
			return L.t("levelup.bonus")
	return ""


func choice_is_evo(c: Dictionary) -> bool:
	return c["kind"] == "evo"


# ---------------------------------------------------------------------------
# Meta-progression shop (permanent upgrades, bought with total_gold)
# ---------------------------------------------------------------------------
func meta_rank(id: String) -> int:
	return int(meta.get(id, 0))


## Cost of the NEXT rank, or -1 when the upgrade is maxed.
func meta_cost(id: String) -> int:
	var u: Dictionary = DB.META_UPGRADES[id]
	var rank := meta_rank(id)
	if rank >= int(u["max"]):
		return -1
	return int(u["base_cost"]) + int(u["cost_step"]) * rank


func buy_meta(id: String) -> bool:
	var cost := meta_cost(id)
	if cost < 0 or total_gold < cost:
		return false
	total_gold -= cost
	meta[id] = meta_rank(id) + 1
	_save()
	meta_changed.emit()
	return true


# ---------------------------------------------------------------------------
# Save / load
# ---------------------------------------------------------------------------
func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "best_time", best_time)
	cfg.set_value("meta", "best_endless_time", best_endless_time)
	cfg.set_value("meta", "best_endless_loop", best_endless_loop)
	cfg.set_value("meta", "map_cleared", map_cleared)
	cfg.set_value("meta", "map_best_time", map_best_time)
	cfg.set_value("meta", "map_best_loop", map_best_loop)
	cfg.set_value("meta", "gauntlet_cleared", gauntlet_cleared)
	cfg.set_value("meta", "gauntlet_best_stage", gauntlet_best_stage)
	cfg.set_value("meta", "gauntlet_best_time", gauntlet_best_time)
	cfg.set_value("meta", "bestiary", bestiary)
	cfg.set_value("meta", "best_kills", best_kills)
	cfg.set_value("meta", "total_gold", total_gold)
	cfg.set_value("meta", "runs_played", runs_played)
	cfg.set_value("meta", "upgrades", meta)
	cfg.set_value("audio", "music_on", music_on)
	cfg.set_value("audio", "sfx_on", sfx_on)
	cfg.set_value("audio", "music_vol", music_vol)
	cfg.set_value("audio", "sfx_vol", sfx_vol)
	cfg.set_value("settings", "damage_numbers", damage_numbers)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "allow_cheats", allow_cheats)
	cfg.save(SAVE_PATH)


func set_allow_cheats(on: bool) -> void:
	allow_cheats = on
	_save()
	cheats_changed.emit(on)


func is_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless":
		return fullscreen
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func set_fullscreen(on: bool, persist := true) -> void:
	fullscreen = on
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
		)
	if persist:
		_save()


func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_time = float(cfg.get_value("meta", "best_time", 0.0))
	best_endless_time = float(cfg.get_value("meta", "best_endless_time", 0.0))
	best_endless_loop = int(cfg.get_value("meta", "best_endless_loop", 0))
	var loaded_mc = cfg.get_value("meta", "map_cleared", {})
	if loaded_mc is Dictionary:
		map_cleared = loaded_mc
	var loaded_mt = cfg.get_value("meta", "map_best_time", {})
	if loaded_mt is Dictionary:
		map_best_time = loaded_mt
	var loaded_ml = cfg.get_value("meta", "map_best_loop", {})
	if loaded_ml is Dictionary:
		map_best_loop = loaded_ml
	gauntlet_cleared = bool(cfg.get_value("meta", "gauntlet_cleared", false))
	gauntlet_best_stage = int(cfg.get_value("meta", "gauntlet_best_stage", 0))
	gauntlet_best_time = float(cfg.get_value("meta", "gauntlet_best_time", 0.0))
	var loaded_b = cfg.get_value("meta", "bestiary", {})
	if loaded_b is Dictionary:
		bestiary = loaded_b
	best_kills = int(cfg.get_value("meta", "best_kills", 0))
	total_gold = int(cfg.get_value("meta", "total_gold", 0))
	runs_played = int(cfg.get_value("meta", "runs_played", 0))
	var loaded_meta = cfg.get_value("meta", "upgrades", {})
	if loaded_meta is Dictionary:
		meta = loaded_meta
	music_on = bool(cfg.get_value("audio", "music_on", true))
	sfx_on = bool(cfg.get_value("audio", "sfx_on", true))
	music_vol = clampf(float(cfg.get_value("audio", "music_vol", 1.0)), 0.0, 1.0)
	sfx_vol = clampf(float(cfg.get_value("audio", "sfx_vol", 1.0)), 0.0, 1.0)
	damage_numbers = bool(cfg.get_value("settings", "damage_numbers", true))
	fullscreen = bool(cfg.get_value("settings", "fullscreen", true))
	allow_cheats = bool(cfg.get_value("settings", "allow_cheats", false))


# ---------------------------------------------------------------------------
# Weapon mechanic test:  godot --headless --path . -- --weapontest
# Verifies that every weapon's level-specific mechanic reaches the stats, is
# named on the level-up card and actually fires in gameplay.
# ---------------------------------------------------------------------------
func _run_weapon_test() -> void:
	print("[wtest] starting")
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		printerr("[wtest] TIMEOUT")
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var title := get_tree().current_scene
	if title == null or not title.has_method("debug_start_run"):
		printerr("[wtest] FAIL: title scene missing debug_start_run")
		get_tree().quit(1)
		return
	title.debug_start_run("Knight")
	for i in 30:
		await get_tree().process_frame
	var main := get_tree().current_scene
	if main == null or not main.has_method("debug_grant_all"):
		printerr("[wtest] FAIL: main scene not ready")
		get_tree().quit(1)
		return
	main.debug_grant_all()
	main.player.invulnerable_god = true
	var ok := await WeaponMechanicTest.new().run(main)
	print("[wtest] WEAPON_OK" if ok else "[wtest] FAIL: weapon mechanics broken")
	get_tree().quit(0 if ok else 1)


# ---------------------------------------------------------------------------
# Headless smoke test: run with  godot --headless --path . -- --smoketest
# Exercises the full flow and prints SMOKE_OK on success.
# ---------------------------------------------------------------------------
func _run_smoketest() -> void:
	print("[smoke] starting")
	# Failsafe: never hang the CI run.
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		printerr("[smoke] TIMEOUT")
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var title := get_tree().current_scene
	if title == null or not title.has_method("debug_start_run"):
		printerr("[smoke] FAIL: title scene missing debug_start_run")
		get_tree().quit(1)
		return
	title.debug_start_run("Knight")
	for i in 30:
		await get_tree().process_frame
	var main := get_tree().current_scene
	if main == null or not main.has_method("debug_spawn_all_enemies"):
		printerr("[smoke] FAIL: main scene not ready")
		get_tree().quit(1)
		return
	print("[smoke] run started, hero=", hero_id)
	# Keep the hero alive through the exercise phases; the death path below
	# turns god mode off explicitly.
	main.player.invulnerable_god = true

	main.debug_grant_all()
	# Every weapon's level-specific mechanic must reach the stats, be named on
	# the level-up card and actually fire in gameplay.
	var weapon_ok := await WeaponMechanicTest.new().run(main)
	print("[smoke] weapon mechanics ok=", weapon_ok)
	for i in 240:
		await get_tree().process_frame
	print("[smoke] weapons exercised, enemies=", main.enemies.size(), " projectiles=", main.projectiles.get_child_count())

	# Level-up flow: dump a pile of XP, then drain every queued menu pick so
	# the tree is unpaused again for the later phases.
	add_xp(240)
	for f in 30:
		await get_tree().process_frame
	await _smoke_drain(main)
	print("[smoke] level-ups done, level=", level, " pending=", pending_levels, " paused=", get_tree().paused)

	# Every enemy type + special pickups (gems collected here can trigger
	# more level-ups, which pause the tree â€” drain those too).
	main.debug_spawn_all_enemies()
	for f in 120:
		await get_tree().process_frame
	main.debug_spawn_pickups()
	for f in 120:
		await get_tree().process_frame
	await _smoke_drain(main)
	print("[smoke] enemies + pickups exercised, pending=", pending_levels, " paused=", get_tree().paused)

	# Treasure goblin (flees, drops gold when killed) + secret pickups
	# (idol / skull / fountain â€” spawned on the player so they get collected).
	main.debug_spawn_goblin()
	main.debug_spawn_secret_pickups()
	for f in 40:
		await get_tree().process_frame
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and e.alive and e.goblin:
			e.take_damage(99999.0, false, main.player.global_position, 0.0)
	for f in 60:
		await get_tree().process_frame
	# Gem pickups collected above can queue level-ups; those pause the tree,
	# which would freeze boss death animations below. Drain them first.
	await _smoke_drain(main)
	print("[smoke] goblin + secret pickups exercised")

	# World Shrines (Phase 2): far default spawn, off-screen HUD pointer, instant touch activation, and all 3 rewards.
	var shrine_ok := await _smoke_test_shrines(main)
	print("[smoke] shrines exercised, ok=", shrine_ok)
	await _smoke_drain(main)

	# Boss: spawn, verify it is a valid target and that the HUD bar follows
	# its HP, then kill it.
	main.debug_spawn_boss("Slime_King")
	# One physics frame is enough for Main to rebuild the spatial grid with
	# the boss in it (weapons resolve every target through that grid).
	await get_tree().physics_frame
	await get_tree().physics_frame
	var boss_ok := false
	if main.active_boss != null:
		var boss: Boss = main.active_boss
		# The boss has to live in the spatial grid, otherwise nearest-target
		# picks, projectiles, AoE and homing all ignore it.
		var found: Array = []
		main.grid.query_circle(boss.global_position, 20.0, found)
		var in_grid := found.has(boss)
		# The HUD bar has to follow the boss HP.
		var ratio_full: float = main.hud.boss_ratio()
		boss.take_damage(boss.max_hp * 0.25, false, main.player.global_position, 0.0)
		var ratio_hit: float = main.hud.boss_ratio()
		var bar_ok := ratio_full > 0.99 and absf(ratio_hit - 0.75) < 0.03
		# The player's nearest-target query has to see the boss: clear the
		# field first so no regular mob is closer than it.
		for e in main.enemies:
			if is_instance_valid(e):
				e.global_position += Vector2(4000.0, 0.0)
		boss.global_position = main.player.global_position + Vector2(50.0, 0.0)
		var target: Node2D = main.grid.nearest(main.player.global_position, 640.0)
		var target_ok := target == boss
		# End-to-end: the player's own weapons have to land damage on the boss.
		# The clock pickup collected above starts a 5s freeze, and weapons
		# don't fire while the world is frozen â€” clear it so this check
		# measures weapon damage, not the freeze timer.
		main.clear_freeze()
		var hp_before := boss.hp
		var start_phys := Engine.get_physics_frames()
		var wait_guard := 0
		# Wait until the boss actually takes damage (condition-based: weapon
		# cooldowns are frame-rate dependent, so a fixed frame count is flaky).
		while boss.hp >= hp_before and Engine.get_physics_frames() - start_phys < 600 and wait_guard < 20000:
			wait_guard += 1
			await get_tree().process_frame
			if pending_levels > 0:
				await _smoke_drain(main)
		var dmg_ok := boss.hp < hp_before
		boss_ok = in_grid and bar_ok and target_ok and dmg_ok
		print("[smoke] boss in_grid=", in_grid, " bar=", ratio_full, "->", ratio_hit, " targeted=", target_ok, " weapon_dmg=", dmg_ok, " ok=", boss_ok)
	for f in 90:
		await get_tree().process_frame
	if main.active_boss != null:
		main.active_boss.take_damage(999999.0, false, main.player.global_position, 0.0)
	# Wait for the death animation to finish and the boss to be released
	# (frame counts are unreliable in headless â€” run at high FPS there).
	# If a level-up menu pauses the tree mid-wait, drain it so animations
	# keep playing (a paused tree never emits animation_finished).
	var guard := 0
	while main.active_boss != null and guard < 1200:
		guard += 1
		await get_tree().process_frame
		if pending_levels > 0:
			await _smoke_drain(main)
	print("[smoke] boss exercised")

	# Final boss: killing the Demon Lord must trigger the win path.
	main.debug_spawn_boss("Demon_Lord")
	for f in 60:
		await get_tree().process_frame
	print("[smoke] final boss spawned, active=", main.active_boss != null, " id=", str(main.active_boss.id) if main.active_boss != null else "none")
	if main.active_boss != null:
		main.active_boss.take_damage(9999999.0, false, main.player.global_position, 0.0)
	# Wait for death anim + the victory banner delay (~1.6 s real time).
	guard = 0
	while not main.won and not main.game_over and guard < 6000:
		guard += 1
		await get_tree().process_frame
		if pending_levels > 0:
			await _smoke_drain(main)
	print("[smoke] win path done, won=", main.won)

	# Player death -> game over.
	if main.player != null:
		main.player.invulnerable_god = false
		main.player.invuln = 0.0
		main.player.take_damage(99999.0, main.player.global_position)
	for f in 90:
		await get_tree().process_frame
	print("[smoke] death path done, game_over=", main.game_over)

	# Meta shop round-trip: grant gold, buy the lowest-rank upgrade, verify
	# rank/cost/gold bookkeeping, then restore so smoke runs never leave a
	# purchase in the real save.
	var shop_ok := true
	total_gold += 1000
	var buy_id := ""
	var lowest := 999
	for mid in DB.META_UPGRADES:
		if meta_rank(mid) < lowest:
			lowest = meta_rank(mid)
			buy_id = mid
	if buy_id == "":
		print("[smoke] shop skipped: all upgrades maxed")
	else:
		var shop_cost := meta_cost(buy_id)
		var gold_before := total_gold
		var rank_before := meta_rank(buy_id)
		var bought := buy_meta(buy_id)
		shop_ok = bought and meta_rank(buy_id) == rank_before + 1 \
				and total_gold == gold_before - shop_cost \
				and meta_cost(buy_id) == shop_cost + int(DB.META_UPGRADES[buy_id]["cost_step"])
		print("[smoke] shop buy=", bought, " upgrade=", buy_id, " spent=", gold_before - total_gold, " new_rank=", meta_rank(buy_id))
		# Restore the developer's meta state and re-persist it.
		total_gold = gold_before - 1000
		meta[buy_id] = rank_before
		_save()
	print("[smoke] shop exercised, ok=", shop_ok)

	var ok: bool = (main.game_over or main.won) and shop_ok and boss_ok and weapon_ok and shrine_ok
	print("[smoke] SMOKE_OK" if ok else "[smoke] FAIL: game did not end")
	get_tree().quit(0 if ok else 1)


func _smoke_test_shrines(main: Node) -> bool:
	var ok := true
	# 1. Default random spawn must be far from player + off-screen pointer check + Blood Altar instant touch activation
	var altar: Node2D = main.spawn_shrine("blood_altar", Vector2.INF, true)
	var spawn_dist: float = altar.global_position.distance_to(main.player.global_position)
	var far_ok := spawn_dist >= DB.SHRINE_SPAWN_MIN_DIST - 1.0 and spawn_dist <= DB.SHRINE_SPAWN_MAX_DIST + 1.0
	if not far_ok:
		printerr("[smoke] FAIL: shrine default spawn distance expected ", DB.SHRINE_SPAWN_MIN_DIST, "..", DB.SHRINE_SPAWN_MAX_DIST, ", got ", spawn_dist)
		ok = false
	await get_tree().process_frame
	main.hud.call("_update_indicators")
	var pointer_ok := false
	var ind = main.hud.get("_indicators")
	if ind != null:
		for t in ind.targets:
			if str(t.get("label", "")) == L.t("hud.shrine_altar") and t.get("color", Color.BLACK) == UiText.COL_GOLD:
				pointer_ok = true
	if not pointer_ok:
		printerr("[smoke] FAIL: blood_altar off-screen gold pointer missing")
		ok = false

	# Touch activation on Blood Altar -> opens 3-card Blood Pact menu (gear or big HP trade).
	main.player.hp = 100.0
	altar.global_position = main.player.global_position
	altar._physics_process(0.016)
	var smenu = main.get("shrine_menu")
	var blood_open_ok: bool = smenu != null and smenu.visible and int(smenu.call("card_count")) == 3 and get_tree().paused
	var blood_card: Dictionary = smenu.call("card_data", 0) if blood_open_ok else {}
	var sac_kind := str(blood_card.get("cost_kind", ""))
	var sac_id := str(blood_card.get("cost_id", ""))
	var rew_kind := str(blood_card.get("reward_kind", ""))
	var rew_id := str(blood_card.get("reward_id", ""))
	var rew_before := int(weapons.get(rew_id, 0)) if rew_kind == "weapon" else int(passives.get(rew_id, 0))
	if blood_open_ok:
		smenu.call("debug_pick", 0)
	var blood_cost_ok := true
	if sac_kind == "weapon":
		blood_cost_ok = not weapons.has(sac_id)
	elif sac_kind == "passive":
		blood_cost_ok = not passives.has(sac_id)
	elif sac_kind == "hp":
		blood_cost_ok = main.player.hp < 95.0 and main.player.hp >= 1.0
	elif sac_kind == "scar_max_hp":
		blood_cost_ok = blood_max_hp_mult < 1.0
	elif sac_kind == "scar_speed":
		blood_cost_ok = blood_speed_mult < 1.0
	elif sac_kind == "scar_magnet":
		blood_cost_ok = blood_magnet_mult < 1.0
	elif sac_kind == "scar_dmg_taken":
		blood_cost_ok = blood_dmg_taken_mult > 1.0
	elif sac_kind == "scar_enemy_spd":
		blood_cost_ok = blood_enemy_spd_mult > 1.0
	var blood_rew_ok := true
	if rew_kind == "weapon":
		blood_rew_ok = int(weapons.get(rew_id, 0)) > rew_before
	elif rew_kind == "passive":
		blood_rew_ok = int(passives.get(rew_id, 0)) > rew_before
	elif rew_kind == "might" or rew_kind == "might_crit":
		blood_rew_ok = shrine_might_bonus > 0.0
	var blood_ok: bool = blood_open_ok and blood_cost_ok and blood_rew_ok and smenu != null and not smenu.visible and not get_tree().paused
	if not blood_ok:
		printerr("[smoke] FAIL: blood_altar open=", blood_open_ok, " cost_ok=", blood_cost_ok, " rew_ok=", blood_rew_ok)
		ok = false

	# 2. Greed Obelisk: touch opens 3-card menu with rewards + vague randomized negatives
	var greed: Node2D = main.spawn_shrine("greed_obelisk", main.player.global_position, true)
	greed._physics_process(0.016)
	var greed_open_ok: bool = smenu != null and smenu.visible and int(smenu.call("card_count")) == 3 and get_tree().paused
	var vague_ok := true
	if greed_open_ok:
		for ci in 3:
			var gc: Dictionary = smenu.call("card_data", ci)
			var cur: Dictionary = gc.get("curse", {})
			if str(cur.get("vague", "")).is_empty() or str(cur.get("id", "")).is_empty():
				vague_ok = false
		smenu.call("debug_pick", 0)
	# If the random curse happened to spawn a boss, clean it up so the Boss smoke phase starts clean.
	if main.active_boss != null and is_instance_valid(main.active_boss):
		main.release_boss(main.active_boss)
	# Reset any timed greed debuffs before subsequent smoke phases.
	curse_might_mult = 1.0
	curse_might_until = 0.0
	curse_enemy_spd_mult = 1.0
	curse_enemy_spd_until = 0.0
	recalc_stats()
	var greed_ok: bool = greed_open_ok and vague_ok and smenu != null and not smenu.visible and not get_tree().paused
	if not greed_ok:
		printerr("[smoke] FAIL: greed_obelisk open=", greed_open_ok, " vague_ok=", vague_ok)
		ok = false

	# Regression check: shrine weapon upgrades must refresh existing Weapon nodes (e.g., Javelin count at Lv 5+).
	if weapons.has("javelin") and main.weapon_nodes.has("javelin"):
		weapons["javelin"] = 4
		main.weapon_nodes["javelin"].lvl = 4
		main.weapon_nodes["javelin"].refresh()
		var jav_before: int = main.weapon_nodes["javelin"]._javelins.size()
		main.apply_shrine_card({"mode": "greed", "reward_kind": "weapon", "reward_id": "javelin", "amount": 2, "title": "Javelin", "curse": {"id": "slow_curse", "vague": "..."}})
		var jav_after: int = main.weapon_nodes["javelin"]._javelins.size()
		var jav_ok := int(weapons["javelin"]) == 6 and int(main.weapon_nodes["javelin"].lvl) == 6 and jav_after == jav_before + 1
		if not jav_ok:
			printerr("[smoke] FAIL: javelin shrine upgrade did not refresh count: ", jav_before, "->", jav_after, " lvl=", main.weapon_nodes["javelin"].lvl)
			ok = false

	# 3. Forge Anvil: instant touch spawns fast swarm ring + 3-card Forge Overlay -> equips Global Elemental Core (max 2)
	clear_elements()
	var enemies_before: int = main.enemies.size()
	var forge: Node2D = main.spawn_shrine("forge_anvil", main.player.global_position, true)
	forge._physics_process(0.016)
	var swarm_ok: bool = main.enemies.size() > enemies_before
	var fmenu = main.get("forge_menu")
	var forge_open_ok: bool = fmenu != null and fmenu.visible and int(fmenu.call("card_count")) == 3 and get_tree().paused
	if forge_open_ok:
		fmenu.call("debug_pick", 0)
	var forge_pick_ok: bool = elements.size() == 1 and fmenu != null and not fmenu.visible and not get_tree().paused
	# Verify max 2 slots cap via a second and third equip
	var forge2: Node2D = main.spawn_shrine("forge_anvil", main.player.global_position, true)
	forge2._physics_process(0.016)
	if fmenu != null and fmenu.visible:
		fmenu.call("debug_pick", 0)
	var forge3: Node2D = main.spawn_shrine("forge_anvil", main.player.global_position, true)
	forge3._physics_process(0.016)
	if fmenu != null and fmenu.visible:
		fmenu.call("debug_pick", 0)
	var cap_ok := elements.size() == DB.ELEMENT_CORE_MAX
	if not (swarm_ok and forge_open_ok and forge_pick_ok and cap_ok):
		printerr("[smoke] FAIL: forge_anvil swarm=", swarm_ok, " open=", forge_open_ok, " pick=", forge_pick_ok, " cap=", cap_ok, " elems=", elements)
		ok = false

	return ok


## Drain any queued level-up menus (picks the first option each time) until
## the run is unpaused. Used by the smoke test between phases.
func _smoke_drain(main: Node) -> void:
	var guard := 0
	while pending_levels > 0 and guard < 40:
		guard += 1
		var menu = main.get("levelup_menu")
		if menu != null and menu.visible:
			menu.debug_pick(0)
		for f in 10:
			await get_tree().process_frame


## Enemy spawn test:  godot --headless --path . -- --enemytest
## Verifies the sectioned spawn tiers: rosters, weak-id phase-out, tier
## scaling of returning ids, spawn-rate targets, the enemy cap and the
## frame budget with a full field.
func _run_enemy_test() -> void:
	print("[etest] starting")
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		printerr("[etest] TIMEOUT")
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var title := get_tree().current_scene
	if title == null or not title.has_method("debug_start_run"):
		printerr("[etest] FAIL: title scene missing debug_start_run")
		get_tree().quit(1)
		return
	title.debug_start_run("Knight")
	for i in 30:
		await get_tree().process_frame
	var main := get_tree().current_scene
	if main == null or not main.has_method("debug_grant_all"):
		printerr("[etest] FAIL: main scene not ready")
		get_tree().quit(1)
		return
	main.debug_grant_all()
	var ok := await EnemySpawnTest.new().run(main)
	print("[etest] ENEMY_OK" if ok else "[etest] FAIL: spawn tiers broken")
	get_tree().quit(0 if ok else 1)


## UI regression test:  godot --headless --path . -- --uitest
## Covers the title -> map select -> title round trip (the ESC key used to
## crash there), the map card sizing and the hover tooltip content.
func _run_ui_test() -> void:
	print("[uitest] starting")
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		printerr("[uitest] TIMEOUT")
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var ok := await UiTest.new().run(get_tree())
	print("[uitest] UI_OK" if ok else "[uitest] FAIL: ui regressions")
	get_tree().quit(0 if ok else 1)


## Visual stress test: grant all weapons, flood enemies, quit after 12s.## Use with --write-movie to capture gameplay footage for review.
func _run_demofight() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var title := get_tree().current_scene
	if title != null and title.has_method("debug_start_run"):
		title.debug_start_run("Knight")
	for i in 30:
		await get_tree().process_frame
	var main := get_tree().current_scene
	if main != null and main.has_method("debug_grant_all"):
		main.debug_grant_all()
		main.debug_spawn_all_enemies()
	print("[demo] demofight running")
	for i in 720:
		await get_tree().process_frame
	get_tree().quit(0)


## UI screenshot capture for visual review: runs windowed, walks every screen
## (title, shop, HUD, pause, level-up, victory, defeat, map select -- the last
## in normal/hover/pressed states) and saves PNGs to %TEMP%/ui_shots, then
## quits. Use:  godot --path . -- --uishot
func _run_uishot() -> void:
	var base := OS.get_environment("TEMP")
	if base.is_empty():
		base = ProjectSettings.globalize_path("res://")
	var dir := base.path_join("ui_shots")
	DirAccess.make_dir_recursive_absolute(dir)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		printerr("[uishot] TIMEOUT")
		get_tree().quit(1)
	)
	await _wait_frames(25)
	var title := get_tree().current_scene
	if title == null or not title.has_method("debug_start_run"):
		printerr("[uishot] FAIL: title scene missing")
		get_tree().quit(1)
		return
	await _shot(dir, 0, "title")
	title._shop.open()
	await _wait_frames(15)
	await _shot(dir, 1, "shop")
	title._shop.close()
	title.debug_start_run("Knight")
	await _wait_frames(45)
	var main: Node = get_tree().current_scene
	main.player.invulnerable_god = true
	main.debug_grant_all()
	add_xp(60)
	await _wait_frames(50)
	await _smoke_drain(main)  # close the queued level-up so the HUD is visible
	# Boss bar: spawn the boss and hurt it so the shot shows the bar
	# reacting (it used to stay pinned at full width).
	main.debug_spawn_boss("Slime_King")
	await _wait_frames(10)
	if main.active_boss != null:
		main.active_boss.take_damage(main.active_boss.max_hp * 0.45, false, main.player.global_position, 0.0)
	print("[uishot] boss bar ratio=", main.hud.boss_ratio())
	await _wait_frames(5)
	await _shot(dir, 2, "hud")
	main.pause_menu.open_menu()
	await _wait_frames(10)
	await _shot(dir, 3, "pause")
	main.pause_menu.close_menu()
	# Level-up menu (pauses the tree â€” drain it after the shot).
	add_xp(150)
	await _wait_frames(20)
	await _shot(dir, 4, "levelup")
	await _smoke_drain(main)
	# Victory screen (parchment): kill the Slime King first (only one boss at
	# a time â€” spawn_boss refuses while one lives), then the final boss.
	if main.active_boss != null:
		main.active_boss.take_damage(999999.0, false, main.player.global_position, 0.0)
	var boss_guard := 0
	while main.active_boss != null and boss_guard < 1200:
		boss_guard += 1
		await get_tree().process_frame
		if pending_levels > 0:
			await _smoke_drain(main)
	main.debug_spawn_boss("Demon_Lord")
	await _wait_frames(30)
	if main.active_boss != null:
		main.active_boss.take_damage(9999999.0, false, main.player.global_position, 0.0)
	var guard := 0
	while not main.end_screen.visible and guard < 3000:
		guard += 1
		await get_tree().process_frame
		if pending_levels > 0:
			await _smoke_drain(main)
	await _wait_frames(20)
	await _shot(dir, 5, "end_win")
	main.restart_run()
	await _wait_frames(45)
	main = get_tree().current_scene
	main.player.invulnerable_god = false
	main.player.invuln = 0.0
	main.player.take_damage(99999.0, main.player.global_position)
	# Death opens the end screen after a 1.2s dramatic pause â€” wait for it.
	var lose_guard := 0
	while not main.end_screen.visible and lose_guard < 3000:
		lose_guard += 1
		await get_tree().process_frame
		if pending_levels > 0:
			await _smoke_drain(main)
	await _wait_frames(20)
	await _shot(dir, 6, "end_lose")
	# Map select: its blue START button shares the title's crest skin, and this
	# is the only blue button uishot never captured. The OS cursor is parked in
	# a screen corner before launch (uicolors below assume a tint-free normal
	# shot); a synthetic motion event re-parks the GUI mouse as belt-and-braces.
	_move_mouse_gui(Vector2(4, 4))
	get_tree().change_scene_to_file("res://scenes/map_select.tscn")
	await _wait_frames(25)
	var start_btn := _find_button(get_tree().current_scene, L.t("map.start"))
	if start_btn != null:
		print("[uishot] mapselect normal: hovered=", start_btn.is_hovered(),
				" input_mouse=", get_viewport().get_mouse_position())
	await _shot(dir, 7, "mapselect")
	if start_btn != null:
		_move_mouse_gui(start_btn.get_global_rect().get_center())
		await _wait_frames(10)
		print("[uishot] mapselect hover: hovered=", start_btn.is_hovered())
		if not start_btn.is_hovered():
			# Fallback: PatchButton._draw gives focus the same brightened tint
			# branch as hover, so the shot still shows the hover look.
			start_btn.grab_focus()
			await _wait_frames(3)
		await _shot(dir, 8, "mapselect_hover")
		# Pressed look without firing the action: flip the button's pressed
		# state directly -- is_pressed() drives the exact pressed visuals
		# (darker tint, 2 px drop, gold label) and emits no signals.
		start_btn.toggle_mode = true
		start_btn.set_pressed_no_signal(true)
		start_btn.queue_redraw()
		await _wait_frames(3)
		print("[uishot] mapselect press: pressed=", start_btn.is_pressed())
		await _shot(dir, 9, "mapselect_press")
	print("[uishot] done -> ", dir)
	get_tree().quit(0)


## Depth-first search for a Button with the given label (uishot helpers).
func _find_button(root: Node, text: String) -> Button:
	if root is Button and root.text == text:
		return root
	for c in root.get_children():
		var found := _find_button(c, text)
		if found != null:
			return found
	return null


## Feeds a synthetic mouse-motion event through the official input pipeline
## (Input.parse_input_event), so hover reacts as if the mouse really moved.
## Viewport.push_input does NOT drive GUI hover on the root window, and
## Input.warp_mouse no-ops when the window is not focused -- this is the path
## that actually reaches Control mouse_entered/exited.
func _move_mouse_gui(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	Input.parse_input_event(ev)


func _shot(dir: String, idx: int, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%02d_%s.png" % [dir, idx, name])
	print("[uishot] saved ", name)


func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Starts a run and dies quickly â€” for capturing the game-over screen.
func _run_demoend() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		get_tree().quit(1)
	)
	for i in 10:
		await get_tree().process_frame
	var title := get_tree().current_scene
	if title != null and title.has_method("debug_start_run"):
		title.debug_start_run("Knight")
	for i in 60:
		await get_tree().process_frame
	var main := get_tree().current_scene
	if main != null and main.player != null:
		main.player.invulnerable_god = false
		main.player.invuln = 0.0
		main.player.take_damage(99999.0, main.player.global_position)
	for i in 200:
		await get_tree().process_frame
	get_tree().quit(0)
