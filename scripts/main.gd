class_name Main
extends Node2D
## Run orchestrator: builds the world, owns pools + spatial grid, spawns everything,
## routes level-ups/chests, handles win/lose flow and dev hotkeys.

const VIEW_HALF := Vector2(320, 180)  # world-space half view at zoom 2, 1280x720 window

var world: Node2D
var projectiles: Node2D
var fx_layer: Node2D
var dmg_layer: Node2D
var ground: Ground
var player: Player
var camera: PlayerCamera
var hud: Hud
var spawner: EnemySpawner
var grid := SpatialGrid.new()

var enemies: Array = []
var gems: Array = []
var breakables: Array = []
var active_boss: Boss = null
var active_shrine: Node2D = null
var active_monoliths: Array = []
var _awakened_monolith: Node2D = null
var _spawn_rune: Node2D = null
var active_portal: Node2D = null
var _gauntlet_boss_idx := 0
var _transitioning_stage := false
var spawn_cinematic_active := false
var weapon_nodes: Dictionary = {}   # id -> Weapon
var _greed_pack_seq := 0
var _greed_packs: Dictionary = {}   # pack_id -> remaining elites

var _enemy_pool: Array = []
var _proj_pool: Array = []
var _pickup_pool: Array = []

var game_over := false
var won := false
var frozen_until := 0.0
var blood_moon_until := 0.0

# Reusable grid-query buffers. Every weapon used to allocate a fresh Array
# per query per frame; with hundreds of enemies that is a lot of garbage.
var _grid_buf: Array = []
var _bomb_buf: Array = []

const CheatMenuScript = preload("res://scripts/ui/cheat_menu.gd")
const WorldShrineScript = preload("res://scripts/entities/world_shrine.gd")
const MonolithScript = preload("res://scripts/entities/monolith.gd")
const SpawnBeamScript = preload("res://scripts/entities/spawn_beam.gd")
const ForgeMenuScript = preload("res://scripts/ui/forge_menu.gd")
const ShrineMenuScript = preload("res://scripts/ui/shrine_menu.gd")
const ChestRewardMenuScript = preload("res://scripts/ui/chest_reward_menu.gd")

var levelup_menu: LevelUpMenu
var forge_menu: Control
var shrine_menu: Control
var chest_reward_menu: Control
var pause_menu: PauseMenu
var cheat_menu: Control
var end_screen: EndScreen
var _gem_merge_t := 2.0
var _dev_boss_i := 0
var _prewarm_tex_queue: Array[String] = []
var _prewarm_tileset_map := ""
var _prewarm_enemy_queue: Array[String] = []
var _prewarm_boss_queue: Array[String] = []
var _transition_veil: ColorRect = null


func _ready() -> void:
	randomize()
	G.new_run(G.hero_id)

	world = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	add_child(world)

	projectiles = Node2D.new()
	projectiles.name = "Projectiles"
	projectiles.z_index = 5
	add_child(projectiles)

	fx_layer = Node2D.new()
	fx_layer.name = "Fx"
	fx_layer.z_index = 8
	add_child(fx_layer)

	dmg_layer = Node2D.new()
	dmg_layer.name = "DamageNumbers"
	dmg_layer.z_index = 10
	add_child(dmg_layer)

	ground = Ground.new()
	ground.name = "Ground"
	ground.main = self
	ground.decor_layer = world   # decorations sort with the player by Y
	add_child(ground)
	move_child(ground, 0)

	player = Player.new()
	player.name = "Player"
	player.main = self
	world.add_child(player)
	G.player = player

	ground.setup(G.current_map_id(), player)

	camera = PlayerCamera.new()
	camera.name = "Camera"
	camera.target = player
	add_child(camera)

	spawner = EnemySpawner.new()
	spawner.name = "Spawner"
	add_child(spawner)

	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	hud_layer.layer = 1
	add_child(hud_layer)
	hud = Hud.new()
	hud.name = "HUD"
	hud.main = self
	hud_layer.add_child(hud)

	var menu_layer := CanvasLayer.new()
	menu_layer.name = "MenuLayer"
	menu_layer.layer = 2
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)

	levelup_menu = LevelUpMenu.new()
	levelup_menu.main = self
	menu_layer.add_child(levelup_menu)

	forge_menu = ForgeMenuScript.new()
	forge_menu.main = self
	menu_layer.add_child(forge_menu)

	shrine_menu = ShrineMenuScript.new()
	shrine_menu.main = self
	menu_layer.add_child(shrine_menu)

	chest_reward_menu = ChestRewardMenuScript.new()
	chest_reward_menu.main = self
	menu_layer.add_child(chest_reward_menu)

	pause_menu = PauseMenu.new()
	pause_menu.main = self
	menu_layer.add_child(pause_menu)

	cheat_menu = CheatMenuScript.new()
	cheat_menu.main = self
	menu_layer.add_child(cheat_menu)

	end_screen = EndScreen.new()
	end_screen.main = self
	menu_layer.add_child(end_screen)

	# Starting weapon node from G.weapons (seeded by hero choice).
	for id in G.weapons:
		_add_weapon_node(id)

	G.leveled_up.connect(_on_leveled_up)
	player.died.connect(_on_player_died)
	spawner.setup(self)
	SpriteLib.prewarm_shrines()
	hud.refresh_loadout()
	Sfx.music_for_map(G.current_map_id())
	_start_map_prewarm(G.current_map_id())
	if G.is_gauntlet():
		_start_gauntlet_stage(true)
	_play_spawn_beam()


func _process(_delta: float) -> void:
	_drain_map_prewarm()


func _start_map_prewarm(target_map_id: String) -> void:
	_prewarm_tex_queue.clear()
	_prewarm_enemy_queue.clear()
	_prewarm_boss_queue.clear()
	_prewarm_tileset_map = target_map_id
	for path in Ground.biome_texture_paths(target_map_id):
		if not SpriteLib.is_texture_cached(path):
			_prewarm_tex_queue.append(path)
	for section in DB.sections_for_map(target_map_id):
		for eid in DB.section_pool(section, 60.0):
			var s := str(eid)
			if not _prewarm_enemy_queue.has(s):
				_prewarm_enemy_queue.append(s)
	for b in DB.boss_schedule_for_map(target_map_id):
		var bid := str(b.get("id", ""))
		if not bid.is_empty() and not _prewarm_boss_queue.has(bid):
			_prewarm_boss_queue.append(bid)


func _drain_map_prewarm() -> void:
	if _prewarm_tex_queue.is_empty() and _prewarm_tileset_map.is_empty() \
			and _prewarm_enemy_queue.is_empty() and _prewarm_boss_queue.is_empty() \
			and (not Sfx.music_on or Sfx.is_music_name_cached("boss")):
		return
	var deadline := Time.get_ticks_usec() + 2500  # ~2.5ms per frame budget
	while not _prewarm_tex_queue.is_empty():
		SpriteLib.texture(_prewarm_tex_queue.pop_front())
		if Time.get_ticks_usec() >= deadline:
			return
	if not _prewarm_tileset_map.is_empty():
		Ground.prewarm_biome_tilesets(_prewarm_tileset_map)
		_prewarm_tileset_map = ""
		if Time.get_ticks_usec() >= deadline:
			return
	while not _prewarm_enemy_queue.is_empty():
		SpriteLib.enemy_frames(_prewarm_enemy_queue.pop_front())
		if Time.get_ticks_usec() >= deadline:
			return
	while not _prewarm_boss_queue.is_empty():
		SpriteLib.boss_frames(_prewarm_boss_queue.pop_front())
		if Time.get_ticks_usec() >= deadline:
			return
	if Sfx.music_on and not Sfx.is_music_name_cached("boss"):
		Sfx.prewarm_music_name("boss")


func _ensure_transition_veil() -> ColorRect:
	if _transition_veil != null and is_instance_valid(_transition_veil):
		return _transition_veil
	var layer := CanvasLayer.new()
	layer.name = "TransitionLayer"
	layer.layer = 3
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "TransitionVeil"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.04, 0.05, 0.09, 0.0)
	rect.visible = false
	layer.add_child(rect)
	_transition_veil = rect
	return rect


func _physics_process(delta: float) -> void:
	if game_over or won:
		return
	# Rebuild the spatial grid from alive enemies.
	grid.clear()
	for e in enemies:
		if is_instance_valid(e) and e.alive and not e.dying:
			grid.insert(e)
	# The boss is a valid target for every weapon system: nearest-target
	# picks (knives, boomerangs, homing bolts), projectile hit checks,
	# rect/circle AoE (whip, aura, orbit, holy water) and lightning all
	# resolve through the grid. Without this the player ignores the boss.
	if active_boss != null and is_instance_valid(active_boss) \
			and active_boss.alive and not active_boss.dying:
		grid.insert(active_boss)
	# Boss bar.
	if active_boss != null and is_instance_valid(active_boss):
		hud.update_boss(active_boss.hp, active_boss.max_hp)
	# Gem soft cap: merge the oldest low-tier gems together.
	_gem_merge_t -= delta
	if _gem_merge_t <= 0.0:
		_gem_merge_t = 1.0
		_merge_gems()
	# Subtle crimson world tint during Blood Moon frenzy.
	var target_tint := Color(1.14, 0.84, 0.84) if is_blood_moon() else Color(1, 1, 1)
	if world.modulate != target_tint:
		world.modulate = world.modulate.lerp(target_tint, minf(1.0, delta * 3.0))
	# Expire timed Greed Obelisk curses.
	if G.curse_might_mult < 1.0 and G.run_time > G.curse_might_until:
		G.curse_might_mult = 1.0
		G.recalc_stats()
		if hud != null:
			hud.toast("Your strength returns.")
	if G.curse_enemy_spd_mult > 1.0 and G.run_time > G.curse_enemy_spd_until:
		G.curse_enemy_spd_mult = 1.0
		if hud != null:
			hud.toast("The enemy frenzy subsides.")


