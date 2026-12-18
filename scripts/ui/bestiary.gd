class_name BestiaryScreen
extends Control
## Codex overlay opened from the Title screen.
## Separated into two top-level sections:
##   - Bestiary: Enemies & Bosses (discovered sprites, kill counts, stats)
##   - Arsenal:  Weapons (with Evolutions), Passive Items, and Global Elemental
##               Cores + 2-Core Synergies.

var _sec_bestiary_btn: Button
var _sec_arsenal_btn: Button
var _bestiary_tabs_row: HBoxContainer
var _arsenal_tabs_row: HBoxContainer

var _tab_enemies_btn: Button
var _tab_bosses_btn: Button
var _tab_weapons_btn: Button
var _tab_items_btn: Button
var _tab_cores_btn: Button

var _list_box: VBoxContainer
var _scroll: ScrollContainer
var _active_section := "bestiary"
var _active_bestiary_tab := "enemies"
var _active_arsenal_tab := "weapons"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.82))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(920, 600)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	v.add_child(UiKit.flourish("flourish_light"))

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	v.add_child(header)

	var left_sp := Control.new()
	left_sp.custom_minimum_size = Vector2(100, 0)
	header.add_child(left_sp)

	var title_lbl := UiText.label(L.t("bestiary.title"), 30, UiText.COL_GOLD, 5)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)

	var close_btn := UiKit.button(L.t("bestiary.close"), 17, "dark")
	close_btn.custom_minimum_size = Vector2(100, 38)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	# --- Primary Section Switcher: Bestiary vs Arsenal ---
	var sec_row := HBoxContainer.new()
	sec_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sec_row.add_theme_constant_override("separation", 14)
	v.add_child(sec_row)

	_sec_bestiary_btn = UiKit.button(L.t("bestiary.sec_bestiary"), 18, "blue")
	_sec_bestiary_btn.custom_minimum_size = Vector2(240, 42)
	_sec_bestiary_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_section("bestiary")
	)
	sec_row.add_child(_sec_bestiary_btn)

	_sec_arsenal_btn = UiKit.button(L.t("bestiary.sec_arsenal"), 18, "dark")
	_sec_arsenal_btn.custom_minimum_size = Vector2(240, 42)
	_sec_arsenal_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_section("arsenal")
	)
	sec_row.add_child(_sec_arsenal_btn)

	# --- Sub-tabs for Bestiary ---
	_bestiary_tabs_row = HBoxContainer.new()
	_bestiary_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bestiary_tabs_row.add_theme_constant_override("separation", 10)
	v.add_child(_bestiary_tabs_row)

	_tab_enemies_btn = UiKit.button("", 15, "dark")
	_tab_enemies_btn.custom_minimum_size = Vector2(200, 34)
	_tab_enemies_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_bestiary_tab("enemies")
	)
	_bestiary_tabs_row.add_child(_tab_enemies_btn)

	_tab_bosses_btn = UiKit.button("", 15, "dark")
	_tab_bosses_btn.custom_minimum_size = Vector2(200, 34)
	_tab_bosses_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_bestiary_tab("bosses")
	)
	_bestiary_tabs_row.add_child(_tab_bosses_btn)

	# --- Sub-tabs for Arsenal ---
	_arsenal_tabs_row = HBoxContainer.new()
	_arsenal_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_arsenal_tabs_row.add_theme_constant_override("separation", 10)
	_arsenal_tabs_row.visible = false
	v.add_child(_arsenal_tabs_row)

	_tab_weapons_btn = UiKit.button("", 15, "dark")
	_tab_weapons_btn.custom_minimum_size = Vector2(180, 34)
	_tab_weapons_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_arsenal_tab("weapons")
	)
	_arsenal_tabs_row.add_child(_tab_weapons_btn)

	_tab_items_btn = UiKit.button("", 15, "dark")
	_tab_items_btn.custom_minimum_size = Vector2(180, 34)
	_tab_items_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_arsenal_tab("items")
	)
	_arsenal_tabs_row.add_child(_tab_items_btn)

	_tab_cores_btn = UiKit.button("", 15, "dark")
	_tab_cores_btn.custom_minimum_size = Vector2(180, 34)
	_tab_cores_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_arsenal_tab("cores")
	)
	_arsenal_tabs_row.add_child(_tab_cores_btn)

	v.add_child(UiKit.divider())

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 8
	v.add_child(_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list_box)


func open() -> void:
	visible = true
	_refresh_tab_labels()
	_set_section(_active_section)
	Sfx.play("click", -6.0)


