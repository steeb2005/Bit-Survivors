class_name CheatMenu
extends Control
## In-run debug / cheat menu toggled with F4.
## Scrollable, pause-aware overlay matching the UiKit / UiText fantasy style.

var main: Node = null

var _status_label: Label
var _tab_buttons: Dictionary = {}
var _tab_containers: Dictionary = {}
var _active_tab := "quick"

# Live-refreshed controls
var _god_btn: Button
var _no_pickup_btn: Button
var _weapon_rows: Dictionary = {}   # id -> {status: Label, add_btn: Button, evo_btn: Button}
var _passive_rows: Dictionary = {}  # id -> {status: Label, add_btn: Button}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

	add_child(UiText.dim_overlay(0.65))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(980, 610)
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	panel.add_child(root_v)

	# --- Header ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_v.add_child(header)

	var title := UiText.label("CHEAT MENU (F4)", 28, UiText.COL_GOLD, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := UiKit.button("Close", 16, "blue")
	close_btn.custom_minimum_size = Vector2(116, 42)
	close_btn.tooltip_text = "Close (F4)"
	close_btn.pressed.connect(close_menu)
	header.add_child(close_btn)

	_status_label = UiText.label("", 15, UiText.COL_DIM, 0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	root_v.add_child(_status_label)

	# --- Tab Bar ---
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	root_v.add_child(tab_bar)

	var tabs := [
		{"id": "quick", "label": "Quick Actions"},
		{"id": "items", "label": "Weapons & Passives"},
		{"id": "bosses", "label": "Bosses"},
		{"id": "enemies", "label": "Enemies"},
		{"id": "events", "label": "Events"},
		{"id": "dev_debug", "label": "[DEV] Debug"},
	]
	for t in tabs:
		var tid: String = t["id"]
		var btn := UiKit.button(str(t["label"]), 16, "dark")
		btn.custom_minimum_size = Vector2(0, 42)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: _select_tab(tid))
		tab_bar.add_child(btn)
		_tab_buttons[tid] = btn

	root_v.add_child(UiKit.divider())

	# --- Tab Content Area (each tab has its own ScrollContainer) ---
	var body_stack := Control.new()
	body_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(body_stack)

	_tab_containers["quick"] = _build_quick_tab()
	_tab_containers["items"] = _build_items_tab()
	_tab_containers["bosses"] = _build_bosses_tab()
	_tab_containers["enemies"] = _build_enemies_tab()
	_tab_containers["events"] = _build_events_tab()
	_tab_containers["dev_debug"] = _build_dev_debug_tab()

	for tid in _tab_containers:
		var sc: ScrollContainer = _tab_containers[tid]
		sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		body_stack.add_child(sc)

	_select_tab("quick")


func open_menu() -> void:
	visible = true
	get_tree().paused = true
	_refresh_state()
	Sfx.play("click", -6.0)


func close_menu() -> void:
	visible = false
	if main != null and not main.game_over and not main.won:
		if not main.pause_menu.visible and not main.levelup_menu.visible and (main.forge_menu == null or not main.forge_menu.visible) and (main.shrine_menu == null or not main.shrine_menu.visible):
			get_tree().paused = false
	Sfx.play("click", -6.0)


func _select_tab(tab_id: String) -> void:
	_active_tab = tab_id
	for tid in _tab_containers:
		_tab_containers[tid].visible = (tid == tab_id)
	for tid in _tab_buttons:
		var b: UiKit.PatchButton = _tab_buttons[tid]
		b.tex_name = "button_blue" if tid == tab_id else "button_dark"
		b.margins = UiKit.MARGINS.get(b.tex_name, Vector4i(3, 3, 3, 3))
		b.region = UiKit.REGIONS.get(b.tex_name, Rect2())
		b.crest = (tid == tab_id)
		b.crest_stretch = (tid == tab_id)
		b._update_margins()
		b.queue_redraw()
	_refresh_state()


func _make_scroll() -> Array:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 8
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	sc.add_child(vbox)
	return [sc, vbox]


func _section_label(text: String) -> Label:
	var l := UiText.label(text, 18, UiText.COL_GOLD, 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _build_quick_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	v.add_child(_section_label("F1–F8 DEBUG HOTKEYS"))

	var fgrid := GridContainer.new()
	fgrid.columns = 2
	fgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fgrid.add_theme_constant_override("h_separation", 8)
	fgrid.add_theme_constant_override("v_separation", 6)
	v.add_child(fgrid)

	_add_action_btn(fgrid, "[F1] Grant All Weapons & Passives (Lv 2)", func() -> void:
		main.debug_grant_all()
		_refresh_state()
	)
	_add_action_btn(fgrid, "[F2] +3x XP (Multi Level Up)", func() -> void:
		close_menu()
		G.add_xp(DB.xp_for_level(G.level) * 3)
	)
	_add_action_btn(fgrid, "[F3] Spawn Next Map Boss", func() -> void:
		main.debug_spawn_next_map_boss()
		_refresh_state()
	)
	_add_action_btn(fgrid, "Enrage Active Boss", func() -> void:
		if main.active_boss != null and is_instance_valid(main.active_boss):
			main.active_boss.force_enrage()
			close_menu()
		else:
			_refresh_state()
	)
	_add_action_btn(fgrid, "Kill All Enemies", func() -> void:
		main.debug_kill_all_enemies()
		_refresh_state()
	)
	_add_action_btn(fgrid, "[F5] Bomb (AoE Blast)", func() -> void:
		main.bomb()
		_refresh_state()
	)
	_add_action_btn(fgrid, "[F6] Time Skip +1:00", func() -> void:
		main.debug_advance_time(60.0)
		_refresh_state()
	)
	_god_btn = _add_action_btn(fgrid, "[F7] God Mode: OFF", func() -> void:
		main.debug_toggle_god_mode()
		_refresh_state()
	)
	_add_action_btn(fgrid, "[F8] +100 Gold", func() -> void:
		G.add_gold(100)
		_refresh_state()
	)

	v.add_child(UiKit.divider())
	v.add_child(_section_label("ESSENTIAL CHEATS"))

	var egrid := GridContainer.new()
	egrid.columns = 2
	egrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	egrid.add_theme_constant_override("h_separation", 8)
	egrid.add_theme_constant_override("v_separation", 6)
	v.add_child(egrid)

	_add_action_btn(egrid, "Level Up (+1)", func() -> void:
		close_menu()
		main.debug_level_up()
	, "blue")
	_add_action_btn(egrid, "Heal Full HP", func() -> void:
		main.debug_heal_full()
		_refresh_state()
	)
	_add_action_btn(egrid, "+1000 Gold", func() -> void:
		G.add_gold(1000)
		_refresh_state()
	)
	_add_action_btn(egrid, "Magnet All Gems", func() -> void:
		main.pull_all_gems()
		_refresh_state()
	)
	_no_pickup_btn = _add_action_btn(egrid, "No Pickups: OFF", func() -> void:
		if main != null and main.player != null:
			main.player.disable_pickups = not main.player.disable_pickups
			main.hud.toast("No Pickups: " + ("ON" if main.player.disable_pickups else "OFF"))
		_refresh_state()
	)

	return sc


func _add_action_btn(parent: Container, text: String, cb: Callable, kind := "dark") -> Button:
	var b := UiKit.button(text, 16, kind)
	b.custom_minimum_size = Vector2(0, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		if main == null:
			return
		Sfx.play("click", -6.0)
		cb.call()
	)
	parent.add_child(b)
	return b


func _build_items_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	v.add_child(_section_label("WEAPONS"))
	for id in DB.WEAPONS:
		var wid := str(id)
		var wdata: Dictionary = DB.WEAPONS[wid]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)

		var name_lbl := UiText.label(str(wdata.get("name", wid)), 16, UiText.COL_TEXT, 0)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.custom_minimum_size = Vector2(180, 0)
		row.add_child(name_lbl)

		var status_lbl := UiText.label("", 15, UiText.COL_DIM, 0)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(status_lbl)

		var add_btn := UiKit.button("Add", 15, "dark")
		add_btn.custom_minimum_size = Vector2(116, 40)
		add_btn.pressed.connect(func() -> void:
			if main == null:
				return
			main.debug_add_or_level_weapon(wid)
			_refresh_state()
		)
		row.add_child(add_btn)

		var evo_btn := UiKit.button("Evolve", 15, "blue")
		evo_btn.custom_minimum_size = Vector2(116, 40)
		evo_btn.pressed.connect(func() -> void:
			if main == null:
				return
			main.debug_evolve_weapon(wid)
			_refresh_state()
		)
		row.add_child(evo_btn)

		_weapon_rows[wid] = {"status": status_lbl, "add_btn": add_btn, "evo_btn": evo_btn}

	v.add_child(UiKit.divider())
	v.add_child(_section_label("PASSIVES"))
	for id in DB.PASSIVES:
		var pid := str(id)
		var pdata: Dictionary = DB.PASSIVES[pid]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)

		var name_lbl := UiText.label(str(pdata.get("name", pid)), 16, UiText.COL_TEXT, 0)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.custom_minimum_size = Vector2(180, 0)
		row.add_child(name_lbl)

		var status_lbl := UiText.label("", 15, UiText.COL_DIM, 0)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(status_lbl)

		var add_btn := UiKit.button("Add", 15, "dark")
		add_btn.custom_minimum_size = Vector2(130, 40)
		add_btn.pressed.connect(func() -> void:
			if main == null:
				return
			main.debug_add_or_rank_passive(pid)
			_refresh_state()
		)
		row.add_child(add_btn)

		_passive_rows[pid] = {"status": status_lbl, "add_btn": add_btn}

	return sc