# ---------------------------------------------------------------------------
# Spawning
# ---------------------------------------------------------------------------
## Active camera half-extents in world space (adapts to fullscreen / expand aspect).
func view_half() -> Vector2:
	if camera != null and is_instance_valid(camera):
		var vp := get_viewport()
		if vp != null:
			var vp_size := vp.get_visible_rect().size
			if vp_size.x > 0.0 and vp_size.y > 0.0 and camera.zoom.x > 0.0 and camera.zoom.y > 0.0:
				return (vp_size * 0.5) / camera.zoom
	return VIEW_HALF


func view_center() -> Vector2:
	if camera != null and is_instance_valid(camera):
		return camera.get_screen_center_position()
	return player.global_position if player != null else Vector2.ZERO


func ring_pos(dist := 0.0) -> Vector2:
	var d := dist
	if d <= 0.0:
		var corner := view_half().length()
		d = corner + randf_range(44.0, 84.0)
	return view_center() + Vector2.from_angle(randf() * TAU) * d


## Reposition an off-screen straggler just outside the visible screen edge,
## biased ahead of the player's movement direction (Vampire Survivors style)
## so slow enemies left behind never clog MAX_ENEMIES and stall spawning.
func wrap_enemy_pos() -> Vector2:
	var base_ang := player.aim_dir.angle() if player.aim_dir.length_squared() > 0.001 else randf() * TAU
	var angle := base_ang + randf_range(-1.9, 1.9)
	var dir := Vector2.from_angle(angle)
	var vh := view_half()
	var tx := vh.x / maxf(0.001, absf(dir.x))
	var ty := vh.y / maxf(0.001, absf(dir.y))
	var t := minf(tx, ty) + 52.0
	return view_center() + dir * t


## Spawn a normal enemy.
##   scale      — per-tier multipliers from the spawn section (hp/dmg/spd),
##                applied on top of the global difficulty curve.
##   elite_scale — hp/dmg multipliers used when `is_elite` is true.
func spawn_enemy(id: String, pos: Vector2, is_elite := false, warmup := 0.0, scale := {}, elite_scale := {}) -> Enemy:
	var e: Enemy = _acquire_enemy()
	var data: Dictionary = DB.enemy_data(id)
	data["_id"] = id
	var diff: Dictionary = DB.difficulty(float(G.run_time) / 60.0)
	var hp_mult := float(diff["hp"]) * float(scale.get("hp", 1.0))
	var dmg_mult := float(diff["dmg"]) * float(scale.get("dmg", 1.0))
	var spd_mult := float(diff["spd"]) * float(scale.get("spd", 1.0))
	e.setup(self, data, pos, hp_mult, dmg_mult, spd_mult, is_elite, warmup, elite_scale)
	# Fewer enemies have to be worth more XP, otherwise the level-up curve
	# stalls (the tier multiplier is per spawn era).
	var xp_mult := float(scale.get("xp", 1.0))
	if not is_equal_approx(xp_mult, 1.0):
		e.xp_value = maxi(1, int(round(float(e.xp_value) * xp_mult)))
	enemies.append(e)
	return e


## Per-tier multipliers of the current spawn section. Event spawns use them
## too, so a ring of Mummies in the late game is as tough as the Mummies
## that walk in from the edge.
func current_section_scale() -> Dictionary:
	return DB.section_scale(DB.section_for_minute(G.effective_run_minute(), G.current_map_id()))


func spawn_event_ring(id: String, count: int) -> void:
	var scale := current_section_scale()
	var r := maxf(300.0, view_half().length() + 40.0)
	var ctr := view_center()
	for i in count:
		if enemies.size() >= DB.MAX_ENEMIES:
			return
		var a := TAU * float(i) / float(count)
		var pos := ctr + Vector2.from_angle(a) * r
		spawn_enemy(id, pos, false, 0.6, scale)


func spawn_event_rush(id: String, count: int) -> void:
	var side := randi() % 4
	var dir: Vector2 = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][side]
	var perp := dir.orthogonal()
	var vh := view_half()
	var d := (vh.x if absf(dir.x) > 0.5 else vh.y) + 64.0
	var ctr := view_center()
	var scale := current_section_scale()
	for i in count:
		if enemies.size() >= DB.MAX_ENEMIES:
			return
		var t := (float(i) - float(count) * 0.5) * 26.0
		spawn_enemy(id, ctr + dir * d + perp * t, false, 0.0, scale)


func spawn_event_swarm(id: String, count: int) -> void:
	var scale := current_section_scale()
	for i in count:
		if enemies.size() >= DB.MAX_ENEMIES:
			return
		spawn_enemy(id, ring_pos(), false, 0.0, scale)


## Treasure goblin: a gold Mimic that flees — kill it fast for a coin shower,
## or it escapes (Enemy timer -> Main.on_goblin_escaped).
func spawn_event_goblin() -> void:
	hud.banner(L.t("banner.goblin"), UiText.COL_GOLD)
	var e := spawn_enemy("Mimic", ring_pos(360.0), false, 0.4, current_section_scale())
	e.make_goblin()


func on_goblin_escaped(e: Enemy) -> void:
	hud.banner(L.t("banner.goblin_escaped"), UiText.COL_RED)
	Fx.poof(fx_layer, e.global_position, 1.2)
	e.dying = true
	e.alive = false
	release_enemy(e)


## One-use healing fountain that appears nearby and dries up after a while.
func spawn_event_fountain() -> void:
	hud.banner(L.t("banner.fountain"), UiText.COL_GREEN)
	spawn_pickup("fountain", 0, ring_pos(220.0)).make_stationary(45.0)


## Several elites from the current spawn section's roster close in from all
## sides. The elite multipliers come from the section too, so a late-game
## elite is tougher in every way (not just bigger).
## Tightly bunched flock (e.g. Dungeon bats, Grass crows) swooping straight
## across the arena from one edge and despawning cleanly on the far side.
## Called directly by bosses (e.g. Vampire Lord) for silent swarms, or via
## `spawn_event_flyby()` for periodic map events with a HUD banner.
func spawn_flyby_flock(id: String, count: int, spd_mult := 2.25, life := 9.0) -> void:
	if player == null:
		return
	var angle := randf() * TAU
	var edge_dir := Vector2.from_angle(angle)
	var vh := view_half()
	var tx := vh.x / maxf(0.001, absf(edge_dir.x))
	var ty := vh.y / maxf(0.001, absf(edge_dir.y))
	var origin := view_center() + edge_dir * (minf(tx, ty) + 68.0)
	var aim_pt := player.global_position + Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0))
	var fly_dir := (aim_pt - origin).normalized()
	var perp := fly_dir.orthogonal()
	var scale := current_section_scale()
	for i in count:
		if enemies.size() >= DB.MAX_ENEMIES:
			return
		var off := fly_dir * randf_range(-42.0, 42.0) + perp * randf_range(-52.0, 52.0)
		var e := spawn_enemy(id, origin + off, false, 0.0, scale)
		e.make_flyby(fly_dir, spd_mult, life)


func spawn_event_flyby(id: String, count: int, _banner_key: String) -> void:
	spawn_flyby_flock(id, count)


## Two thick, tightly grouped walls of enemies closing in from opposite sides.
func spawn_event_pincer(id: String, count_per_side: int) -> void:
	var horiz := randf() < 0.5
	var dir := Vector2.RIGHT if horiz else Vector2.DOWN
	var perp := dir.orthogonal()
	var vh := view_half()
	var dist := (vh.x if horiz else vh.y) + 52.0
	var ctr := view_center()
	var scale := current_section_scale()
	var rows := 2
	var per_row := maxi(1, int(ceil(float(count_per_side) / float(rows))))
	for side: float in [-1.0, 1.0]:
		var spawned := 0
		for row in rows:
			for i in per_row:
				if spawned >= count_per_side or enemies.size() >= DB.MAX_ENEMIES:
					break
				var stagger := 9.0 if (row % 2 == 1) else 0.0
				var t := (float(i) - float(per_row - 1) * 0.5) * 18.0 + stagger
				var depth := float(row) * 16.0
				var pos: Vector2 = ctr + dir * ((dist + depth) * side) + perp * t
				spawn_enemy(id, pos, false, 0.0, scale)
				spawned += 1


func start_blood_moon(dur := 18.0) -> void:
	blood_moon_until = G.run_time + dur
	hud.banner(L.t("banner.blood_moon"), UiText.COL_RED)
	Sfx.play("boss_roar", -6.0)


func is_blood_moon() -> bool:
	return G.run_time < blood_moon_until


func spawn_event_elite_wave(count: int) -> void:
	var section: Dictionary = DB.section_for_minute(G.effective_run_minute(), G.current_map_id())
	var dedicated: Array = section.get("dedicated_elites", [])
	var pool: Array = DB.section_roster(section)
	var scale: Dictionary = DB.section_scale(section)
	var elite_scale: Dictionary = DB.section_elite_scale(section)
	for i in count:
		if enemies.size() >= DB.MAX_ENEMIES:
			return
		var a := TAU * float(i) / float(count)
		var id := ""
		if not dedicated.is_empty() and (i == 0 or pool.is_empty()):
			id = str(dedicated[randi() % dedicated.size()])
		else:
			id = str(pool[randi() % pool.size()])
		spawn_enemy(id, view_center() + Vector2.from_angle(a) * maxf(300.0, view_half().length() + 44.0), true, 0.6, scale, elite_scale)


## Spawn a boss. `dist` is the distance from the player: scheduled bosses
## announce themselves from far away, debug spawns start close enough to
## fight right away.
func spawn_boss(id: String, dist := 480.0) -> void:
	if active_boss != null and is_instance_valid(active_boss):
		return
	var b := Boss.new()
	b.main = self
	b.hp_changed.connect(_on_boss_hp_changed)
	world.add_child(b)
	var spawn_d := maxf(dist, view_half().length() + 60.0) if dist >= 400.0 else dist
	b.setup(self, id, ring_pos(spawn_d))
	active_boss = b
	var title := str(DB.BOSSES[id].get("title", id))
	hud.show_boss(title, b.hp, b.max_hp)
	hud.banner(L.f("banner.boss_approaches_fmt", [title]), UiText.COL_RED)
	Sfx.play("boss_roar", 0.0, 0.02)
	Sfx.music("boss")


## Boss HP changed -> the boss bar follows it immediately.
func _on_boss_hp_changed(hp: float, max_hp: float) -> void:
	if hud != null:
		hud.update_boss(hp, max_hp)


