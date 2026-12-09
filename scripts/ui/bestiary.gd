class_name BestiaryScreen
extends Control
## Bestiary / Codex overlay showing all 55 enemies and 15 bosses, with
## discovered sprites, kill counts, and base stats (undiscovered entries show
## as dark silhouettes labeled "???").

var _tab_enemies_btn: Button
var _tab_bosses_btn: Button
var _list_box: VBoxContainer
var _scroll: ScrollContainer
var _active_tab := "enemies"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_child(UiText.dim_overlay(0.82))

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.panel("frame_large", 2.0, 10)
	panel.custom_minimum_size = Vector2(880, 580)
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

	# Tabs row.
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	v.add_child(tabs)

	_tab_enemies_btn = UiKit.button("", 17, "blue")
	_tab_enemies_btn.custom_minimum_size = Vector2(220, 38)
	_tab_enemies_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_tab("enemies")
	)
	tabs.add_child(_tab_enemies_btn)

	_tab_bosses_btn = UiKit.button("", 17, "dark")
	_tab_bosses_btn.custom_minimum_size = Vector2(220, 38)
	_tab_bosses_btn.pressed.connect(func() -> void:
		Sfx.play("click", -6.0)
		_set_tab("bosses")
	)
	tabs.add_child(_tab_bosses_btn)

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
	_set_tab(_active_tab)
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


func _set_tab(tab: String) -> void:
	_active_tab = tab
	_tab_enemies_btn.modulate = Color.WHITE if tab == "enemies" else Color(0.75, 0.75, 0.82)
	_tab_bosses_btn.modulate = Color.WHITE if tab == "bosses" else Color(0.75, 0.75, 0.82)
	for c in _list_box.get_children():
		c.queue_free()
	if _scroll != null:
		_scroll.scroll_vertical = 0
	if tab == "enemies":
		_populate_enemies()
	else:
		_populate_bosses()


func _populate_enemies() -> void:
	var ids: Array = DB.ENEMIES.keys()
	ids.sort()
	for raw_id in ids:
		var id := str(raw_id)
		var data: Dictionary = DB.ENEMIES[id]
		var kills := int(G.bestiary.get(id, 0))
		var discovered := kills > 0
		var tex := _first_frame_texture(DB.enemy_sheet_path(id), DB.ENEMY_CELL)
		var title := id.replace("_", " ") if discovered else L.t("bestiary.undiscovered")
		var stats := "HP %d  ·  DMG %d  ·  SPD %d  ·  XP %d" % [
			int(round(float(data.get("hp", 0)))),
			int(round(float(data.get("dmg", 0)))),
			int(round(float(data.get("spd", 0)))),
			int(data.get("xp", 0)),
		] if discovered else "Defeat this foe in battle to record its details."
		_list_box.add_child(_make_row(tex, title, stats, kills, discovered, 34))


func _populate_bosses() -> void:
	var ids: Array = DB.BOSSES.keys()
	ids.sort()
	for raw_id in ids:
		var id := str(raw_id)
		var data: Dictionary = DB.BOSSES[id]
		var kills := int(G.bestiary.get(id, 0))
		var discovered := kills > 0
		var tex := _first_frame_texture(DB.boss_sheet_path(id), DB.BOSS_CELL)
		var title := str(data.get("title", id.replace("_", " "))) if discovered else L.t("bestiary.undiscovered")
		var spec := str(data.get("special", "")).replace("_", " ").capitalize()
		var stats := "HP %d  ·  DMG %d  ·  SPD %d  ·  Special: %s" % [
			int(round(float(data.get("hp", 0)))),
			int(round(float(data.get("dmg", 0)))),
			int(round(float(data.get("spd", 0)))),
			spec,
		] if discovered else "Defeat this boss to record its details."
		_list_box.add_child(_make_row(tex, title, stats, kills, discovered, 44))


func _make_row(tex: Texture2D, title: String, stats_text: String, kills: int, discovered: bool, icon_px: int) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0, maxi(42, icon_px + 6))

	var icon := TextureRect.new()
	icon.texture = tex
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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

	var name_lbl := UiText.label(title, 17, UiText.COL_GOLD if discovered else UiText.COL_DIM, 2)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_col.add_child(name_lbl)

	var stat_lbl := UiText.label(stats_text, 14, UiText.COL_TEXT if discovered else UiText.COL_DIM, 0)
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_col.add_child(stat_lbl)

	var kills_lbl := UiText.label(L.f("bestiary.slain_fmt", [kills]) if discovered else "—", 15, UiText.COL_GOLD if discovered else UiText.COL_DIM, 2)
	kills_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kills_lbl.custom_minimum_size = Vector2(110, 0)
	row.add_child(kills_lbl)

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