func _build_bosses_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	_add_action_btn(v, "Enrage Active Boss (Replay VFX)", func() -> void:
		if main.active_boss != null and is_instance_valid(main.active_boss):
			main.active_boss.force_enrage()
			close_menu()
	)

	var shown := {}
	for map_id in DB.MAP_ORDER:
		var mid := str(map_id)
		var sched: Array = DB.MAP_BOSS_SCHEDULES.get(mid, [])
		if sched.is_empty():
			continue
		var map_name := str(DB.MAPS.get(mid, {}).get("name", mid)).to_upper()
		v.add_child(_section_label(map_name))

		var grid := GridContainer.new()
		grid.columns = 3
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		v.add_child(grid)

		for entry in sched:
			var bid := str(entry.get("id", ""))
			if not DB.BOSSES.has(bid):
				continue
			shown[bid] = true
			var bdata: Dictionary = DB.BOSSES[bid]
			var title := str(bdata.get("title", bid.replace("_", " ")))
			if bdata.get("final", false):
				title += " [FINAL]"
			var btn := UiKit.button(title, 14, "blue" if bdata.get("final", false) else "dark")
			btn.custom_minimum_size = Vector2(0, 42)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.pressed.connect(func() -> void:
				if main == null:
					return
				Sfx.play("click", -6.0)
				main.debug_spawn_boss_any(bid)
				_refresh_state()
			)
			grid.add_child(btn)

	return sc