func on_boss_died(b: Boss) -> void:
	G.record_bestiary(b.id)
	var pos := b.global_position
	Fx.sparkle(fx_layer, pos + Vector2(0, -10), 1.5)
	if b.is_final:
		hud.hide_boss()
		var boss_title := str(DB.BOSSES.get(b.id, {}).get("title", b.id))
		win_run(boss_title)
		return
	# Loot shower for non-final bosses.
	for type in DB.split_gems(int(DB.BOSSES[b.id]["xp"])):
		spawn_pickup(type, DB.gem_value_of(type), pos + Vector2(randf_range(-14, 14), randf_range(-14, 14)))
	spawn_pickup("chest", 0, pos + Vector2(10, 0))
	spawn_pickup("coin_bag", 0, pos + Vector2(-10, 6))
	if G.endless:
		spawn_pickup("coin_bag", 0, pos + Vector2(0, -10))
	if _awakened_monolith != null and is_instance_valid(_awakened_monolith):
		_awakened_monolith.shatter()
		_awakened_monolith = null
	if G.is_gauntlet() and not G.endless:
		G.gauntlet_monoliths_cleared += 1
		if hud != null:
			hud.update_gauntlet_status()
		if G.gauntlet_monoliths_cleared >= DB.MONOLITH_COUNT and G.has_next_gauntlet_map():
			_ascend_to_next_gauntlet_map()
			return
		elif G.gauntlet_monoliths_cleared < DB.MONOLITH_COUNT:
			_spawn_next_gauntlet_monolith()
	hud.banner(L.t("banner.boss_slain"), UiText.COL_GOLD)


func release_boss(b: Boss) -> void:
	if b == active_boss:
		active_boss = null
		hud.hide_boss()
		if not won and not game_over:
			Sfx.music_for_map(G.current_map_id())
	if won or game_over:
		grid.clear()
	b.queue_free()


func spawn_drops(e: Enemy) -> void:
	var pos := e.global_position
	if e.goblin:
		# Treasure goblin payday: coin shower + bags, no gems.
		hud.banner(L.t("banner.goblin_loot"), UiText.COL_GOLD)
		for i in 6:
			spawn_pickup("coin", 0, pos + Vector2(randf_range(-18, 18), randf_range(-18, 18)))
		spawn_pickup("coin_bag", 0, pos + Vector2(0, 10))
		spawn_pickup("coin_bag", 0, pos + Vector2(-12, -8))
		Fx.sparkle(fx_layer, pos, 1.6)
		return
	var blood_moon := is_blood_moon()
	if e.xp_value > 0:
		_spawn_clustered_gems(e.xp_value * (2 if blood_moon else 1), pos)
	var luck := float(G.stats.get("luck", 0.0))
	if e.gold_drop_mult > 1:
		for _i in e.gold_drop_mult:
			spawn_pickup("coin", 0, pos + Vector2(randf_range(-16, 16), randf_range(-16, 16)))
		spawn_pickup("coin_bag", 0, pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)))
	elif randf() < 0.08 + luck * 0.02:
		spawn_pickup("coin", 0, pos)
	if e.elite:
		if e.greed_pack_id > 0:
			var rem: int = int(_greed_packs.get(e.greed_pack_id, 1)) - 1
			if rem <= 0:
				_greed_packs.erase(e.greed_pack_id)
				spawn_pickup("chest", 0, pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)))
			else:
				_greed_packs[e.greed_pack_id] = rem
			return
		spawn_pickup("chest", 0, pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)))
		return
	if randf() < 0.004 + luck * 0.0012:
		spawn_pickup("heart", 0, pos)
	elif randf() < 0.002 + luck * 0.0006:
		spawn_pickup("meat", 0, pos)
	elif randf() < 0.002 + luck * 0.0005:
		spawn_pickup("idol", 0, pos)   # secret: Golden Idol, +150 gold
	elif randf() < 0.002 + luck * 0.0005:
		spawn_pickup("skull", 0, pos)  # secret: Arcane Relic, XP surge + gem pull
	elif randf() < 0.003:
		var special: String = ["magnet", "bomb", "clock"][randi() % 3]
		spawn_pickup(special, 0, pos)


func _spawn_clustered_gems(xp_val: int, pos: Vector2) -> void:
	# If a recent loose gem sits right here (e.g. a dense clump dying on the
	# same Aura tick), fold the XP into it instead of stacking dozens of blue
	# gem nodes on the same pixel.
	var merge_r2 := 26.0 * 26.0
	var tail_start := maxi(0, gems.size() - 16)
	for i in range(gems.size() - 1, tail_start - 1, -1):
		var g: PickupEnt = gems[i]
		if is_instance_valid(g) and not g._pooled and g.position.distance_squared_to(pos) <= merge_r2:
			g.upgrade_gem(xp_val)
			return
	for type in DB.split_gems(xp_val):
		spawn_pickup(type, DB.gem_value_of(type), pos)


func spawn_pickup(type: String, value: int, pos: Vector2) -> PickupEnt:
	var p: PickupEnt = _acquire_pickup()
	p.setup(self, type, value, pos)
	if type.begins_with("gem"):
		gems.append(p)
	return p


func pull_all_gems() -> void:
	if player != null:
		Fx.spawn(fx_layer, player.global_position, "vacuum_pull", 1.0)
	for g in gems:
		if is_instance_valid(g):
			g.pull_all()


func bomb() -> void:
	Sfx.play("bomb", -2.0)
	_bomb_buf.clear()
	grid.query_circle(player.global_position, 420.0, _bomb_buf)
	var fx_count := 0
	for e in _bomb_buf:
		if e == null or not is_instance_valid(e) or not e.alive:
			continue
		Combat.hit_fixed(self, e, 250.0, player.global_position, 200.0)
		if fx_count < 40:
			Fx.explosion(fx_layer, e.global_position, randf_range(0.8, 1.3))
			fx_count += 1


func freeze_all(dur: float) -> void:
	frozen_until = G.run_time + dur
	Sfx.play("freeze", -2.0)
	if player != null:
		Fx.spawn(fx_layer, player.global_position, "time_stop", 1.0)


## End the time stop early. Used by the smoke test: the clock pickup's
## 5s freeze suppresses weapon fire, which would otherwise make the
## "weapons damage the boss" check depend on how long ago it was picked up.
func clear_freeze() -> void:
	frozen_until = 0.0


func is_frozen() -> bool:
	return G.run_time < frozen_until


func lightning_strike(pos: Vector2, damage: float, radius: float, kb: float, weapon_id := "lightning", evolved := false) -> void:
	# Shine a brief heavenly light shaft on the target before the blade slams down.
	var beam := HeavenBeamStrike.new()
	beam.position = pos
	beam.radius = radius
	beam.evolved = evolved
	fx_layer.add_child(beam)
	var r_norm := clampf(radius / 26.0, 0.85, 1.45)
	var sc := (0.58 if evolved else 0.72) * r_norm
	var sheet_key := "lightning_evo" if evolved else "lightning"
	var y_off := (-34.0 if evolved else -26.0) * sc
	var tw := create_tween()
	tw.tween_interval(0.20)
	tw.tween_callback(func():
		if is_instance_valid(fx_layer):
			Fx.play_strip(fx_layer, pos + Vector2(0, y_off), DB.PROJ_SHEETS[sheet_key], sc))
	_grid_buf.clear()
	grid.query_circle(pos, radius, _grid_buf)
	for e in _grid_buf:
		if e != null and is_instance_valid(e) and e.alive:
			Combat.hit(self, e, damage, pos, kb, 2.0, weapon_id)
	hit_breakables_circle(pos, radius, damage)


class HeavenBeamStrike extends Node2D:
	var radius := 26.0
	var evolved := false
	var _t := 0.0
	const DURATION := 0.34

	func _ready() -> void:
		z_index = 7

	func _process(delta: float) -> void:
		_t += delta
		if _t >= DURATION:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p := clampf(_t / DURATION, 0.0, 1.0)
		var alpha := sin(p * PI)
		var col_beam := Color(1.0, 0.92, 0.55, 0.26 * alpha) if evolved else Color(0.88, 0.97, 1.0, 0.38 * alpha)
		var col_core := Color(1.0, 1.0, 0.92, 0.52 * alpha) if evolved else Color(1.0, 1.0, 0.96, 0.72 * alpha)
		var w_outer := clampf(radius * 0.36, 7.0, 16.0) * (1.0 - 0.25 * p)
		var w_inner := w_outer * 0.38
		# Narrow vertical heavenly shaft ending in a compact ground halo.
		draw_rect(Rect2(-w_outer * 0.5, -160.0, w_outer, 160.0), col_beam)
		draw_rect(Rect2(-w_inner * 0.5, -160.0, w_inner, 160.0), col_core)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
		var ring_r := clampf(radius * 0.48, 10.0, 22.0) * lerpf(0.65, 1.0, p)
		draw_circle(Vector2.ZERO, ring_r * 0.80, Color(col_beam.r, col_beam.g, col_beam.b, (0.34 if evolved else 0.46) * alpha))
		draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 20, Color(col_core.r, col_core.g, col_core.b, (0.64 if evolved else 0.82) * alpha), 1.8)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func hit_breakables_circle(pos: Vector2, radius: float, dmg: float) -> void:
	if breakables.is_empty():
		return
	for i in range(breakables.size() - 1, -1, -1):
		var b = breakables[i]
		if b == null or not is_instance_valid(b) or not b.alive:
			continue
		var r := radius + float(b.radius)
		if b.global_position.distance_squared_to(pos) <= r * r:
			b.take_damage(dmg)


func hit_breakables_rect(rect: Rect2, dmg: float) -> void:
	if breakables.is_empty():
		return
	for i in range(breakables.size() - 1, -1, -1):
		var b = breakables[i]
		if b == null or not is_instance_valid(b) or not b.alive:
			continue
		if rect.grow(float(b.radius)).has_point(b.global_position):
			b.take_damage(dmg)


