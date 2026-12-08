class_name EndScreen
extends Control
## Game over / victory screen with run stats and best-time tracking.
## Victory is a parchment scroll with ink text; defeat a dark frame panel.

var main: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func open(win: bool, boss_title := "") -> void:
	for c in get_children():
		c.queue_free()
	add_child(UiText.dim_overlay(0.75 if win else 0.7))
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	# Parchment for the victory scroll, dark ornate frame for defeat.
	var panel := UiKit.panel("parchment_large" if win else "frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var col_text: Color = UiKit.COL_INK if win else UiText.COL_TEXT
	var col_dim: Color = UiKit.COL_INK_DIM if win else UiText.COL_DIM
	v.add_child(UiKit.flourish("flourish_dark" if win else "flourish_light"))
	if win:
		v.add_child(UiText.label(L.t("end.win_title"), 40, UiKit.COL_INK_GOLD, 0))
		var clean_name := boss_title.strip_edges()
		if clean_name.to_upper().begins_with("THE "):
			clean_name = clean_name.substr(4)
		var display_name := clean_name.capitalize() if not clean_name.is_empty() else "Final Boss"
		v.add_child(UiText.label(L.f("end.win_text_fmt", [display_name]), 17, col_text, 0))
	else:
		v.add_child(UiText.label(L.t("end.lose_title"), 40, UiText.COL_RED, 6))
		v.add_child(UiText.label(L.t("end.lose_text"), 17, col_text, 0))
	v.add_child(UiKit.divider(0.0, "divider_b" if win else "divider_a"))
	var is_new_best: bool = G.run_time >= G.best_time and G.run_time > 0.0
	var lines := [
		L.f("end.time_fmt", [DB.format_time(G.run_time), ("  " + L.t("end.new_best")) if is_new_best else ""]),
		L.f("end.level_fmt", [G.level]),
		L.f("end.kills_fmt", [G.kills]),
		L.f("end.gold_fmt", [G.gold_earned_run]),
		L.f("end.best_fmt", [DB.format_time(G.best_time)]),
		L.f("end.hero_fmt", [G.hero_id]),
	]
	if G.endless and G.endless_loop > 0:
		lines.insert(1, L.f("end.endless_loop_fmt", [G.endless_loop]))
	for line in lines:
		var l := UiText.label(line, 18, col_dim, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	if not G.weapons.is_empty():
		v.add_child(UiKit.divider(0.0, "divider_b" if win else "divider_a"))
		var hdr := UiText.label(L.t("end.dps_header"), 15, UiKit.COL_INK_GOLD if win else UiText.COL_GOLD, 0)
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(hdr)
		var w_ids: Array = G.weapons.keys()
		w_ids.sort_custom(func(a: String, b: String) -> bool:
			return float(G.weapon_damage.get(a, 0.0)) > float(G.weapon_damage.get(b, 0.0))
		)
		for id in w_ids:
			var dmg := float(G.weapon_damage.get(id, 0.0))
			var active_t := maxf(1.0, G.run_time - float(G.weapon_start_time.get(id, 0.0)))
			var dps := dmg / active_t
			var wname: String = str(DB.WEAPONS[id]["evo"]["name"]) + " ★" if G.evolved.has(id) else "%s Lv%d" % [DB.WEAPONS[id]["name"], int(G.weapons[id])]
			var wrow := HBoxContainer.new()
			var left_l := UiText.label(wname, 16, col_text, 0)
			left_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			left_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wrow.add_child(left_l)
			var dmg_str := "%.1fk" % (dmg / 1000.0) if dmg >= 10000.0 else str(int(round(dmg)))
			var right_l := UiText.label("%s  (%.1f/s)" % [dmg_str, dps], 16, col_dim, 0)
			right_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			wrow.add_child(right_l)
			v.add_child(wrow)
	v.add_child(UiKit.divider(0.0, "divider_b" if win else "divider_a"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	if win and not G.endless:
		var cont := UiKit.button(L.t("end.continue_endless"), 18, "blue")
		cont.pressed.connect(func() -> void:
			Sfx.play("click", -6.0)
			main.continue_endless()
		)
		row.add_child(cont)
	var retry := UiKit.button(L.t("end.play_again"), 18, "dark" if (win and not G.endless) else "blue")
	retry.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.restart_run()
	)
	row.add_child(retry)
	var menu := UiKit.button(L.t("end.main_menu"), 18, "dark")
	menu.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		main.quit_to_title()
	)
	row.add_child(menu)
	visible = true