func close() -> void:
	visible = false
	Sfx.play("click", -6.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func _style_tab_btn(b: Button, active: bool) -> void:
	if b is UiKit.PatchButton:
		var pb: UiKit.PatchButton = b
		pb.tex_name = "button_blue" if active else "button_dark"
		pb.margins = UiKit.MARGINS.get(pb.tex_name, Vector4i(3, 3, 3, 3))
		pb.region = UiKit.REGIONS.get(pb.tex_name, Rect2())
		pb.crest = active
		pb.crest_stretch = active
		pb._update_margins()
		pb.queue_redraw()
	b.modulate = Color.WHITE if active else Color(0.78, 0.78, 0.85)


func _refresh_tab_labels() -> void:
	var e_disc := 0
	for eid in DB.ENEMIES:
		if int(G.bestiary.get(str(eid), 0)) > 0:
			e_disc += 1
	var b_disc := 0
	for bid in DB.BOSSES:
		if int(G.bestiary.get(str(bid), 0)) > 0:
			b_disc += 1
	_tab_enemies_btn.text = L.f("bestiary.enemies_fmt", [e_disc, DB.ENEMIES.size()])
	_tab_bosses_btn.text = L.f("bestiary.bosses_fmt", [b_disc, DB.BOSSES.size()])
	_tab_weapons_btn.text = L.f("bestiary.weapons_fmt", [DB.WEAPONS.size()])
	_tab_items_btn.text = L.f("bestiary.items_fmt", [DB.PASSIVES.size()])
	_tab_cores_btn.text = L.f("bestiary.cores_fmt", [DB.ELEMENTS.size()])


func _set_section(sec: String) -> void:
	_active_section = sec
	_style_tab_btn(_sec_bestiary_btn, sec == "bestiary")
	_style_tab_btn(_sec_arsenal_btn, sec == "arsenal")
	_bestiary_tabs_row.visible = (sec == "bestiary")
	_arsenal_tabs_row.visible = (sec == "arsenal")
	if sec == "bestiary":
		_set_bestiary_tab(_active_bestiary_tab)
	else:
		_set_arsenal_tab(_active_arsenal_tab)


func _set_bestiary_tab(tab: String) -> void:
	_active_bestiary_tab = tab
	_style_tab_btn(_tab_enemies_btn, tab == "enemies")
	_style_tab_btn(_tab_bosses_btn, tab == "bosses")
	_clear_list()
	if tab == "enemies":
		_populate_enemies()
	else:
		_populate_bosses()


func _set_arsenal_tab(tab: String) -> void:
	_active_arsenal_tab = tab
	_style_tab_btn(_tab_weapons_btn, tab == "weapons")
	_style_tab_btn(_tab_items_btn, tab == "items")
	_style_tab_btn(_tab_cores_btn, tab == "cores")
	_clear_list()
	match tab:
		"weapons":
			_populate_weapons()
		"items":
			_populate_items()
		"cores":
			_populate_cores()


func _clear_list() -> void:
	for c in _list_box.get_children():
		c.queue_free()
	if _scroll != null:
		_scroll.scroll_vertical = 0


# ---------------------------------------------------------------------------
# Bestiary Section
# ---------------------------------------------------------------------------
func _populate_enemies() -> void:
	var ids: Array = DB.ENEMIES.keys()
	ids.sort()
	for raw_id in ids:
		var id := str(raw_id)
		var data: Dictionary = DB.ENEMIES[id]
		var kills := int(G.bestiary.get(id, 0))
		var discovered := kills > 0
		var sf := SpriteLib.enemy_frames(id)
		var tex: Texture2D = sf.get_frame_texture("Move", 0) if sf != null else null
		var title := id.replace("_", " ") if discovered else L.t("bestiary.undiscovered")
		var stats := "HP %d  ·  DMG %d  ·  SPD %d  ·  XP %d" % [
			int(round(float(data.get("hp", 0)))),
			int(round(float(data.get("dmg", 0)))),
			int(round(float(data.get("spd", 0)))),
			int(data.get("xp", 0)),
		] if discovered else "Defeat this foe in battle to record its details."
		_list_box.add_child(_make_row(tex, title, stats, L.f("bestiary.slain_fmt", [kills]) if discovered else "—", discovered, 34))


func _populate_bosses() -> void:
	var ids: Array = DB.BOSSES.keys()
	ids.sort()
	for raw_id in ids:
		var id := str(raw_id)
		var data: Dictionary = DB.BOSSES[id]
		var kills := int(G.bestiary.get(id, 0))
		var discovered := kills > 0
		var sf := SpriteLib.boss_frames(id)
		var tex: Texture2D = sf.get_frame_texture("Move", 0) if sf != null else null
		var title := str(data.get("title", id.replace("_", " "))) if discovered else L.t("bestiary.undiscovered")
		var spec := str(data.get("special", "")).replace("_", " ").capitalize()
		var stats := "HP %d  ·  DMG %d  ·  SPD %d  ·  Special: %s" % [
			int(round(float(data.get("hp", 0)))),
			int(round(float(data.get("dmg", 0)))),
			int(round(float(data.get("spd", 0)))),
			spec,
		] if discovered else "Defeat this boss to record its details."
		_list_box.add_child(_make_row(tex, title, stats, L.f("bestiary.slain_fmt", [kills]) if discovered else "—", discovered, 44))


# ---------------------------------------------------------------------------
# Arsenal Section (Weapons, Passive Items, Global Elemental Cores + Synergies)
# ---------------------------------------------------------------------------
func _populate_weapons() -> void:
	var ids: Array = DB.WEAPONS.keys()
	ids.sort()
	for raw_id in ids:
		var wid := str(raw_id)
		var data: Dictionary = DB.WEAPONS[wid]
		var tex := SpriteLib.weapon_icon(wid)
		var title := str(data.get("name", wid))
		var desc := str(data.get("desc", ""))
		var evo_txt := ""
		if data.has("evo"):
			var evo: Dictionary = data["evo"]
			var p_id := str(evo.get("passive", ""))
			var p_name := str(DB.PASSIVES.get(p_id, {}).get("name", p_id))
			evo_txt = "  |  ★ Evo: %s (+ %s)" % [str(evo.get("name", "")), p_name]
		var wstats: Dictionary = DB.weapon_stats(wid, 1, false)
		var right_txt := "DMG %d · %.1fs" % [int(round(float(wstats.get("damage", 0)))), float(wstats.get("cooldown", 1.0))]
		_list_box.add_child(_make_row(tex, title, desc + evo_txt, right_txt, true, 36))


func _populate_items() -> void:
	var ids: Array = DB.PASSIVES.keys()
	ids.sort()
	for raw_id in ids:
		var pid := str(raw_id)
		var data: Dictionary = DB.PASSIVES[pid]
		var tex := SpriteLib.passive_icon(pid)
		var title := str(data.get("name", pid))
		var desc := str(data.get("desc", ""))
		var right_txt := DB.passive_value_text(pid, 1)
		_list_box.add_child(_make_row(tex, title, desc, right_txt, true, 32))


func _populate_cores() -> void:
	var h1 := UiText.label("GLOBAL ELEMENTAL CORES (MAX %d SLOTS · ALL WEAPONS)" % DB.ELEMENT_CORE_MAX, 15, UiText.COL_GOLD, 2)
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list_box.add_child(h1)

	for elem_id in DB.ELEMENT_ORDER:
		var edata: Dictionary = DB.ELEMENTS[elem_id]
		var ecol: Color = edata.get("color", UiText.COL_GOLD)
		var tex := SpriteLib.element_icon(elem_id)
		var row := _make_row(tex, str(edata.get("name", elem_id)), str(edata.get("desc", "")), str(edata.get("short", "")), true, 40, ecol, true)
		_list_box.add_child(row)

	_list_box.add_child(UiKit.divider())

	var h2 := UiText.label("2-CORE ELEMENTAL SYNERGIES (REACTIONS)", 15, UiText.COL_GOLD, 2)
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list_box.add_child(h2)

	for key in DB.ELEMENT_REACTIONS:
		var parts := str(key).split("+")
		var rdata: Dictionary = DB.ELEMENT_REACTIONS[key]
		var rcol: Color = rdata.get("color", UiText.COL_GOLD)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size = Vector2(0, 44)

		if parts.size() == 2:
			for part_id in parts:
				var ic := TextureRect.new()
				ic.texture = SpriteLib.element_icon(part_id)
				ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
				ic.custom_minimum_size = Vector2(32, 32)
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				row.add_child(ic)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 2)
		row.add_child(text_col)

		var name_lbl := UiText.label(str(rdata.get("name", key)), 17, rcol, 2)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text_col.add_child(name_lbl)

		var desc_lbl := UiText.label(str(rdata.get("desc", "")), 14, UiText.COL_TEXT, 0)
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_col.add_child(desc_lbl)

		var mult_lbl := UiText.label("%.1fx" % float(rdata.get("mult", 1.0)), 15, UiText.COL_GOLD, 2)
		mult_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mult_lbl.custom_minimum_size = Vector2(70, 0)
		row.add_child(mult_lbl)

		_list_box.add_child(row)


func _make_row(tex: Texture2D, title: String, stats_text: String, right_text: String, discovered: bool, icon_px: int, title_col := UiText.COL_GOLD, linear_icon := false) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0, maxi(44, icon_px + 6))

	var icon := TextureRect.new()
	icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear_icon else CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(icon_px, icon_px)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if not discovered:
		icon.modulate = Color(0.08, 0.08, 0.12, 0.9)
	row.add_child(icon)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 2)
	row.add_child(text_col)

	var name_lbl := UiText.label(title, 17, title_col if discovered else UiText.COL_DIM, 2)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_col.add_child(name_lbl)

	var stat_lbl := UiText.label(stats_text, 14, UiText.COL_TEXT if discovered else UiText.COL_DIM, 0)
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(stat_lbl)

	var right_lbl := UiText.label(right_text, 14, UiText.COL_GOLD if discovered else UiText.COL_DIM, 2)
	right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_lbl.custom_minimum_size = Vector2(130, 0)
	row.add_child(right_lbl)

	return row


func _first_frame_texture(path: String, cell: int) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var full: Texture2D = load(path)
	if full == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = full
	atlas.region = Rect2(0, 0, cell, cell)
	return atlas