func spawn_breakable_drop(pos: Vector2) -> void:
	var roll := randf()
	var luck := float(G.stats.get("luck", 0.0))
	var special_ch := 0.05 + luck * 0.01
	if roll < special_ch:
		var special: String = ["magnet", "bomb", "clock"][randi() % 3]
		spawn_pickup(special, 0, pos)
	elif roll < special_ch + 0.06:
		spawn_pickup("heart" if randf() < 0.70 else "meat", 0, pos)
	elif roll < special_ch + 0.21:
		spawn_pickup("coin_bag", 0, pos)
	else:
		spawn_pickup("coin", 0, pos)


func spawn_pool(pos: Vector2, weapon_id: String, wstats: Dictionary, _lvl: int, evo: bool) -> void:
	var pool := GroundPool.new()
	world.add_child(pool)
	var area := float(wstats["area"]) * float(G.stats.get("area", 1.0))
	var slow := float(wstats.get("slow", 0.0))
	pool.weapon_id = weapon_id
	var dur := float(wstats["duration"]) * float(G.stats.get("duration", 1.0))
	pool.setup(self, pos, 34.0 * area, float(wstats["damage"]), float(wstats["interval"]), dur, float(wstats["knockback"]), slow, 0.0, 0.0, "holy_flames_evo" if evo else "holy_flames")


func enemies_on_screen(max_n: int) -> Array:
	var vh := view_half() + Vector2(20, 20)
	var rect := Rect2(view_center() - vh, vh * 2.0)
	var found: Array = []
	grid.query_rect(rect, found)
	if found.size() > max_n:
		found.resize(max_n)
	return found


## True when `pos` lies inside the active camera viewport (plus `margin` world px).
func is_in_camera_view(pos: Vector2, margin := 24.0) -> bool:
	var center := view_center()
	var half_m := view_half() + Vector2(margin, margin)
	return absf(pos.x - center.x) <= half_m.x and absf(pos.y - center.y) <= half_m.y


# ---------------------------------------------------------------------------
# Pools
# ---------------------------------------------------------------------------
func _swap_pop(arr: Array, item) -> void:
	var idx := arr.find(item)
	if idx < 0:
		return
	var last := arr.size() - 1
	if idx != last:
		arr[idx] = arr[last]
	arr.pop_back()


func _acquire_enemy() -> Enemy:
	if not _enemy_pool.is_empty():
		var e: Enemy = _enemy_pool.pop_back()
		e._pooled = false
		e.show()
		e.set_physics_process(true)
		return e
	var e := Enemy.new()
	world.add_child(e)
	return e


func release_enemy(e: Enemy) -> void:
	if e._pooled:
		return
	e._pooled = true
	e.alive = false
	_swap_pop(enemies, e)
	e.hide()
	e.set_physics_process(false)
	if e.sprite != null:
		e.sprite.stop()
	_enemy_pool.append(e)


func acquire_proj() -> Projectile:
	if not _proj_pool.is_empty():
		var p: Projectile = _proj_pool.pop_back()
		p.show()
		return p
	var p := Projectile.new()
	return p


func release_proj(p: Projectile) -> void:
	if p.get_parent() != null:
		projectiles.remove_child(p)
	p.hide()
	_proj_pool.append(p)


func _acquire_pickup() -> PickupEnt:
	if not _pickup_pool.is_empty():
		var p: PickupEnt = _pickup_pool.pop_back()
		p._pooled = false
		p.show()
		p.set_physics_process(true)
		return p
	var p := PickupEnt.new()
	world.add_child(p)
	return p


func release_pickup(p: PickupEnt) -> void:
	if p._pooled:
		return
	p._pooled = true
	if p.type.begins_with("gem"):
		_swap_pop(gems, p)
	p.hide()
	p.set_physics_process(false)
	if p.sprite != null:
		p.sprite.stop()
	_pickup_pool.append(p)


func _merge_gems() -> void:
	while gems.size() > DB.GEM_SOFT_CAP and gems.size() >= 2:
		var a: PickupEnt = gems[0]
		var b: PickupEnt = gems[1]
		if not is_instance_valid(a) or not is_instance_valid(b):
			gems = gems.filter(func(g: PickupEnt) -> bool: return is_instance_valid(g))
			continue
		var total := a.value + b.value
		var mid := (a.global_position + b.global_position) * 0.5
		release_pickup(b)
		a.value = total
		a.type = DB.gem_tier_for(total)
		a.setup(self, a.type, total, mid, false)
		# Re-insert at the end so it is not merged again immediately.
		gems.erase(a)
		gems.append(a)


# ---------------------------------------------------------------------------
# Weapons & upgrades
# ---------------------------------------------------------------------------
func _add_weapon_node(id: String) -> void:
	if weapon_nodes.has(id):
		return
	var w := Weapon.new()
	w.main = self
	player.add_weapon_node(w)
	w.setup(self, player, id, int(G.weapons[id]), false)
	weapon_nodes[id] = w


func apply_choice(c: Dictionary) -> String:
	var text := ""
	match c["kind"]:
		"new_weapon":
			var id: String = c["id"]
			G.weapons[id] = 1
			_add_weapon_node(id)
			text = L.f("toast.learned_fmt", [DB.WEAPONS[id]["name"]])
		"weapon":
			var id: String = c["id"]
			G.weapons[id] = int(G.weapons[id]) + 1
			if weapon_nodes.has(id):
				# Keep the node's level in sync with the run state before
				# refreshing, so the new stats (and any level-only mechanic
				# flag) are computed for the level we just reached.
				weapon_nodes[id].lvl = int(G.weapons[id])
				weapon_nodes[id].refresh()
			text = L.f("toast.weapon_lv_fmt", [DB.WEAPONS[id]["name"], G.weapons[id]])
		"evo":
			var id: String = c["id"]
			G.evolved[id] = true
			if weapon_nodes.has(id):
				weapon_nodes[id].is_evolved = true
				weapon_nodes[id].refresh()
			text = L.f("toast.evolved_fmt", [DB.WEAPONS[id]["evo"]["name"]])
		"new_passive", "passive":
			var id: String = c["id"]
			G.passives[id] = int(G.passives.get(id, 0)) + 1
			G.recalc_stats()
			if id == "area":
				_refresh_persistent_weapons()
			text = L.f("toast.passive_rank_fmt", [DB.PASSIVES[id]["name"], G.passives[id]])
		"bonus":
			match c["id"]:
				"feast":
					player.heal(player.max_hp * 0.4)
					text = L.t("toast.feast")
				"treasure":
					G.add_gold(25)
					text = L.f("toast.treasure_fmt", [25])
				"vitality":
					G.bonus_max_hp += 10
					G.recalc_stats()
					text = L.f("toast.vitality_fmt", [10])
	Sfx.play("levelup", -4.0)
	hud.refresh_loadout()
	return text


func _build_chest_card(c: Dictionary, fallback_text: String) -> Dictionary:
	var kind := str(c.get("kind", ""))
	var cid := str(c.get("id", ""))
	var d_name := fallback_text
	var d_delta := ""
	var icon_tex: Texture2D = null
	var is_evo := kind == "evo"
	match kind:
		"new_weapon":
			d_name = str(DB.WEAPONS[cid]["name"])
			d_delta = "NEW!"
			icon_tex = SpriteLib.weapon_icon(cid, false)
		"weapon":
			var new_lv := int(G.weapons.get(cid, 1))
			d_name = str(DB.WEAPONS[cid]["name"])
			d_delta = "Lv %d -> Lv %d" % [maxi(1, new_lv - 1), new_lv]
			icon_tex = SpriteLib.weapon_icon(cid, false)
		"evo":
			d_name = str(DB.WEAPONS[cid]["evo"]["name"])
			d_delta = "EVOLVED!"
			icon_tex = SpriteLib.weapon_icon(cid, true)
		"new_passive":
			d_name = str(DB.PASSIVES[cid]["name"])
			d_delta = "NEW!"
			icon_tex = SpriteLib.passive_icon(cid)
		"passive":
			var new_rk := int(G.passives.get(cid, 1))
			d_name = str(DB.PASSIVES[cid]["name"])
			d_delta = "Rank %d -> Rank %d" % [maxi(1, new_rk - 1), new_rk]
			icon_tex = SpriteLib.passive_icon(cid)
		"bonus":
			d_name = fallback_text
			d_delta = "BONUS"
			icon_tex = SpriteLib.passive_icon("luck" if cid == "treasure" else "max_hp")
	return {
		"kind": kind,
		"id": cid,
		"name": d_name,
		"delta": d_delta,
		"icon": icon_tex,
		"is_evo": is_evo,
	}


var _pending_chest_pulses: Array = []


func _on_chest_reward_closed() -> void:
	if not levelup_menu.visible and not pause_menu.visible \
			and (forge_menu == null or not forge_menu.visible) \
			and (shrine_menu == null or not shrine_menu.visible) \
			and (cheat_menu == null or not cheat_menu.visible):
		get_tree().paused = false
	if hud != null and hud.has_method("pulse_loadout_slot"):
		for p in _pending_chest_pulses:
			hud.pulse_loadout_slot(str(p.get("kind", "")), str(p.get("id", "")))
	_pending_chest_pulses.clear()