func _build_enemies_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	for map_id in DB.MAP_ORDER:
		var mid := str(map_id)
		var sections: Array = DB.MAP_SPAWN_SECTIONS.get(mid, [])
		var mobs: Array[String] = []
		var elites: Array[String] = []
		for sec in sections:
			for eid in sec.get("pool", []):
				var s := str(eid)
				if not mobs.has(s) and DB.ENEMIES.has(s):
					mobs.append(s)
			for elid in sec.get("dedicated_elites", []):
				var s := str(elid)
				if not elites.has(s) and DB.ELITES.has(s):
					elites.append(s)
		if mobs.is_empty() and elites.is_empty():
			continue

		var map_name := str(DB.MAPS.get(mid, {}).get("name", mid)).to_upper()
		v.add_child(_section_label(map_name))

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 5)
		v.add_child(grid)

		for eid in mobs:
			_add_enemy_spawn_row(grid, eid, false)
		for elid in elites:
			_add_enemy_spawn_row(grid, elid, true)

	return sc


func _add_enemy_spawn_row(grid: GridContainer, eid: String, is_elite: bool) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	grid.add_child(row)

	var label_txt := eid.replace("_", " ") + (" [ELITE]" if is_elite else "")
	var col := UiText.COL_GOLD if is_elite else UiText.COL_TEXT
	var name_lbl := UiText.label(label_txt, 15, col, 0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)

	var b1 := UiKit.button("+1", 14, "dark")
	b1.custom_minimum_size = Vector2(64, 40)
	b1.pressed.connect(func() -> void:
		if main == null:
			return
		Sfx.play("click", -6.0)
		main.debug_spawn_enemy_pack(eid, 1, is_elite)
		_refresh_state()
	)
	row.add_child(b1)

	var b10 := UiKit.button("+10", 14, "dark")
	b10.custom_minimum_size = Vector2(72, 40)
	b10.pressed.connect(func() -> void:
		if main == null:
			return
		Sfx.play("click", -6.0)
		main.debug_spawn_enemy_pack(eid, 10, is_elite)
		_refresh_state()
	)
	row.add_child(b10)