func open_chest(pos: Vector2) -> void:
	Fx.sparkle(fx_layer, pos, 1.4)
	Sfx.play("chest", -2.0)
	if G.endless:
		var cards: Array[Dictionary] = []
		var endless_pulses: Array = []
		var rewards: PackedStringArray = []
		var icon_path := ""
		var any_evo := false
		for _i in 3:
			var c: Dictionary = {}
			for wid in G.weapons:
				if DB.evolution_ready(str(wid), G.weapons, G.evolved, G.passives):
					c = {"kind": "evo", "id": str(wid)}
					break
			if c.is_empty():
				var choices := G.build_choices()
				c = choices[0]
			var kind := str(c.get("kind", ""))
			if icon_path.is_empty():
				if kind == "new_weapon" or kind == "weapon" or kind == "evo":
					icon_path = DB.weapon_icon_path(str(c.get("id", "")), kind == "evo")
				elif kind == "new_passive" or kind == "passive":
					icon_path = DB.passive_icon_path(str(c.get("id", "")))
			if kind == "evo":
				any_evo = true
			var r_text := apply_choice(c)
			rewards.append(r_text)
			cards.append(_build_chest_card(c, r_text))
			var cid := str(c.get("id", ""))
			if not cid.is_empty():
				endless_pulses.append({"kind": kind, "id": cid})
		if chest_reward_menu != null and not game_over and not won:
			_pending_chest_pulses = endless_pulses
			chest_reward_menu.open(cards)
		else:
			hud.show_chest_reward(L.f("toast.endless_chest_fmt", [" · ".join(rewards)]), icon_path, any_evo)
		return
	# Prioritize any ready weapon evolution when opening a boss/elite chest.
	var c: Dictionary = {}
	for wid in G.weapons:
		if DB.evolution_ready(str(wid), G.weapons, G.evolved, G.passives):
			c = {"kind": "evo", "id": str(wid)}
			break
	if c.is_empty():
		var choices := G.build_choices()
		c = choices[0]
	var text := apply_choice(c)
	var icon_path := ""
	var kind := str(c.get("kind", ""))
	if kind == "new_weapon" or kind == "weapon" or kind == "evo":
		icon_path = DB.weapon_icon_path(str(c.get("id", "")), kind == "evo")
	elif kind == "new_passive" or kind == "passive":
		icon_path = DB.passive_icon_path(str(c.get("id", "")))
	if chest_reward_menu != null and not game_over and not won:
		_pending_chest_pulses = [{"kind": kind, "id": str(c.get("id", ""))}]
		chest_reward_menu.open([_build_chest_card(c, text)])
	else:
		hud.show_chest_reward(L.t("toast.chest") + " " + text, icon_path, kind == "evo")


# ---------------------------------------------------------------------------
# Level-up flow
# ---------------------------------------------------------------------------
func _on_leveled_up(_level: int) -> void:
	if game_over or won:
		return
	Fx.spawn(fx_layer, player.global_position, "level_up", 1.2)
	Sfx.play("levelup", -2.0)
	_open_levelup()


func _open_levelup() -> void:
	get_tree().paused = true
	levelup_menu.open(G.build_choices())


func _on_choice_made() -> void:
	G.pending_levels -= 1
	if G.pending_levels > 0:
		levelup_menu.open(G.build_choices())
	else:
		levelup_menu.close()
		if not pause_menu.visible and (forge_menu == null or not forge_menu.visible) and (shrine_menu == null or not shrine_menu.visible) and (cheat_menu == null or not cheat_menu.visible):
			get_tree().paused = false
			_levelup_shockwave()


# ---------------------------------------------------------------------------
# World Shrines (Phase 2)
# ---------------------------------------------------------------------------
func spawn_shrine(shrine_id := "", pos := Vector2.INF, replace_existing := false) -> Node2D:
	if active_shrine != null and is_instance_valid(active_shrine):
		if not replace_existing:
			return active_shrine
		active_shrine.queue_free()
		active_shrine = null
	var sid := shrine_id
	if sid.is_empty() or not DB.SHRINES.has(sid):
		sid = str(DB.SHRINE_ORDER[randi() % DB.SHRINE_ORDER.size()])
	var spawn_pos := pos
	if not spawn_pos.is_finite():
		var origin := player.global_position if player != null else Vector2.ZERO
		spawn_pos = origin + Vector2.from_angle(randf() * TAU) * randf_range(DB.SHRINE_SPAWN_MIN_DIST, DB.SHRINE_SPAWN_MAX_DIST)
	var shrine: Node2D = WorldShrineScript.new()
	shrine.name = "WorldShrine"
	world.add_child(shrine)
	shrine.setup(self, sid, spawn_pos)
	active_shrine = shrine
	if hud != null:
		var sname := str(DB.SHRINES[sid].get("name", "Shrine"))
		hud.banner(L.f("banner.shrine_fmt", [sname.to_upper()]), UiText.COL_GOLD)
	Sfx.play("chest", -5.0)
	return shrine


func clear_shrine(shrine: Node2D) -> void:
	if active_shrine == shrine:
		active_shrine = null


# ---------------------------------------------------------------------------
# Gauntlet Mode — Monoliths, Rift Portal & Sectioned Map Transitions
# ---------------------------------------------------------------------------
func _start_gauntlet_stage(is_initial := false) -> void:
	_gauntlet_boss_idx = 0
	_spawn_next_gauntlet_monolith()
	if hud != null:
		hud.update_gauntlet_status()
		var map_name := str(DB.MAPS.get(G.current_map_id(), {}).get("name", G.current_map_id())).to_upper()
		hud.banner(map_name, UiText.COL_GOLD)
	if not is_initial and player != null and is_instance_valid(player):
		Fx.shockwave(fx_layer, player.global_position, 90.0, Color(0.30, 0.92, 1.0), 0.45)
		Fx.sparkle(fx_layer, player.global_position, 1.5)


func _spawn_next_gauntlet_monolith() -> void:
	for m in active_monoliths:
		if is_instance_valid(m):
			m.queue_free()
	active_monoliths.clear()
	if _awakened_monolith != null and is_instance_valid(_awakened_monolith):
		_awakened_monolith.queue_free()
		_awakened_monolith = null
	if _spawn_rune != null and is_instance_valid(_spawn_rune):
		_spawn_rune.queue_free()
		_spawn_rune = null
	var origin := player.global_position if player != null else Vector2.ZERO
	var ang := randf() * TAU
	var dist := randf_range(DB.MONOLITH_SPAWN_MIN_DIST, DB.MONOLITH_SPAWN_MAX_DIST)
	var pos := origin + Vector2.from_angle(ang) * dist
	var m: Node2D = MonolithScript.new()
	m.name = "Monolith_%d" % (G.gauntlet_monoliths_cleared + 1)
	world.add_child(m)
	m.setup(self, "monolith", pos, G.current_map_id())
	active_monoliths.append(m)


func on_monolith_activated(m: Node2D) -> void:
	active_monoliths.erase(m)
	_awakened_monolith = m
	# Spawn a native horde around the Monolith alongside the boss!
	spawn_shrine_pressure_wave(m.global_position, 14, false)
	var sched := DB.boss_schedule_for_map(G.current_map_id())
	if sched.is_empty():
		return
	var idx := mini(_gauntlet_boss_idx, sched.size() - 1)
	var boss_id := str(sched[idx]["id"])
	_gauntlet_boss_idx += 1
	spawn_boss(boss_id, 260.0)


func _is_headless_fast() -> bool:
	return G.smoketest or DisplayServer.get_name() == "headless"


## ~1.0s downward light-beam arrival animation that spawns the player onto any
## map (runs on initial run start in both Classic and Gauntlet, and after every
## Gauntlet map transition).
func _play_spawn_beam() -> void:
	if player == null or not is_instance_valid(player):
		return
	if _is_headless_fast():
		spawn_cinematic_active = false
		player.visible = true
		player.set_physics_process(true)
		return
	spawn_cinematic_active = true
	player.visible = false
	player.set_physics_process(false)
	player.invuln = maxf(player.invuln, 2.2)
	var beam_col := DB.monolith_color(G.current_map_id()).lerp(Color(0.95, 0.98, 1.0), 0.55)
	var beam: Node2D = SpawnBeamScript.new()
	fx_layer.add_child(beam)
	beam.setup(player.global_position, "arrive", beam_col)
	beam.revealed.connect(func() -> void:
		Sfx.play("crash_land", 2.0, 0.05)
		if player != null and is_instance_valid(player):
			_place_spawn_rune(player.global_position, beam_col)
			player.visible = true
			player.modulate = Color(2.2, 2.2, 2.4, 1.0)
			var tw := create_tween()
			tw.tween_property(player, "modulate", Color.WHITE, 0.35)
			Fx.shockwave(fx_layer, player.global_position, 56.0, beam_col, 0.38)
			Fx.sparkle(fx_layer, player.global_position, 1.4)
	)
	beam.finished.connect(func() -> void:
		spawn_cinematic_active = false
		if player != null and is_instance_valid(player) and not game_over and not won:
			player.visible = true
			player.set_physics_process(true)
	)


func _place_spawn_rune(pos: Vector2, col: Color) -> void:
	if _spawn_rune != null and is_instance_valid(_spawn_rune):
		_spawn_rune.queue_free()
	var rune := SpawnBeamScript.BurnedGroundRune.new()
	world.add_child(rune)
	rune.setup(pos, col)
	_spawn_rune = rune


## Upward light-orb ascension after defeating a Gauntlet map's 3rd boss:
## player condenses into a glowing orb in place (camera stays completely still!)
## which rockets upward before switching to the next map and dropping in.
func _ascend_to_next_gauntlet_map() -> void:
	if _transitioning_stage or not G.has_next_gauntlet_map():
		return
	var next_id := str(G.gauntlet_sequence[G.gauntlet_stage + 1])
	_begin_map_teleport(next_id, true)


## Dev Cheat Menu hook: triggers the full upward light-lance -> map switch ->
## downward spawn-lance + burned rune animation to any map (or next Gauntlet map).
func dev_teleport_to_map(target_map_id := "") -> void:
	if _transitioning_stage:
		return
	if target_map_id.is_empty():
		if G.has_next_gauntlet_map():
			_ascend_to_next_gauntlet_map()
			return
		var cur_i := DB.MAP_ORDER.find(G.current_map_id())
		target_map_id = DB.MAP_ORDER[wrapi(cur_i + 1, 0, DB.MAP_ORDER.size())]
	if not DB.MAPS.has(target_map_id):
		return
	_begin_map_teleport(target_map_id, false)