func _build_events_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	v.add_child(_section_label("UNIVERSAL & RANDOM EVENTS"))
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ugrid.add_theme_constant_override("h_separation", 8)
	ugrid.add_theme_constant_override("v_separation", 6)
	v.add_child(ugrid)

	var universal := [
		{"label": "Blood Moon Frenzy (18s)", "ev": {"type": "blood_moon", "dur": 18.0}},
		{"label": "Pincer Ambush (Current Era)", "ev": {"type": "pincer", "count": 18}},
		{"label": "Treasure Goblin", "ev": {"type": "goblin"}},
		{"label": "Healing Fountain", "ev": {"type": "fountain"}},
		{"label": "Elite Wave (x4)", "ev": {"type": "elite_wave", "count": 4}},
	]
	for item in universal:
		var ev: Dictionary = item["ev"]
		_add_action_btn(ugrid, str(item["label"]), func() -> void:
			main.debug_trigger_event(ev)
			_refresh_state()
		)

	v.add_child(UiKit.divider())
	v.add_child(_section_label("MAP FLYBY FLOCKS (ALL MAPS)"))
	var fbgrid := GridContainer.new()
	fbgrid.columns = 2
	fbgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fbgrid.add_theme_constant_override("h_separation", 8)
	fbgrid.add_theme_constant_override("v_separation", 6)
	v.add_child(fbgrid)

	for mid in DB.MAP_FLYBY_EVENTS:
		var map_id := str(mid)
		var map_name := str(DB.MAPS.get(map_id, {}).get("name", map_id))
		var fb: Dictionary = DB.MAP_FLYBY_EVENTS[map_id]
		var enemy_name := str(fb["id"]).replace("_", " ")
		var ev := {"type": "flyby", "id": str(fb["id"]), "count": int(fb["count"]), "banner": str(fb["banner"])}
		_add_action_btn(fbgrid, "%s: %s Flock (x%d)" % [map_name, enemy_name, int(fb["count"])], func() -> void:
			main.debug_trigger_event(ev)
			_refresh_state()
		)

	for mid in DB.MAPS:
		var map_id := str(mid)
		var map_name := str(DB.MAPS[map_id].get("name", map_id))
		var map_evs: Array = DB.events_for_map(map_id)
		var filtered: Array = []
		var seen: Dictionary = {}
		for ev in map_evs:
			var etype := str(ev["type"])
			if etype != "ring" and etype != "rush" and etype != "swarm" and etype != "boss":
				continue
			var key := "%s:%s:%d" % [etype, str(ev.get("id", "")), int(ev.get("count", 0))]
			if seen.has(key):
				continue
			seen[key] = true
			filtered.append(ev)
		if filtered.is_empty():
			continue
		v.add_child(UiKit.divider())
		v.add_child(_section_label("%s — TIMED EVENTS" % map_name.to_upper()))
		var mgrid := GridContainer.new()
		mgrid.columns = 2
		mgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mgrid.add_theme_constant_override("h_separation", 8)
		mgrid.add_theme_constant_override("v_separation", 6)
		v.add_child(mgrid)
		for ev in filtered:
			var etype := str(ev["type"])
			var eid := str(ev.get("id", "")).replace("_", " ")
			var lbl := ""
			if etype == "boss":
				lbl = "Hunt: %s" % eid
			else:
				lbl = "%s: %s (x%d)" % [etype.capitalize(), eid, int(ev.get("count", 0))]
			var ev_copy: Dictionary = ev.duplicate(true)
			_add_action_btn(mgrid, lbl, func() -> void:
				main.debug_trigger_event(ev_copy)
				_refresh_state()
			)

	return sc