func _begin_map_teleport(target_map_id: String, is_gauntlet_advance: bool) -> void:
	if _is_headless_fast():
		if is_gauntlet_advance:
			advance_gauntlet_stage()
		else:
			_transitioning_stage = true
			_clear_arena_for_transition()
			_apply_teleport_map_state(target_map_id, false)
			ground.setup(G.current_map_id(), player, true)
			spawner.reset_for_map(G.current_map_id())
			Sfx.music_for_map(G.current_map_id())
			_post_teleport_setup()
			_transitioning_stage = false
			_play_spawn_beam()
		return
	_transitioning_stage = true
	spawn_cinematic_active = true
	# Prewarm the target biome's textures, tilesets & enemy frames incrementally
	# across the ~0.62s ascend animation so Web exports never stall on map switch.
	_start_map_prewarm(target_map_id)
	if player != null and is_instance_valid(player):
		player.set_physics_process(false)
		player.invuln = maxf(player.invuln, 3.5)
	var beam_col := DB.monolith_color(G.current_map_id()).lerp(Color(1.0, 0.96, 0.85), 0.50)
	var beam: Node2D = SpawnBeamScript.new()
	fx_layer.add_child(beam)
	beam.setup(player.global_position if player != null else Vector2.ZERO, "ascend", beam_col)
	Sfx.play("levelup", -2.0)
	# Fade player into pure light IN PLACE without moving player.global_position,
	# so PlayerCamera stays completely stationary while the light orb rockets up!
	if player != null and is_instance_valid(player):
		var tw := create_tween()
		tw.tween_property(player, "modulate", Color(2.4, 2.4, 2.6, 0.0), 0.12)
	beam.finished.connect(func() -> void:
		_finish_map_teleport(target_map_id, is_gauntlet_advance)
	)


func _apply_teleport_map_state(target_map_id: String, is_gauntlet_advance: bool) -> void:
	if is_gauntlet_advance:
		G.advance_gauntlet_map()
	else:
		G.select_map(target_map_id)
		if G.is_gauntlet():
			var seq_i := G.gauntlet_sequence.find(target_map_id)
			if seq_i >= 0:
				G.gauntlet_stage = seq_i
			G.gauntlet_monoliths_cleared = 0
	if player != null and is_instance_valid(player):
		player.modulate = Color.WHITE
		player.visible = false
		player.global_position = Vector2.ZERO
		player.heal(player.max_hp * 0.40)
		player.invuln = maxf(player.invuln, 2.5)
	if camera != null and is_instance_valid(camera):
		camera.global_position = Vector2.ZERO
		camera.reset_smoothing()


func _post_teleport_setup() -> void:
	if G.is_gauntlet():
		_start_gauntlet_stage(false)
	elif hud != null:
		hud.banner(str(DB.MAPS.get(G.current_map_id(), {}).get("name", G.current_map_id())).to_upper(), UiText.COL_GOLD)


## Spreads arena cleanup, ground setup, and music switch across separate veiled
## frames so Web (HTML5 / WebGL) never suffers a single-frame stall on teleport.
func _finish_map_teleport(target_map_id: String, is_gauntlet_advance: bool) -> void:
	var veil := _ensure_transition_veil()
	veil.visible = true
	veil.color.a = 0.0
	var fade_in := create_tween()
	fade_in.tween_property(veil, "color:a", 0.92, 0.08)
	await fade_in.finished
	if not is_inside_tree():
		return

	# Frame 1 (veiled): clear old arena & relocate player/camera.
	_clear_arena_for_transition()
	_apply_teleport_map_state(target_map_id, is_gauntlet_advance)
	await get_tree().process_frame
	if not is_inside_tree():
		return

	# Frame 2 (veiled): swap cached biome tileset + fill 4 visible chunks.
	ground.setup(G.current_map_id(), player)
	await get_tree().process_frame
	if not is_inside_tree():
		return

	# Frame 3 (veiled): load/switch OGG music on its own isolated frame + stage setup.
	Sfx.music_for_map(G.current_map_id())
	spawner.reset_for_map(G.current_map_id())
	_post_teleport_setup()
	await get_tree().process_frame
	if not is_inside_tree():
		return

	_transitioning_stage = false
	_play_spawn_beam()
	var fade_out := create_tween()
	fade_out.tween_property(veil, "color:a", 0.0, 0.16)
	fade_out.finished.connect(func() -> void:
		if is_instance_valid(veil):
			veil.visible = false
	)


func spawn_gauntlet_portal(pos: Vector2) -> void:
	if active_portal != null and is_instance_valid(active_portal):
		active_portal.queue_free()
	var portal: Node2D = MonolithScript.new()
	portal.name = "RiftPortal"
	world.add_child(portal)
	portal.setup(self, "portal", pos)
	active_portal = portal
	var next_id := G.gauntlet_sequence[G.gauntlet_stage + 1] if G.has_next_gauntlet_map() else ""
	var next_name := str(DB.MAPS.get(next_id, {}).get("name", next_id)).to_upper()
	if hud != null:
		hud.update_gauntlet_status()
		hud.banner(L.f("banner.portal_open_fmt", [next_name]), Color(0.35, 0.92, 1.0))
	Sfx.play("levelup", -2.0)


func on_portal_entered(p: Node2D) -> void:
	if p == active_portal:
		active_portal = null
	advance_gauntlet_stage()


func advance_gauntlet_stage() -> void:
	if _transitioning_stage or not G.has_next_gauntlet_map():
		return
	_transitioning_stage = true
	_clear_arena_for_transition()
	G.advance_gauntlet_map()
	if player != null and is_instance_valid(player):
		player.global_position = Vector2.ZERO
		player.heal(player.max_hp * 0.40)
		player.invuln = maxf(player.invuln, 2.5)
	if camera != null and is_instance_valid(camera):
		camera.global_position = Vector2.ZERO
		camera.reset_smoothing()
	ground.setup(G.current_map_id(), player)
	spawner.reset_for_map(G.current_map_id())
	Sfx.music_for_map(G.current_map_id())
	_start_gauntlet_stage(false)
	_transitioning_stage = false


func _clear_arena_for_transition() -> void:
	while not enemies.is_empty():
		release_enemy(enemies[enemies.size() - 1])
	if active_boss != null and is_instance_valid(active_boss):
		active_boss.queue_free()
		active_boss = null
		if hud != null:
			hud.hide_boss()
	if active_shrine != null and is_instance_valid(active_shrine):
		active_shrine.queue_free()
		active_shrine = null
	for m in active_monoliths:
		if is_instance_valid(m):
			m.queue_free()
	active_monoliths.clear()
	if _awakened_monolith != null and is_instance_valid(_awakened_monolith):
		_awakened_monolith.queue_free()
		_awakened_monolith = null
	if _spawn_rune != null and is_instance_valid(_spawn_rune):
		_spawn_rune.queue_free()
		_spawn_rune = null
	if active_portal != null and is_instance_valid(active_portal):
		active_portal.queue_free()
		active_portal = null
	for c in projectiles.get_children().duplicate():
		if c is Projectile:
			release_proj(c)
		elif is_instance_valid(c):
			c.queue_free()
	for c in world.get_children().duplicate():
		if c is PickupEnt:
			if not c._pooled:
				release_pickup(c)
		elif c is BossHazard or c is GroundPool:
			c.queue_free()
	_greed_packs.clear()
	grid.clear()
	frozen_until = 0.0
	blood_moon_until = 0.0


func spawn_shrine_pressure_wave(center: Vector2, count: int, fast_swarm := false) -> void:
	var section: Dictionary = DB.section_for_minute(G.run_time / 60.0, G.current_map_id())
	var pool: Array = DB.section_pool(section, 60.0)
	if pool.is_empty():
		pool = ["Slime"]
	var scale: Dictionary = DB.section_scale(section).duplicate()
	if fast_swarm:
		scale["spd"] = float(scale.get("spd", 1.0)) * 1.35
		scale["hp"] = float(scale.get("hp", 1.0)) * 0.75
	var room := DB.MAX_ENEMIES - enemies.size()
	var n := mini(count, maxi(0, room))
	for i in n:
		var ang := TAU * float(i) / float(maxi(1, n)) + randf_range(-0.15, 0.15)
		var pos := center + Vector2.from_angle(ang) * randf_range(140.0, 185.0)
		var eid := str(pool[randi() % pool.size()])
		spawn_enemy(eid, pos, false, 0.25, scale)


func spawn_greed_elite_pack(center: Vector2, count := 3, gold_mult := 3) -> Array:
	var section: Dictionary = DB.section_for_minute(G.run_time / 60.0, G.current_map_id())
	var dedicated: Array = section.get("dedicated_elites", [])
	var roster: Array = DB.section_roster(section)
	var scale: Dictionary = DB.section_scale(section)
	var elite_scale: Dictionary = DB.section_elite_scale(section)
	_greed_pack_seq += 1
	var pid := _greed_pack_seq
	var spawned: Array = []
	for i in count:
		var eid := ""
		if not dedicated.is_empty() and (roster.is_empty() or randf() < 0.6):
			eid = str(dedicated[randi() % dedicated.size()])
		elif not roster.is_empty():
			eid = str(roster[randi() % roster.size()])
		else:
			eid = "Skeleton"
		var ang := TAU * float(i) / float(maxi(1, count))
		var pos := center + Vector2.from_angle(ang) * 115.0
		var e := spawn_enemy(eid, pos, true, 0.35, scale, elite_scale)
		if e != null:
			e.greed_pack_id = pid
			e.gold_drop_mult = gold_mult
			if e.sprite != null:
				e.sprite.modulate = Color(1.18, 0.96, 0.45)
			spawned.append(e)
	if not spawned.is_empty():
		_greed_packs[pid] = spawned.size()
	return spawned


func open_forge_menu() -> void:
	if forge_menu == null or game_over or won:
		return
	get_tree().paused = true
	forge_menu.open()


func _on_forge_closed(picked_elem_id := "") -> void:
	if forge_menu != null:
		forge_menu.close()
	if not levelup_menu.visible and not pause_menu.visible and (shrine_menu == null or not shrine_menu.visible) and (cheat_menu == null or not cheat_menu.visible):
		get_tree().paused = false
		_shrine_release_knockback()
		if not picked_elem_id.is_empty() and player != null and is_instance_valid(player):
			Fx.shrine_forge_burst(fx_layer, player.global_position, UiText.COL_GOLD)


func open_shrine_menu(mode: String) -> void:
	if shrine_menu == null or game_over or won:
		return
	get_tree().paused = true
	shrine_menu.open(mode)


func _on_shrine_menu_closed(picked_mode := "") -> void:
	if shrine_menu != null:
		shrine_menu.close()
	if not levelup_menu.visible and not pause_menu.visible and (forge_menu == null or not forge_menu.visible) and (cheat_menu == null or not cheat_menu.visible):
		get_tree().paused = false
		_shrine_release_knockback()
		if player != null and is_instance_valid(player):
			if picked_mode == "blood_altar":
				Fx.shrine_blood_burst(fx_layer, player.global_position)
			elif picked_mode == "greed_obelisk":
				Fx.shrine_greed_burst(fx_layer, player.global_position)


func _shrine_release_knockback() -> void:
	if player == null or not is_instance_valid(player) or not player.alive:
		return
	const WAVE_RADIUS := 100.0
	const WAVE_KB := 320.0
	_grid_buf.clear()
	grid.query_circle(player.global_position, WAVE_RADIUS, _grid_buf)
	for e in _grid_buf:
		if e != null and is_instance_valid(e) and e.alive and e.has_method("apply_knockback"):
			e.apply_knockback(player.global_position, WAVE_KB)


func remove_weapon(wid: String) -> void:
	G.weapons.erase(wid)
	G.evolved.erase(wid)
	if weapon_nodes.has(wid):
		var wn: Node = weapon_nodes[wid]
		weapon_nodes.erase(wid)
		if is_instance_valid(wn):
			wn.queue_free()


func _refresh_persistent_weapons() -> void:
	for wid in weapon_nodes:
		var wn = weapon_nodes[wid]
		if wn != null and is_instance_valid(wn):
			var beh := str(DB.WEAPONS.get(wid, {}).get("behavior", ""))
			if beh in ["orbit", "aura", "javelin"]:
				wn.refresh()


func _grant_shrine_reward(kind: String, rid: String, amt: int) -> void:
	match kind:
		"gold":
			G.add_gold(amt)
		"weapon":
			if DB.WEAPONS.has(rid):
				var cur := int(G.weapons.get(rid, 0))
				G.weapons[rid] = mini(DB.WEAPON_MAX, cur + amt)
				if not G.weapon_start_time.has(rid):
					G.weapon_start_time[rid] = G.run_time
					G.weapon_damage[rid] = 0.0
				if not weapon_nodes.has(rid):
					_add_weapon_node(rid)
				else:
					weapon_nodes[rid].lvl = int(G.weapons[rid])
					weapon_nodes[rid].refresh()
		"passive":
			if DB.PASSIVES.has(rid):
				var cur_p := int(G.passives.get(rid, 0))
				G.passives[rid] = mini(DB.PASSIVE_MAX, cur_p + amt)
				G.recalc_stats()
				if rid == "area":
					_refresh_persistent_weapons()
		"might":
			G.shrine_might_bonus += float(amt) / 100.0
			G.recalc_stats()
		"might_crit":
			G.shrine_might_bonus += float(amt) / 100.0
			G.blood_crit_bonus += 0.12
			G.recalc_stats()


func apply_shrine_card(c: Dictionary) -> void:
	var mode := str(c.get("mode", ""))
	if mode == "blood":
		var ckind := str(c.get("cost_kind", "hp"))
		var cid := str(c.get("cost_id", ""))
		match ckind:
			"weapon":
				if not cid.is_empty() and G.weapons.has(cid):
					remove_weapon(cid)
			"passive":
				if not cid.is_empty() and G.passives.has(cid):
					G.passives.erase(cid)
					G.recalc_stats()
					if cid == "area":
						_refresh_persistent_weapons()
			"hp":
				if player != null and is_instance_valid(player):
					var ratio := float(c.get("cost_ratio", 0.45))
					player.sacrifice_hp(ratio)
			"scar_max_hp":
				var val := float(c.get("cost_val", 0.18))
				G.blood_max_hp_mult = maxf(0.40, G.blood_max_hp_mult * (1.0 - val))
				G.recalc_stats()
				if player != null and is_instance_valid(player):
					player.queue_redraw()
			"scar_speed":
				var val := float(c.get("cost_val", 0.08))
				G.blood_speed_mult = maxf(0.85, G.blood_speed_mult - val)
				G.recalc_stats()
			"scar_magnet":
				var val := float(c.get("cost_val", 0.20))
				G.blood_magnet_mult = maxf(0.50, G.blood_magnet_mult * (1.0 - val))
				G.recalc_stats()
			"scar_dmg_taken":
				var val := float(c.get("cost_val", 0.15))
				G.blood_dmg_taken_mult = minf(1.60, G.blood_dmg_taken_mult + val)
			"scar_enemy_spd":
				var val := float(c.get("cost_val", 0.12))
				G.blood_enemy_spd_mult = minf(1.36, G.blood_enemy_spd_mult + val)
		_grant_shrine_reward(str(c.get("reward_kind", "")), str(c.get("reward_id", "")), int(c.get("amount", 1)))
		if hud != null:
			hud.refresh_loadout()
			hud.toast("BLOOD PACT: %s!" % str(c.get("title", "Power")))
	elif mode == "greed":
		_grant_shrine_reward(str(c.get("reward_kind", "")), str(c.get("reward_id", "")), int(c.get("amount", 1)))
		if hud != null:
			hud.refresh_loadout()
		var curse: Dictionary = c.get("curse", {})
		_trigger_greed_curse(str(curse.get("id", "elite_pack")))


func _trigger_greed_curse(curse_id: String) -> void:
	var center := player.global_position if player != null else Vector2.ZERO
	match curse_id:
		"slow_curse":
			if player != null and is_instance_valid(player):
				player.apply_slow(0.75, 20.0)
			if hud != null:
				hud.toast("GREED CURSE: -25% Move Speed for 20s!")
		"weak_curse":
			G.curse_might_mult = 0.65
			G.curse_might_until = G.run_time + 20.0
			G.recalc_stats()
			if hud != null:
				hud.toast("GREED CURSE: -35% Might for 20s!")
		"frenzy_curse":
			G.curse_enemy_spd_mult = 1.30
			G.curse_enemy_spd_until = G.run_time + 20.0
			if hud != null:
				hud.toast("GREED CURSE: Foes frenzied (+30% speed) for 20s!")
		"horde":
			spawn_shrine_pressure_wave(center, 18, true)
			if hud != null:
				hud.banner("GREED CURSE: A HORDE SURGES IN!", UiText.COL_RED)
		"boss":
			if active_boss == null:
				var pool: Array = []
				for bid in DB.BOSSES:
					if not bool(DB.BOSSES[bid].get("final", false)):
						pool.append(bid)
				var pick_id := str(pool[randi() % pool.size()]) if not pool.is_empty() else "Slime_King"
				spawn_boss(pick_id)
				if hud != null:
					hud.banner("GREED CURSE: A BOSS AWAKENS!", UiText.COL_RED)
			else:
				spawn_greed_elite_pack(center, 3, 3)
				if hud != null:
					hud.banner("GREED CURSE: 3 ELITES HUNT YOU!", UiText.COL_GOLD)
		_:
			spawn_greed_elite_pack(center, 3, 3)
			if hud != null:
				hud.banner("GREED CURSE: 3 ELITES HUNT YOU!", UiText.COL_GOLD)


## Visible shockwave on level-up that pushes nearby enemies back for breathing room.
func _levelup_shockwave() -> void:
	if player == null or not is_instance_valid(player) or not player.alive:
		return
	const WAVE_RADIUS := 100.0
	const WAVE_KB := 320.0
	Fx.shockwave(fx_layer, player.global_position, WAVE_RADIUS, Color(1.0, 1.0, 1.0), 0.36)
	_grid_buf.clear()
	grid.query_circle(player.global_position, WAVE_RADIUS, _grid_buf)
	for e in _grid_buf:
		if e != null and is_instance_valid(e) and e.alive and e.has_method("apply_knockback"):
			e.apply_knockback(player.global_position, WAVE_KB)


func reroll_choices() -> void:
	if G.rerolls > 0:
		G.rerolls -= 1
		levelup_menu.open(G.build_choices())


# ---------------------------------------------------------------------------
# End of run
# ---------------------------------------------------------------------------
func _on_player_died() -> void:
	if game_over or won:
		return
	game_over = true
	grid.clear()
	Sfx.stop_music()
	Sfx.play("lose", -2.0)
	await get_tree().create_timer(1.2).timeout
	G.end_run(false)
	get_tree().paused = true
	end_screen.open(false)


func win_run(boss_title := "") -> void:
	if won or game_over:
		return
	won = true
	grid.clear()
	var title := boss_title
	if title.is_empty():
		var sched := DB.boss_schedule_for_map(G.current_map_id())
		if not sched.is_empty():
			var last_id := str(sched[sched.size() - 1]["id"])
			title = str(DB.BOSSES.get(last_id, {}).get("title", last_id))
		else:
			title = "FINAL BOSS"
	Sfx.stop_music()
	Sfx.play("win", -2.0)
	hud.banner(L.f("banner.win_fmt", [title]), UiText.COL_GOLD)
	await get_tree().create_timer(1.6).timeout
	G.end_run(true)
	get_tree().paused = true
	end_screen.open(true, title)


func continue_endless() -> void:
	won = false
	game_over = false
	G.enter_endless()
	end_screen.visible = false
	get_tree().paused = false
	if player != null and is_instance_valid(player):
		player.heal(player.max_hp * 0.5)
		player.invuln = maxf(player.invuln, 2.0)
	spawner.start_endless()
	hud.set_endless_loop(G.endless_loop)
	hud.banner(L.t("banner.endless_start"), UiText.COL_GOLD)
	Sfx.music_for_map(G.current_map_id())


func restart_run() -> void:
	get_tree().paused = false
	G.player = null
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func quit_to_title() -> void:
	get_tree().paused = false
	G.player = null
	get_tree().change_scene_to_file("res://scenes/title.tscn")