## Temporary developer-only debug tab (separated from player cheats).
func _build_dev_debug_tab() -> ScrollContainer:
	var pair := _make_scroll()
	var sc: ScrollContainer = pair[0]
	var v: VBoxContainer = pair[1]

	var note := UiText.label("TEMPORARY DEV DEBUG MENU — separated from player cheats for testing expansion phases.", 13, UiText.COL_GOLD, 2)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)

	v.add_child(_section_label("Player Status Effects / Debuffs (4 s Preview)"))
	var dgrid := GridContainer.new()
	dgrid.columns = 4
	dgrid.add_theme_constant_override("h_separation", 8)
	dgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(dgrid)
	var debuffs := [
		{"id": "slow", "label": "Slow / Chill"},
		{"id": "invert", "label": "Invert"},
		{"id": "poison", "label": "Poison"},
		{"id": "burn", "label": "Burn"},
		{"id": "bleed", "label": "Bleed"},
		{"id": "fragile", "label": "Fragile"},
		{"id": "root", "label": "Root"},
		{"id": "weak", "label": "Weakened"},
	]
	for db in debuffs:
		var did: String = db["id"]
		var dlbl: String = db["label"]
		_add_action_btn(dgrid, dlbl, func() -> void:
			var pl = main.player if main != null else null
			if pl == null:
				return
			if pl.invulnerable_god:
				main.hud.toast("DEV: Disable God Mode to test debuffs")
				return
			match did:
				"slow": pl.apply_slow(0.70, 4.0)
				"invert": pl.apply_invert(4.0)
				"poison": pl.apply_poison(4.0, 2.5)
				"burn": pl.apply_burn(4.0, 3.5)
				"bleed": pl.apply_bleed(4.0)
				"fragile": pl.apply_fragile(4.0)
				"root": pl.apply_root(4.0)
				"weak": pl.apply_weakened(4.0)
			main.hud.toast("DEV: Applied %s (4 s)" % dlbl)
		)
	_add_action_btn(v, "Clear All Debuffs", func() -> void:
		if main != null and main.player != null and main.player.has_method("clear_statuses"):
			main.player.clear_statuses()
			main.hud.toast("DEV: Cleared all debuffs")
	, "red")

	v.add_child(_section_label("Phase 1 — Global Elemental Cores (Max 2, All Weapons)"))
	var mgrid := GridContainer.new()
	mgrid.columns = 3
	mgrid.add_theme_constant_override("h_separation", 8)
	mgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(mgrid)
	for elem_id in DB.ELEMENT_ORDER:
		var edata: Dictionary = DB.ELEMENTS[elem_id]
		var eid: String = elem_id
		_add_action_btn(mgrid, "+ %s" % str(edata["name"]), func() -> void:
			if G.add_element(eid):
				main.hud.toast("DEV: Equipped %s" % str(edata["name"]))
			else:
				main.hud.toast("DEV: Core slots full (2/2) or already owned")
			_refresh_state()
		)

	v.add_child(_section_label("Phase 1 — Quick Global Synergy Presets"))
	var rgrid := GridContainer.new()
	rgrid.columns = 3
	rgrid.add_theme_constant_override("h_separation", 8)
	rgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(rgrid)
	var presets := [
		{"label": "Shatter (Frost+Ltn)", "a": "frost", "b": "lightning"},
		{"label": "Combust (Fire+Psn)", "a": "fire", "b": "poison"},
		{"label": "Melt (Fire+Frost)", "a": "fire", "b": "frost"},
		{"label": "Singularity (Void+Ltn)", "a": "void", "b": "lightning"},
		{"label": "Blight (Void+Psn)", "a": "void", "b": "poison"},
		{"label": "Overload (Fire+Ltn)", "a": "fire", "b": "lightning"},
	]
	for pr in presets:
		var ma: String = pr["a"]
		var mb: String = pr["b"]
		var plbl: String = pr["label"]
		_add_action_btn(rgrid, plbl, func() -> void:
			G.clear_elements()
			G.add_element(ma)
			G.add_element(mb)
			main.hud.toast("DEV: Synergy -> %s" % plbl)
			_refresh_state()
		)

	var cgrid := GridContainer.new()
	cgrid.columns = 2
	cgrid.add_theme_constant_override("h_separation", 8)
	cgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(cgrid)
	_add_action_btn(cgrid, "Clear Elemental Cores", func() -> void:
		G.clear_elements()
		main.hud.toast("DEV: Cleared Elemental Cores")
		_refresh_state()
	, "red")

	v.add_child(_section_label("Phase 2 — World Shrines (Touch to Activate)"))
	var sgrid := GridContainer.new()
	sgrid.columns = 3
	sgrid.add_theme_constant_override("h_separation", 8)
	sgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(sgrid)
	for shrine_id in DB.SHRINE_ORDER:
		var sdata: Dictionary = DB.SHRINES[shrine_id]
		var sid: String = shrine_id
		var sname: String = str(sdata.get("name", sid))
		_add_action_btn(sgrid, "Spawn %s" % sname, func() -> void:
			var pos: Vector2 = main.player.global_position + Vector2(120.0, 0.0) if main.player != null else Vector2.INF
			main.spawn_shrine(sid, pos, true)
			close_menu()
		)
	var sgrid2 := GridContainer.new()
	sgrid2.columns = 2
	sgrid2.add_theme_constant_override("h_separation", 8)
	sgrid2.add_theme_constant_override("v_separation", 8)
	v.add_child(sgrid2)
	_add_action_btn(sgrid2, "Spawn Random Shrine (Off-Screen)", func() -> void:
		main.spawn_shrine("", Vector2.INF, true)
		close_menu()
	, "blue")
	_add_action_btn(sgrid2, "Clear Active Shrine", func() -> void:
		if main.active_shrine != null and is_instance_valid(main.active_shrine):
			main.active_shrine.queue_free()
			main.active_shrine = null
			main.hud.toast("DEV: Cleared Active Shrine")
		_refresh_state()
	, "red")

	v.add_child(_section_label("Map Teleport (Light-Lance Transition)"))
	var tgrid := GridContainer.new()
	tgrid.columns = 3
	tgrid.add_theme_constant_override("h_separation", 8)
	tgrid.add_theme_constant_override("v_separation", 8)
	v.add_child(tgrid)
	_add_action_btn(tgrid, "Next Map (Ascend)", func() -> void:
		close_menu()
		main.dev_teleport_to_map("")
	, "blue")
	for mid in DB.MAP_ORDER:
		var map_id: String = mid
		var mname: String = str(DB.MAPS[map_id].get("name", map_id))
		_add_action_btn(tgrid, "TP: %s" % mname, func() -> void:
			close_menu()
			main.dev_teleport_to_map(map_id)
		)

	v.add_child(_section_label("Phase 4 — Upcoming Dev Hooks"))
	var soon := UiText.label("Arena Weather (Phase 4) test controls will be added here as Phase 4 lands.", 13, UiText.COL_DIM, 2)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(soon)

	return sc