# ---------------------------------------------------------------------------
# Dev hotkeys (also used by the headless smoke test)
# ---------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if (G.allow_cheats or G.smoketest) and event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).physical_keycode:
			KEY_F1:
				debug_grant_all()
			KEY_F2:
				G.add_xp(DB.xp_for_level(G.level) * 3)
			KEY_F3:
				debug_spawn_next_map_boss()
			KEY_F4:
				if not game_over and not won and not levelup_menu.visible and (forge_menu == null or not forge_menu.visible) and (shrine_menu == null or not shrine_menu.visible) and cheat_menu != null:
					if cheat_menu.visible:
						cheat_menu.close_menu()
					else:
						if pause_menu != null and pause_menu.visible:
							pause_menu.close_menu()
						cheat_menu.open_menu()
					get_viewport().set_input_as_handled()
			KEY_F5:
				bomb()
			KEY_F6:
				debug_advance_time(60.0)
			KEY_F7:
				debug_toggle_god_mode()
			KEY_F8:
				G.add_gold(100)
			_:
				pass
	if event.is_action_pressed("pause") and not game_over and not won:
		if cheat_menu != null and cheat_menu.visible:
			cheat_menu.close_menu()
			get_viewport().set_input_as_handled()
			return
		if levelup_menu.visible or (forge_menu != null and forge_menu.visible) or (shrine_menu != null and shrine_menu.visible):
			return
		if pause_menu.visible:
			pause_menu.close_menu()
		else:
			pause_menu.open_menu()
		get_viewport().set_input_as_handled()


func debug_grant_all() -> void:
	for id in DB.WEAPONS:
		if not G.weapons.has(id):
			G.weapons[id] = 2
			_add_weapon_node(id)
		else:
			G.weapons[id] = 2
			weapon_nodes[id].refresh()
	for id in DB.PASSIVES:
		G.passives[id] = 2
	G.recalc_stats()
	hud.refresh_loadout()


func debug_spawn_all_enemies() -> void:
	var all_ids: Array = DB.ENEMIES.keys() + DB.ELITES.keys()
	var i := 0
	for id in all_ids:
		var a := TAU * float(i) / float(all_ids.size())
		spawn_enemy(str(id), player.global_position + Vector2.from_angle(a) * 260.0, false, 0.4)
		i += 1


func debug_spawn_pickups() -> void:
	var types := ["heart", "meat", "magnet", "bomb", "clock", "coin_bag"]
	for i in types.size():
		spawn_pickup(types[i], 0, player.global_position + Vector2(-120.0 + i * 40.0, 60.0))
	for i in 12:
		spawn_pickup(["gem_blue", "gem_green", "gem_red"][i % 3], DB.gem_value_of(["gem_blue", "gem_green", "gem_red"][i % 3]), player.global_position + Vector2(randf_range(-100, 100), randf_range(-100, 100)))


## Debug helper (smoke test): treasure goblin near the player.
func debug_spawn_goblin() -> void:
	spawn_event_goblin()


## Debug helper (smoke test): secret pickups dropped right on the player so
## every collection path runs (fountain heal, idol gold, skull gamble).
func debug_spawn_secret_pickups() -> void:
	for type in ["idol", "skull", "fountain"]:
		spawn_pickup(type, 0, player.global_position)


## Debug helper (smoke test / F3): the boss appears close enough for the
## player to engage it immediately instead of walking in from off-screen.
func debug_spawn_boss(id: String) -> void:
	spawn_boss(id, 220.0)


## Debug helper (F6): advance the run clock by `seconds` and sync the spawner
## so spawn rate, era roster, difficulty scaling, events and boss schedule
## behave just like reaching that timestamp naturally.
func debug_advance_time(seconds := 60.0) -> void:
	G.run_time += seconds
	if spawner != null:
		spawner.sync_to_time(G.run_time)
	if hud != null:
		hud.toast(L.f("toast.time_skip_fmt", [DB.format_time(G.run_time)]))


## Debug helper (F3 / Cheat Menu): summon the next scheduled boss for the current map.
func debug_spawn_next_map_boss() -> void:
	var sched := DB.boss_schedule_for_map(G.current_map_id())
	if not sched.is_empty() and (active_boss == null or not is_instance_valid(active_boss)):
		var entry: Dictionary = sched[_dev_boss_i % sched.size()]
		debug_spawn_boss(str(entry["id"]))
		_dev_boss_i += 1


## Debug helper (F4 / Cheat Menu): kill all living non-boss enemies.
func debug_kill_all_enemies() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.alive:
			e.take_damage(99999.0, false, player.global_position, 0.0)


## Debug helper (F7 / Cheat Menu): toggle player god mode / invulnerability.
func debug_toggle_god_mode() -> void:
	player.invulnerable_god = not player.invulnerable_god
	if hud != null:
		hud.toast(L.t("toast.god_on") if player.invulnerable_god else L.t("toast.god_off"))


## Debug helper (Cheat Menu): grant exactly 1 level-up and trigger the level-up flow.
func debug_level_up() -> void:
	if not G.run_active or game_over or won:
		return
	G.level += 1
	G.xp_needed = DB.xp_for_level(G.level)
	G.pending_levels += 1
	G.leveled_up.emit(G.level)
	G.xp_changed.emit(G.xp, G.xp_needed)


## Debug helper (Cheat Menu): restore player to full HP.
func debug_heal_full() -> void:
	if player == null or not is_instance_valid(player) or not player.alive:
		return
	player.heal(player.max_hp)
	if hud != null:
		hud.toast("HP RESTORED")


## Debug helper (Cheat Menu): add an unowned weapon at Lv 1, or increment its level up to 8.
func debug_add_or_level_weapon(id: String) -> void:
	if not DB.WEAPONS.has(id):
		return
	if not G.weapons.has(id):
		G.weapons[id] = 1
		_add_weapon_node(id)
		if hud != null:
			hud.toast(L.f("toast.learned_fmt", [DB.WEAPONS[id]["name"]]))
	else:
		var cur := int(G.weapons[id])
		if cur >= DB.WEAPON_MAX:
			return
		G.weapons[id] = cur + 1
		if weapon_nodes.has(id):
			weapon_nodes[id].lvl = int(G.weapons[id])
			weapon_nodes[id].refresh()
		if hud != null:
			hud.toast(L.f("toast.weapon_lv_fmt", [DB.WEAPONS[id]["name"], G.weapons[id]]))
	Sfx.play("levelup", -4.0)
	if hud != null:
		hud.refresh_loadout()


## Debug helper (Cheat Menu): give & evolve a weapon immediately (adding it if
## unowned, bumping to at least Lv 8, and granting its linked passive if needed).
func debug_evolve_weapon(id: String) -> void:
	if not DB.WEAPONS.has(id):
		return
	var wdata: Dictionary = DB.WEAPONS[id]
	if not wdata.has("evo") or G.evolved.has(id):
		return
	if not G.weapons.has(id):
		G.weapons[id] = 8
		_add_weapon_node(id)
	var linked_passive := str(wdata["evo"].get("passive", ""))
	if not linked_passive.is_empty() and DB.PASSIVES.has(linked_passive) and not G.passives.has(linked_passive):
		G.passives[linked_passive] = 1
		G.recalc_stats()
	G.weapons[id] = maxi(int(G.weapons[id]), 8)
	G.evolved[id] = true
	if weapon_nodes.has(id):
		weapon_nodes[id].lvl = int(G.weapons[id])
		weapon_nodes[id].is_evolved = true
		weapon_nodes[id].refresh()
	Sfx.play("levelup", -4.0)
	if hud != null:
		hud.refresh_loadout()
		hud.toast(L.f("toast.evolved_fmt", [wdata["evo"]["name"]]))


## Debug helper (Cheat Menu): add an unowned passive at rank 1, or increment up to PASSIVE_MAX.
func debug_add_or_rank_passive(id: String) -> void:
	if not DB.PASSIVES.has(id):
		return
	var cur := int(G.passives.get(id, 0))
	if cur >= DB.PASSIVE_MAX:
		return
	G.passives[id] = cur + 1
	G.recalc_stats()
	Sfx.play("levelup", -4.0)
	if hud != null:
		hud.refresh_loadout()
		hud.toast(L.f("toast.passive_rank_fmt", [DB.PASSIVES[id]["name"], G.passives[id]]))


## Debug helper (Cheat Menu): spawn any boss from DB.BOSSES on demand (replacing
## any currently active boss cleanly so the button always works).
func debug_spawn_boss_any(id: String) -> void:
	if not DB.BOSSES.has(id):
		return
	if active_boss != null and is_instance_valid(active_boss):
		active_boss.queue_free()
		active_boss = null
		if hud != null:
			hud.hide_boss()
	spawn_boss(id, 220.0)


## Debug helper (Cheat Menu): spawn `count` enemies (or elites) of type `id` near the player.
func debug_spawn_enemy_pack(id: String, count := 1, is_elite := false) -> void:
	if (not DB.ENEMIES.has(id) and not DB.ELITES.has(id)) or player == null:
		return
	var spawn_as_elite := is_elite or DB.ELITES.has(id)
	var section := DB.section_for_minute(G.effective_run_minute(), G.current_map_id())
	var scale := DB.section_scale(section)
	var elite_scale := DB.section_elite_scale(section) if spawn_as_elite else {}
	var n := maxi(1, count)
	for i in n:
		var a := randf() * TAU if n == 1 else (TAU * float(i) / float(n) + randf_range(-0.12, 0.12))
		var dist := randf_range(210.0, 270.0)
		spawn_enemy(id, player.global_position + Vector2.from_angle(a) * dist, spawn_as_elite, 0.4, scale, elite_scale)


## Debug helper (Cheat Menu): trigger any timed or random map event on demand.
func debug_trigger_event(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"ring":
			spawn_event_ring(str(ev["id"]), int(ev.get("count", 16)))
		"rush":
			spawn_event_rush(str(ev["id"]), int(ev.get("count", 20)))
		"swarm":
			spawn_event_swarm(str(ev["id"]), int(ev.get("count", 14)))
		"flyby":
			spawn_event_flyby(str(ev["id"]), int(ev.get("count", 36)), str(ev.get("banner", "")))
		"pincer":
			var eid := str(ev.get("id", ""))
			if eid.is_empty():
				var sec := DB.section_for_minute(G.run_time / 60.0, G.current_map_id())
				var pool: Array = sec.get("pool", [])
				eid = str(pool[randi() % pool.size()]) if not pool.is_empty() else "Zombie"
			spawn_event_pincer(eid, int(ev.get("count", 18)))
		"blood_moon":
			start_blood_moon(float(ev.get("dur", 18.0)))
		"goblin":
			spawn_event_goblin()
		"fountain":
			spawn_event_fountain()
		"elite_wave":
			spawn_event_elite_wave(int(ev.get("count", 4)))
		"boss":
			debug_spawn_boss_any(str(ev["id"]))