func _refresh_state() -> void:
	if main == null:
		return
	var hp_cur := int(round(main.player.hp)) if main.player != null else 0
	var hp_max := int(round(main.player.max_hp)) if main.player != null else 0
	var god_on: bool = main.player != null and main.player.invulnerable_god
	var boss_txt := "None"
	if main.active_boss != null and is_instance_valid(main.active_boss):
		boss_txt = str(DB.BOSSES.get(main.active_boss.id, {}).get("title", main.active_boss.id))
	_status_label.text = "Lv %d  ·  Time %s  ·  HP %d/%d  ·  Gold %d  ·  God: %s  ·  Boss: %s" % [
		G.level, DB.format_time(G.run_time), hp_cur, hp_max, G.gold,
		"ON" if god_on else "OFF", boss_txt
	]

	if _god_btn != null:
		_god_btn.text = "[F7] God Mode: ON" if god_on else "[F7] God Mode: OFF"
		_god_btn.queue_redraw()
	if _no_pickup_btn != null:
		var no_pick: bool = main.player != null and main.player.disable_pickups
		_no_pickup_btn.text = "No Pickups: ON" if no_pick else "No Pickups: OFF"
		_no_pickup_btn.queue_redraw()

	for wid in _weapon_rows:
		var r: Dictionary = _weapon_rows[wid]
		var status_lbl: Label = r["status"]
		var add_btn: Button = r["add_btn"]
		var evo_btn: Button = r["evo_btn"]
		var wdata: Dictionary = DB.WEAPONS[wid]
		var has_evo: bool = wdata.has("evo")
		var evo_name := str(wdata["evo"]["name"]) if has_evo else ""
		var passive_id := str(wdata["evo"].get("passive", "")) if has_evo else ""
		var passive_name := str(DB.PASSIVES.get(passive_id, {}).get("name", passive_id)) if not passive_id.is_empty() else ""

		if not G.weapons.has(wid):
			status_lbl.text = "Not owned" + (("  (Evo: %s + %s)" % [evo_name, passive_name]) if has_evo else "")
			add_btn.text = "Add"
			add_btn.disabled = false
			evo_btn.text = "Evolve"
			evo_btn.disabled = not has_evo
		elif G.evolved.has(wid):
			var lv := int(G.weapons[wid])
			status_lbl.text = "★ %s · Lv %d" % [evo_name, lv]
			add_btn.text = "MAX" if lv >= DB.WEAPON_MAX else "+1 Lv"
			add_btn.disabled = (lv >= DB.WEAPON_MAX)
			evo_btn.text = "Evolved"
			evo_btn.disabled = true
		else:
			var lv := int(G.weapons[wid])
			status_lbl.text = "Lv %d" % lv + (("  (Evo: %s)" % evo_name) if has_evo else "")
			add_btn.text = "MAX" if lv >= DB.WEAPON_MAX else "+1 Lv"
			add_btn.disabled = (lv >= DB.WEAPON_MAX)
			evo_btn.text = "Evolve"
			evo_btn.disabled = not has_evo
		add_btn.queue_redraw()
		evo_btn.queue_redraw()

	for pid in _passive_rows:
		var r: Dictionary = _passive_rows[pid]
		var status_lbl: Label = r["status"]
		var add_btn: Button = r["add_btn"]
		var rk := int(G.passives.get(pid, 0))
		if rk <= 0:
			status_lbl.text = "Not owned"
			add_btn.text = "Add"
			add_btn.disabled = false
		elif rk >= DB.PASSIVE_MAX:
			status_lbl.text = "Rank %d (MAX)" % rk
			add_btn.text = "MAX"
			add_btn.disabled = true
		else:
			status_lbl.text = "Rank %d" % rk
			add_btn.text = "+1 Rank"
			add_btn.disabled = false
		add_btn.queue_redraw()
